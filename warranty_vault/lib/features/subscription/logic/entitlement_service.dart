import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/supabase_client.dart';
import '../../../core/database/daos/sync_dao.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/database/sync/sync_provider.dart';
import '../../../core/errors/failures.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/utils/result.dart';
import '../../../shared/models/user_profile.dart';
import '../../auth/data/auth_repository.dart' show analyticsServiceProvider;
import '../../auth/presentation/auth_controller.dart';

/// Streams the cached entitlement (server-authoritative, docs/10). Written
/// only by the verify-purchase Edge Function; the client just reads it.
final entitlementStreamProvider = StreamProvider.autoDispose
    .family<SubscriptionEntitlement, String>((ref, userId) async* {
      final dao = ref.watch(syncDaoProvider);
      // Initial cached value.
      final row = await dao.subscription(userId);
      yield row == null
          ? SubscriptionEntitlement.free
          : SubscriptionEntitlement(
              provider: row.provider,
              planId: row.planId,
              status: row.status,
              currentPeriodEnd: row.currentPeriodEnd == null
                  ? null
                  : DateTime.tryParse(row.currentPeriodEnd!),
            );
      // Refreshes happen by invalidating this provider after verification/sync.
    });

/// Convenience watcher for the current user's entitlement.
final entitlementProvider = Provider<SubscriptionEntitlement>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return SubscriptionEntitlement.free;
  final async = ref.watch(entitlementStreamProvider(userId));
  return async.value ?? SubscriptionEntitlement.free;
});

/// Store IAP orchestration: query products, purchase, server verification,
/// restore (docs/10 "verify purchases server-side").
class EntitlementService {
  EntitlementService(this._ref);

  final Ref _ref;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  /// Lazy: merely accessing InAppPurchase.instance opens a BillingClient
  /// connection on Android, so it must never happen in guest/test builds.
  InAppPurchase get _iap => InAppPurchase.instance;

  Future<bool> storeAvailable() async {
    if (!AppConfig.cloudConfigured) return false;
    try {
      return await _iap.isAvailable();
    } catch (_) {
      return false;
    }
  }

  Future<List<ProductDetails>> loadPlans() async {
    if (!await storeAvailable()) return const [];
    final response = await _iap.queryProductDetails({
      AppConfig.plusMonthlyId,
      AppConfig.plusYearlyId,
    });
    return response.productDetails.toList()
      ..sort((a, b) => a.price.compareTo(b.price));
  }

  void listen() {
    // Billing connects only when the cloud project (and store build) exists;
    // in guest/offline/test builds the paywall degrades to a static view.
    if (!AppConfig.cloudConfigured || _sub != null) return;
    try {
      _sub = _iap.purchaseStream.listen(
        _onPurchases,
        onDone: () => _sub?.cancel(),
        onError: (e) => debugPrint('[iap] stream error: $e'),
      );
    } catch (e) {
      debugPrint('[iap] purchase stream unavailable: $e');
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          await _verify(purchase);
        case PurchaseStatus.error:
          debugPrint('[iap] purchase error: ${purchase.error?.message}');
        case PurchaseStatus.canceled:
          _ref.read(analyticsServiceProvider).logEvent('iap_canceled');
      }
      // Complete terminal states; purchased stays pending-completion until
      // server verification succeeded (docs/10 server-authoritative).
      if (purchase.status == PurchaseStatus.error ||
          purchase.status == PurchaseStatus.canceled ||
          (purchase.pendingCompletePurchase && _verifiedOk)) {
        await _iap.completePurchase(purchase);
      }
    }
  }

  bool _verifiedOk = false;

  Future<Result<void>> _verify(PurchaseDetails purchase) async {
    final client = SupabaseBootstrap.clientOrNull;
    final userId = _ref.read(currentUserIdProvider);
    if (client == null || userId == null) {
      return Result.failure(
        const SubscriptionFailure(
          'Cloud is not configured — purchase cannot be verified.',
        ),
      );
    }
    try {
      final res = await client.functions.invoke(
        'verify-purchase',
        body: {
          'platform': defaultTargetPlatform == TargetPlatform.iOS
              ? 'ios'
              : 'android',
          'product_id': purchase.productID,
          'purchase_token': purchase.verificationData.serverVerificationData,
          'account_id': userId,
        },
      );
      final data = res.data;
      final ok = data is Map && data['entitled'] == true;
      _verifiedOk = ok;
      if (!ok) {
        return Result.failure(
          const SubscriptionFailure(
            'The store could not confirm this purchase.',
          ),
        );
      }
      _ref.read(analyticsServiceProvider).logEvent('iap_verified');
      // Pull the fresh entitlement snapshot into local cache.
      await _ref.read(syncEngineProvider(userId)).syncAll(userId);
      _ref.invalidate(entitlementStreamProvider(userId));
      return Result.success(null);
    } catch (e) {
      _verifiedOk = false;
      return Result.failure(
        SubscriptionFailure(
          'Verification failed. Your purchase is safe — retry "Restore".',
          debugInfo: e.toString(),
        ),
      );
    }
  }

  Future<Result<void>> buy(ProductDetails product) async {
    if (!await storeAvailable()) {
      return Result.failure(
        const SubscriptionFailure(
          'The store is not available on this device/build.',
        ),
      );
    }
    final started = await _iap.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: product),
    );
    if (!started) {
      return Result.failure(
        const SubscriptionFailure('Could not start the purchase. Try again.'),
      );
    }
    return Result.success(null);
  }

  Future<Result<void>> restore() async {
    if (!await storeAvailable()) {
      return Result.failure(
        const SubscriptionFailure(
          'The store is not available on this device/build.',
        ),
      );
    }
    await _iap.restorePurchases();
    // Restored purchases arrive on the purchase stream → verified there.
    return Result.success(null);
  }

  void dispose() {
    _sub?.cancel();
  }
}

final entitlementServiceProvider = Provider<EntitlementService>((ref) {
  final service = EntitlementService(ref);
  ref.onDispose(service.dispose);
  service.listen();
  return service;
});
