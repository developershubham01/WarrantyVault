import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'router.dart';
import 'theme/app_theme.dart';
import '../core/config/app_config.dart';
import '../core/database/sync/sync_provider.dart';
import '../core/services/notification_service.dart';
import '../core/services/push_notification_service.dart';
import '../features/auth/presentation/auth_controller.dart';
import '../features/profile/presentation/theme_controller.dart';

/// Root widget: themes, router, notification tap routing, lifecycle sync.
class WarrantyVaultApp extends ConsumerStatefulWidget {
  const WarrantyVaultApp({super.key});

  @override
  ConsumerState<WarrantyVaultApp> createState() => _WarrantyVaultAppState();
}

class _WarrantyVaultAppState extends ConsumerState<WarrantyVaultApp>
    with WidgetsBindingObserver {
  bool _notificationListenerBound = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bindNotifications();
    // FCM is optional — silently skipped when Firebase is unconfigured.
    Future<void>.microtask(
      () => ref.read(pushNotificationServiceProvider).initialize(),
    );
  }

  Future<void> _bindNotifications() async {
    await NotificationService.instance.initialize(
      onTap: (payload) {
        final type = payload['type'];
        final productId = payload['product_id'];
        if (type == 'warranty_expiry' && productId is String) {
          final ctx = rootNavigatorKey.currentContext;
          if (ctx != null) GoRouter.of(ctx).push('/products/$productId');
        }
      },
    );
    if (mounted) setState(() => _notificationListenerBound = true);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Reconcile sync + reminder schedules when the app resumes (docs/07).
    if (state == AppLifecycleState.resumed) {
      final userId = ref.read(currentUserIdProvider);
      if (userId != null) {
        ref.read(syncEngineProvider(userId)).syncAll(userId);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeControllerProvider);
    final auth = ref.watch(authControllerProvider);

    // Kick a sync whenever the signed-in identity changes.
    ref.listen(currentUserIdProvider, (prev, next) {
      if (next != null && next != prev) {
        Future<void>.microtask(() async {
          final outcome = await ref
              .read(syncEngineProvider(next))
              .syncAll(next);
          if (outcome.hasErrors) {
            debugPrint('[app] initial sync had issues: ${outcome.errors}');
          }
        });
      }
    });

    return MaterialApp.router(
      title: 'WarrantyVault',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) {
        // Crash-guard: auth changes before first frame are fine; this builder
        // keeps Material context available for the router during redirects.
        return child ?? const SizedBox.shrink();
      },
    );
  }
}
