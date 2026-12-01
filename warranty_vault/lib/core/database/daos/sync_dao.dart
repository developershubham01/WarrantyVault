import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

/// Sync cursors and offline-delete tombstones.
class SyncDao {
  SyncDao(this._db);

  final AppDatabase _db;

  Future<String?> lastPulledAt(String tableName) async {
    final rows = await (_db.select(
      _db.syncStates,
    )..where((t) => t.id.equals(tableName))).get();
    return rows.isEmpty ? null : rows.first.lastPulledAt;
  }

  Future<void> setLastPulledAt(String tableName, String iso) => _db
      .into(_db.syncStates)
      .insertOnConflictUpdate(
        SyncStatesCompanion.insert(id: tableName, lastPulledAt: Value(iso)),
      );

  Future<void> addPendingDelete({
    required String remoteId,
    required String tableName,
    required String userId,
  }) => _db
      .into(_db.pendingDeletes)
      .insertOnConflictUpdate(
        PendingDeletesCompanion.insert(
          id: remoteId,
          remoteTable: tableName,
          userId: userId,
        ),
      );

  Future<List<PendingDelete>> pendingDeletes() =>
      _db.select(_db.pendingDeletes).get();

  Future<void> removePendingDelete(String id) =>
      (_db.delete(_db.pendingDeletes)..where((t) => t.id.equals(id))).go();

  Future<Profile?> profile(String userId) async {
    final rows = await (_db.select(
      _db.profiles,
    )..where((t) => t.id.equals(userId))).get();
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> upsertProfile(Profile row) =>
      _db.into(_db.profiles).insertOnConflictUpdate(row);

  Future<Subscription?> subscription(String userId) async {
    final rows = await (_db.select(
      _db.subscriptions,
    )..where((t) => t.userId.equals(userId))).get();
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> upsertSubscription(Subscription row) =>
      _db.into(_db.subscriptions).insertOnConflictUpdate(row);
}
