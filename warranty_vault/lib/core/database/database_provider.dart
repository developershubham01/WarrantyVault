import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_database.dart';
import 'daos/documents_dao.dart';
import 'daos/products_dao.dart';
import 'daos/reminders_dao.dart';
import 'daos/sync_dao.dart';

/// Opens the on-device database (`warranty_vault.sqlite` in app documents).
/// In tests, override [appDatabaseProvider] with `AppDatabase(NativeDatabase.memory())`.
QueryExecutor openDatabaseConnection() => driftDatabase(name: 'warranty_vault');

final Provider<AppDatabase> appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase(openDatabaseConnection());
  ref.onDispose(db.close);
  return db;
});

final Provider<ProductsDao> productsDaoProvider = Provider(
  (ref) => ProductsDao(ref.watch(appDatabaseProvider)),
);

final Provider<DocumentsDao> documentsDaoProvider = Provider(
  (ref) => DocumentsDao(ref.watch(appDatabaseProvider)),
);

final Provider<RemindersDao> remindersDaoProvider = Provider(
  (ref) => RemindersDao(ref.watch(appDatabaseProvider)),
);

final Provider<SyncDao> syncDaoProvider = Provider(
  (ref) => SyncDao(ref.watch(appDatabaseProvider)),
);
