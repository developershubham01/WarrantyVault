import 'package:drift/drift.dart';

/// Drift tables mirror the Supabase schema (docs/06) with sync columns.
///
/// Storage conventions:
///  * calendar dates   → TEXT 'yyyy-MM-dd' (date-only semantics, docs/06)
///  * timestamps       → TEXT ISO-8601 UTC
///  * money            → REAL (display only; never a source of truth)
///  * pendingSync      → row has local edits not yet pushed
///  * uploadState      → document binary lifecycle (local_only/uploading/synced/failed)

class ProductRows extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get name => text()();
  TextColumn get category => text().nullable()();
  TextColumn get brand => text().nullable()();
  TextColumn get modelNumber => text().nullable()();
  TextColumn get serialNumber => text().nullable()();
  TextColumn get purchaseDate => text().nullable()();
  RealColumn get purchasePrice => real().nullable()();
  TextColumn get currency => text().nullable()();
  TextColumn get sellerName => text().nullable()();
  TextColumn get warrantyStartDate => text().nullable()();
  TextColumn get warrantyEndDate => text().nullable()();
  TextColumn get warrantyType => text().nullable()();
  TextColumn get warrantyProvider => text().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get imagePath => text().nullable()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  BoolColumn get datesConfirmed =>
      boolean().withDefault(const Constant(true))();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();
  BoolColumn get pendingSync => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

class DocumentRows extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get productId => text().nullable()();
  TextColumn get documentType => text()();
  TextColumn get originalFileName => text()();
  TextColumn get storagePath => text()();
  TextColumn get mimeType => text()();
  IntColumn get fileSizeBytes => integer().nullable()();
  TextColumn get capturedAt => text().nullable()();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text().nullable()();
  TextColumn get uploadState =>
      text().withDefault(const Constant('local_only'))();
  TextColumn get localPath => text().nullable()();
  BoolColumn get pendingSync => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

class ServiceEventRows extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get productId => text()();
  TextColumn get serviceDate => text().nullable()();
  TextColumn get serviceCenter => text().nullable()();
  TextColumn get issueDescription => text().nullable()();
  TextColumn get referenceNumber => text().nullable()();
  TextColumn get status => text().nullable()();
  RealColumn get cost => real().nullable()();
  TextColumn get currency => text().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get documentId => text().nullable()();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text()();
  BoolColumn get pendingSync => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

class ReminderRuleRows extends Table {
  TextColumn get id => text()();
  TextColumn get userId => text()();
  TextColumn get productId => text()();
  IntColumn get daysBefore => integer()();
  IntColumn get localTimeMinutes =>
      integer().withDefault(const Constant(540))();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  TextColumn get createdAt => text()();
  TextColumn get updatedAt => text().nullable()();
  BoolColumn get pendingSync => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Tombstones: records deleted while offline, to be deleted server-side on
/// the next sync. Prevents "deleted rows reappear after pull".
class PendingDeletes extends Table {
  TextColumn get id => text()();
  TextColumn get remoteTable => text()();
  TextColumn get userId => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Per-table delta-pull cursor.
class SyncStates extends Table {
  TextColumn get id => text()();
  TextColumn get lastPulledAt => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Read-only caches for server-owned rows.
class Profiles extends Table {
  TextColumn get id => text()();
  TextColumn get displayName => text().nullable()();
  TextColumn get avatarPath => text().nullable()();
  TextColumn get preferredCurrency =>
      text().withDefault(const Constant('INR'))();
  TextColumn get dateFormat =>
      text().withDefault(const Constant('dd MMM yyyy'))();
  TextColumn get email => text().nullable()();
  TextColumn get updatedAt => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

class Subscriptions extends Table {
  TextColumn get userId => text()();
  TextColumn get provider => text().nullable()();
  TextColumn get planId => text().nullable()();
  TextColumn get status => text().nullable()();
  TextColumn get currentPeriodEnd => text().nullable()();
  TextColumn get updatedAt => text().nullable()();

  @override
  Set<Column> get primaryKey => {userId};
}
