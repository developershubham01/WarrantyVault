import 'package:drift/drift.dart';

import '../app_database.dart';
import '../tables.dart';

/// Data access for reminder rules (docs/06 reminder_preferences).
class RemindersDao {
  RemindersDao(this._db);

  final AppDatabase _db;

  AppDatabase get db => _db;

  Stream<List<ReminderRuleRow>> watchAll(String userId) {
    return (_db.select(_db.reminderRuleRows)
          ..where((t) => t.userId.equals(userId))
          ..orderBy([(t) => OrderingTerm.asc(t.daysBefore)]))
        .watch();
  }

  Future<List<ReminderRuleRow>> forProduct(String productId) =>
      (_db.select(_db.reminderRuleRows)
            ..where((t) => t.productId.equals(productId))
            ..orderBy([(t) => OrderingTerm.asc(t.daysBefore)]))
          .get();

  Stream<List<ReminderRuleRow>> watchForProduct(String productId) =>
      (_db.select(_db.reminderRuleRows)
            ..where((t) => t.productId.equals(productId))
            ..orderBy([(t) => OrderingTerm.asc(t.daysBefore)]))
          .watch();

  Future<ReminderRuleRow?> getById(String id) async {
    final rows = await (_db.select(
      _db.reminderRuleRows,
    )..where((t) => t.id.equals(id))).get();
    return rows.isEmpty ? null : rows.first;
  }

  Future<void> upsert(ReminderRuleRow row) =>
      _db.into(_db.reminderRuleRows).insertOnConflictUpdate(row);

  Future<void> markSynced(String id) =>
      (_db.update(_db.reminderRuleRows)..where((t) => t.id.equals(id))).write(
        const ReminderRuleRowsCompanion(pendingSync: Value(false)),
      );

  Future<List<ReminderRuleRow>> dirtyRows(String userId) => (_db.select(
    _db.reminderRuleRows,
  )..where((t) => t.pendingSync.equals(true) & t.userId.equals(userId))).get();

  Future<void> deleteById(String id) =>
      (_db.delete(_db.reminderRuleRows)..where((t) => t.id.equals(id))).go();

  Future<void> deleteForProduct(String productId) => (_db.delete(
    _db.reminderRuleRows,
  )..where((t) => t.productId.equals(productId))).go();
}
