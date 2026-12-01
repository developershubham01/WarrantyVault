import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/supabase_client.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/database/daos/products_dao.dart';
import '../../../core/database/sync/sync_provider.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/utils/wv_date.dart';
import '../../../shared/models/product.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../reminders/logic/reminder_planner.dart';
import '../domain/product_repository.dart';

/// Local-first product repository: every write hits Drift immediately
/// (pendingSync=true) and a debounced cloud sync follows when online.
class ProductRepository implements ProductRepositoryContract {
  ProductRepository(this._ref);

  final Ref _ref;

  ProductsDao get _dao => _ref.read(productsDaoProvider);

  @override
  Stream<List<Product>> watchProducts(String userId) => _dao
      .watchProducts(userId)
      .map((rows) => rows.map((r) => r.model).toList());

  @override
  Future<Product?> getById(String id) async => (await _dao.getById(id))?.model;

  @override
  Future<void> save(Product product) async {
    await _dao.upsert(productToRow(product, pendingSync: true));
    await _rescheduleReminders(product);
    _triggerSync(product.userId);
  }

  @override
  Future<void> setArchived(String id, bool archived) async {
    final row = await _dao.getById(id);
    if (row == null) return;
    final product = row.model.copyWith(
      isArchived: archived,
      updatedAt: DateTime.now().toUtc(),
    );
    await _dao.upsert(productToRow(product, pendingSync: true));
    _triggerSync(product.userId);
  }

  @override
  Future<void> delete(String id) async {
    final row = await _dao.getById(id);
    if (row == null) return;
    final userId = row.userId;

    // Cancel this product's pending local notifications (docs/07).
    final rules = await _ref.read(remindersDaoProvider).forProduct(id);
    final planned = const ReminderPlanner().plan(
      productId: id,
      productName: row.name,
      warrantyEndDate: WvDate.tryParseIso(row.warrantyEndDate),
      datesConfirmed: row.datesConfirmed,
      rules: rules.map((r) => r.model).toList(),
    );
    for (final p in planned) {
      await NotificationService.instance.cancel(p.notificationId);
    }

    // Clean children locally; server FKs cascade/detach on delete.
    await _ref.read(remindersDaoProvider).deleteForProduct(id);
    final docs = await _ref.read(documentsDaoProvider).allForUser(userId);
    for (final d in docs.where((d) => d.productId == id)) {
      await _ref.read(documentsDaoProvider).deleteById(d.id);
      await _ref
          .read(syncDaoProvider)
          .addPendingDelete(
            remoteId: d.id,
            tableName: 'documents',
            userId: userId,
          );
    }
    final events = await _dao.allServiceEvents(userId);
    for (final e in events.where((e) => e.productId == id)) {
      await _dao.deleteServiceEvent(e.id);
      await _ref
          .read(syncDaoProvider)
          .addPendingDelete(
            remoteId: e.id,
            tableName: 'service_events',
            userId: userId,
          );
    }

    await _dao.deleteById(id);
    await _ref
        .read(syncDaoProvider)
        .addPendingDelete(remoteId: id, tableName: 'products', userId: userId);
    _triggerSync(userId);
  }

  @override
  Future<int> countNonArchived(String userId) async {
    final rows = await _dao.db.select(_dao.db.productRows).get();
    return rows.where((r) => r.userId == userId && !r.isArchived).length;
  }

  /// Re-plan local notifications after every save (docs/07 reconciliation).
  /// Scheduling is idempotent per id, so re-saving replaces stale schedules.
  Future<void> _rescheduleReminders(Product product) async {
    final rulesRows = await _ref
        .read(remindersDaoProvider)
        .forProduct(product.id);
    final planned = const ReminderPlanner().plan(
      productId: product.id,
      productName: product.name,
      warrantyEndDate: product.warrantyEndDate,
      datesConfirmed: product.datesConfirmed,
      rules: rulesRows.map((r) => r.model).toList(),
    );
    await NotificationService.instance.cancelExcept(
      planned.map((p) => p.notificationId),
    );
    for (final p in planned) {
      await NotificationService.instance.schedule(
        id: p.notificationId,
        dedupeKey: p.dedupeKey,
        productId: product.id,
        title: 'Warranty expiring soon',
        body:
            '${product.name} warranty ends '
            '${WvDate.display(product.warrantyEndDate)}. Review coverage now.',
        fireAtLocal: p.fireAt,
      );
    }
  }

  void _triggerSync(String userId) {
    if (userId.startsWith('local-')) return;
    Future<void>.microtask(() {
      _ref.read(syncEngineProvider(userId)).syncAll(userId);
    });
  }
}

final Provider<ProductRepository> productRepositoryProvider =
    Provider<ProductRepository>((ref) => ProductRepository(ref));

/// Live product list for a user (consumed by dashboards and detail screens).
final productsStreamProvider = StreamProvider.autoDispose
    .family<List<Product>, String>((ref, userId) {
      return ref.watch(productRepositoryProvider).watchProducts(userId);
    });
