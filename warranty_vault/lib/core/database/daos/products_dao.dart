import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

/// Data access for products + service events (local mirror of Supabase rows).
class ProductsDao {
  ProductsDao(this._db);

  final AppDatabase _db;

  AppDatabase get db => _db;

  Stream<List<ProductRow>> watchProducts(String userId) {
    return (_db.select(_db.productRows)
          ..where((t) => t.userId.equals(userId))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Future<ProductRow?> getById(String id) async {
    final rows = await (_db.select(
      _db.productRows,
    )..where((t) => t.id.equals(id))).get();
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> upsert(ProductRow row) =>
      _db.into(_db.productRows).insertOnConflictUpdate(row);

  Future<void> markSynced(String id) =>
      (_db.update(_db.productRows)..where((t) => t.id.equals(id))).write(
        const ProductRowsCompanion(pendingSync: Value(false)),
      );

  Future<List<ProductRow>> dirtyRows(String userId) => (_db.select(
    _db.productRows,
  )..where((t) => t.pendingSync.equals(true) & t.userId.equals(userId))).get();

  Future<void> deleteById(String id) =>
      (_db.delete(_db.productRows)..where((t) => t.id.equals(id))).go();

  // -- Service events -------------------------------------------------------

  Stream<List<ServiceEventRow>> watchServiceEvents(String productId) {
    return (_db.select(_db.serviceEventRows)
          ..where((t) => t.productId.equals(productId))
          ..orderBy([(t) => OrderingTerm.desc(t.serviceDate)]))
        .watch();
  }

  Stream<List<ServiceEventRow>> watchAllServiceEvents(String userId) {
    return (_db.select(_db.serviceEventRows)
          ..where((t) => t.userId.equals(userId))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Future<List<ServiceEventRow>> allServiceEvents(String userId) => (_db.select(
    _db.serviceEventRows,
  )..where((t) => t.userId.equals(userId))).get();

  Future<void> upsertServiceEvent(ServiceEventRow row) =>
      _db.into(_db.serviceEventRows).insertOnConflictUpdate(row);

  Future<void> markServiceEventSynced(String id) =>
      (_db.update(_db.serviceEventRows)..where((t) => t.id.equals(id))).write(
        const ServiceEventRowsCompanion(pendingSync: Value(false)),
      );

  Future<List<ServiceEventRow>> dirtyServiceEvents(String userId) =>
      (_db.select(
            _db.serviceEventRows,
          )..where((t) => t.pendingSync.equals(true) & t.userId.equals(userId)))
          .get();

  Future<void> deleteServiceEvent(String id) =>
      (_db.delete(_db.serviceEventRows)..where((t) => t.id.equals(id))).go();
}
