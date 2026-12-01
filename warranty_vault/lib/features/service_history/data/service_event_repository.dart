import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/database/sync/sync_provider.dart';
import '../../../shared/models/product_document.dart';
import '../../auth/presentation/auth_controller.dart';

/// Service & repair history repository (docs/02.F).
class ServiceEventRepository {
  ServiceEventRepository(this._ref);

  final Ref _ref;

  Stream<List<ServiceEvent>> watchForProduct(String productId) => _ref
      .read(productsDaoProvider)
      .watchServiceEvents(productId)
      .map((rows) => rows.map((r) => r.model).toList());

  Future<ServiceEvent?> getById(String id) async {
    final rows = await _ref
        .read(productsDaoProvider)
        .allServiceEvents(_ref.read(currentUserIdProvider) ?? 'local-guest');
    final match = rows.where((r) => r.id == id).toList();
    return match.isEmpty ? null : match.first.model;
  }

  Future<void> save(ServiceEvent event) async {
    await _ref
        .read(productsDaoProvider)
        .upsertServiceEvent(serviceEventToRow(event, pendingSync: true));
    _triggerSync(event.userId);
  }

  Future<void> delete(ServiceEvent event) async {
    await _ref.read(productsDaoProvider).deleteServiceEvent(event.id);
    await _ref
        .read(syncDaoProvider)
        .addPendingDelete(
          remoteId: event.id,
          tableName: 'service_events',
          userId: event.userId,
        );
    _triggerSync(event.userId);
  }

  void _triggerSync(String userId) {
    if (userId.startsWith('local-')) return;
    Future<void>.microtask(() {
      _ref.read(syncEngineProvider(userId)).syncAll(userId);
    });
  }
}

final Provider<ServiceEventRepository> serviceEventRepositoryProvider =
    Provider<ServiceEventRepository>((ref) => ServiceEventRepository(ref));

/// Live service events for one product.
final productEventsStreamProvider = StreamProvider.autoDispose
    .family<List<ServiceEvent>, String>((ref, productId) {
      return ref
          .watch(serviceEventRepositoryProvider)
          .watchForProduct(productId);
    });
