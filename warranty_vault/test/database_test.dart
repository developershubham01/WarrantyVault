import 'package:drift/drift.dart' show Value, Expression;
import 'package:drift/drift.dart' show BooleanExpressionOperators;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:warranty_vault/core/database/app_database.dart';
import 'package:warranty_vault/shared/models/product.dart';

/// Local database behaviour (docs/12 unit + integration layers).
void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Product product(String id, {String userId = 'u1', bool archived = false}) =>
      Product(
        id: id,
        userId: userId,
        name: 'Product $id',
        warrantyStartDate: DateTime(2026, 1, 1),
        warrantyEndDate: DateTime(2027, 1, 1),
        datesConfirmed: true,
        isArchived: archived,
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      );

  test('upsert + dirty flag round trip', () async {
    await db
        .into(db.productRows)
        .insert(productToRow(product('p1'), pendingSync: true));
    final rows = await db.select(db.productRows).get();
    expect(rows, hasLength(1));
    expect(rows.first.pendingSync, isTrue);

    await (db.update(db.productRows)..where((t) => t.id.equals('p1'))).write(
      const ProductRowsCompanion(pendingSync: Value(false)),
    );
    final clean = await db.select(db.productRows).get();
    expect(clean.first.pendingSync, isFalse);
  });

  test('user scoping: only the owner sees their rows', () async {
    await db
        .into(db.productRows)
        .insert(productToRow(product('a', userId: 'u1'), pendingSync: false));
    await db
        .into(db.productRows)
        .insert(productToRow(product('b', userId: 'u2'), pendingSync: false));

    final u1 = await (db.select(
      db.productRows,
    )..where((t) => t.userId.equals('u1'))).get();
    expect(u1, hasLength(1));
    expect(u1.first.id, 'a');
  });

  test('tombstones record offline deletes', () async {
    await db
        .into(db.pendingDeletes)
        .insert(
          PendingDeletesCompanion.insert(
            id: 'p1',
            remoteTable: 'products',
            userId: 'u1',
          ),
        );
    final pending = await db.select(db.pendingDeletes).get();
    expect(pending, hasLength(1));
    expect(pending.first.remoteTable, 'products');

    await (db.delete(db.pendingDeletes)..where((t) => t.id.equals('p1'))).go();
    expect(await db.select(db.pendingDeletes).get(), isEmpty);
  });

  test('sync cursor per table', () async {
    final dao = db;
    await dao
        .into(db.syncStates)
        .insert(
          SyncStatesCompanion.insert(
            id: 'products',
            lastPulledAt: const Value('2026-01-01T00:00:00Z'),
          ),
        );
    final rows = await db.select(db.syncStates).get();
    expect(rows.first.lastPulledAt, '2026-01-01T00:00:00Z');
  });

  test('wipeAll clears every table', () async {
    await db
        .into(db.productRows)
        .insert(productToRow(product('p1'), pendingSync: false));
    await db
        .into(db.pendingDeletes)
        .insert(
          PendingDeletesCompanion.insert(
            id: 'p1',
            remoteTable: 'products',
            userId: 'u1',
          ),
        );

    await db.wipeAll();
    expect(await db.select(db.productRows).get(), isEmpty);
    expect(await db.select(db.pendingDeletes).get(), isEmpty);
  });

  test('document quota accounting', () async {
    Future<void> doc(String id, int bytes, String state) => db
        .into(db.documentRows)
        .insert(
          DocumentRow(
            id: id,
            userId: 'u1',
            productId: 'p1',
            documentType: 'invoice',
            originalFileName: '$id.pdf',
            storagePath: 'u1/p1/$id/$id.pdf',
            mimeType: 'application/pdf',
            fileSizeBytes: bytes,
            createdAt: '2026-01-01T00:00:00Z',
            uploadState: state,
            pendingSync: false,
          ),
        );

    await doc('a', 100, 'synced');
    await doc('b', 250, 'local_only');
    await doc('c', 999, 'failed'); // failed uploads don't count

    final rows =
        await (db.select(db.documentRows)..where(
              (t) => Expression.and([
                t.userId.equals('u1'),
                t.uploadState.isNotIn(['failed']),
              ]),
            ))
            .get();
    final total = rows.fold<int>(0, (sum, r) => sum + (r.fileSizeBytes ?? 0));
    expect(total, 350);
  });
}
