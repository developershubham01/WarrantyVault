import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

/// Data access for document metadata (binary files handled by FileService).
class DocumentsDao {
  DocumentsDao(this._db);

  final AppDatabase _db;

  Stream<List<DocumentRow>> watchAll(String userId) {
    return (_db.select(_db.documentRows)
          ..where((t) => t.userId.equals(userId))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Stream<List<DocumentRow>> watchForProduct(String productId) {
    return (_db.select(_db.documentRows)
          ..where((t) => t.productId.equals(productId))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  Future<DocumentRow?> getById(String id) async {
    final rows = await (_db.select(
      _db.documentRows,
    )..where((t) => t.id.equals(id))).get();
    return rows.isEmpty ? null : rows.first;
  }

  Future<List<DocumentRow>> allForUser(String userId) => (_db.select(
    _db.documentRows,
  )..where((t) => t.userId.equals(userId))).get();

  Future<void> upsert(DocumentRow row) =>
      _db.into(_db.documentRows).insertOnConflictUpdate(row);

  Future<void> markSynced(String id) =>
      (_db.update(_db.documentRows)..where((t) => t.id.equals(id))).write(
        const DocumentRowsCompanion(pendingSync: Value(false)),
      );

  Future<void> updateState(String id, String state, {String? localPath}) =>
      (_db.update(_db.documentRows)..where((t) => t.id.equals(id))).write(
        DocumentRowsCompanion(
          uploadState: Value(state),
          localPath: localPath == null
              ? const Value.absent()
              : Value(localPath),
        ),
      );

  Future<List<DocumentRow>> dirtyRows(String userId) => (_db.select(
    _db.documentRows,
  )..where((t) => t.pendingSync.equals(true) & t.userId.equals(userId))).get();

  Future<void> deleteById(String id) =>
      (_db.delete(_db.documentRows)..where((t) => t.id.equals(id))).go();

  /// Total stored bytes for the given user (free-plan quota, docs/10).
  Future<int> totalBytes(String userId) async {
    final rows =
        await (_db.select(_db.documentRows)..where(
              (t) =>
                  t.userId.equals(userId) & t.uploadState.isNotIn(['failed']),
            ))
            .get();
    return rows.fold<int>(0, (sum, r) => sum + (r.fileSizeBytes ?? 0));
  }
}
