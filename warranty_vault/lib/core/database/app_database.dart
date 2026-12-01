import 'package:drift/drift.dart';

import '../../shared/models/enums.dart';
import '../../shared/models/product.dart';
import '../../shared/models/product_document.dart';
import '../../shared/models/reminder.dart';
import '../../shared/models/user_profile.dart';
import 'tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    ProductRows,
    DocumentRows,
    ServiceEventRows,
    ReminderRuleRows,
    PendingDeletes,
    SyncStates,
    Profiles,
    Subscriptions,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.connection);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration =>
      MigrationStrategy(onCreate: (m) => m.createAll());

  /// Removes all local data (sign-out, account deletion, demo reset).
  Future<void> wipeAll() async {
    await transaction(() async {
      for (final t in allTables) {
        await delete(t).go();
      }
    });
  }
}

// ---------------------------------------------------------------------------
// Mappers Drift row ⇄ domain model
// ---------------------------------------------------------------------------

extension ProductRowMapper on ProductRow {
  Product get model => Product(
    id: id,
    userId: userId,
    name: name,
    category: category,
    brand: brand,
    modelNumber: modelNumber,
    serialNumber: serialNumber,
    purchaseDate: _d(purchaseDate),
    purchasePrice: purchasePrice,
    currency: currency,
    sellerName: sellerName,
    warrantyStartDate: _d(warrantyStartDate),
    warrantyEndDate: _d(warrantyEndDate),
    warrantyType: warrantyType,
    warrantyProvider: warrantyProvider,
    notes: notes,
    imagePath: imagePath,
    isArchived: isArchived,
    datesConfirmed: datesConfirmed,
    createdAt: DateTime.parse(createdAt),
    updatedAt: DateTime.parse(updatedAt),
  );
}

ProductRow productToRow(Product p, {required bool pendingSync}) => ProductRow(
  id: p.id,
  userId: p.userId,
  name: p.name,
  category: p.category,
  brand: p.brand,
  modelNumber: p.modelNumber,
  serialNumber: p.serialNumber,
  purchaseDate: _iso(p.purchaseDate),
  purchasePrice: p.purchasePrice,
  currency: p.currency,
  sellerName: p.sellerName,
  warrantyStartDate: _iso(p.warrantyStartDate),
  warrantyEndDate: _iso(p.warrantyEndDate),
  warrantyType: p.warrantyType,
  warrantyProvider: p.warrantyProvider,
  notes: p.notes,
  imagePath: p.imagePath,
  isArchived: p.isArchived,
  datesConfirmed: p.datesConfirmed,
  createdAt: p.createdAt.toUtc().toIso8601String(),
  updatedAt: p.updatedAt.toUtc().toIso8601String(),
  pendingSync: pendingSync,
);

extension DocumentRowMapper on DocumentRow {
  ProductDocument get model => ProductDocument(
    id: id,
    userId: userId,
    productId: productId,
    documentType: DocumentType.tryParse(documentType),
    originalFileName: originalFileName,
    storagePath: storagePath,
    mimeType: mimeType,
    fileSizeBytes: fileSizeBytes,
    capturedAt: capturedAt == null ? null : DateTime.tryParse(capturedAt!),
    createdAt: DateTime.parse(createdAt),
    updatedAt: updatedAt == null ? null : DateTime.tryParse(updatedAt!),
    uploadState: _uploadState(uploadState),
    localPath: localPath,
  );
}

DocumentRow documentToRow(ProductDocument d, {required bool pendingSync}) =>
    DocumentRow(
      id: d.id,
      userId: d.userId,
      productId: d.productId,
      documentType: d.documentType.value,
      originalFileName: d.originalFileName,
      storagePath: d.storagePath,
      mimeType: d.mimeType,
      fileSizeBytes: d.fileSizeBytes,
      capturedAt: d.capturedAt?.toUtc().toIso8601String(),
      createdAt: d.createdAt.toUtc().toIso8601String(),
      updatedAt: d.updatedAt?.toUtc().toIso8601String(),
      uploadState: d.uploadState.name,
      localPath: d.localPath,
      pendingSync: pendingSync,
    );

extension ServiceEventRowMapper on ServiceEventRow {
  ServiceEvent get model => ServiceEvent(
    id: id,
    userId: userId,
    productId: productId,
    serviceDate: _d(serviceDate),
    serviceCenter: serviceCenter,
    issueDescription: issueDescription,
    referenceNumber: referenceNumber,
    status: status,
    cost: cost,
    currency: currency,
    notes: notes,
    documentId: documentId,
    createdAt: DateTime.parse(createdAt),
    updatedAt: DateTime.parse(updatedAt),
  );
}

ServiceEventRow serviceEventToRow(
  ServiceEvent e, {
  required bool pendingSync,
}) => ServiceEventRow(
  id: e.id,
  userId: e.userId,
  productId: e.productId,
  serviceDate: _iso(e.serviceDate),
  serviceCenter: e.serviceCenter,
  issueDescription: e.issueDescription,
  referenceNumber: e.referenceNumber,
  status: e.status,
  cost: e.cost,
  currency: e.currency,
  notes: e.notes,
  documentId: e.documentId,
  createdAt: e.createdAt.toUtc().toIso8601String(),
  updatedAt: e.updatedAt.toUtc().toIso8601String(),
  pendingSync: pendingSync,
);

extension ReminderRuleRowMapper on ReminderRuleRow {
  ReminderRule get model => ReminderRule(
    id: id,
    userId: userId,
    productId: productId,
    daysBefore: daysBefore,
    localTimeMinutes: localTimeMinutes,
    enabled: enabled,
    createdAt: DateTime.parse(createdAt),
    updatedAt: updatedAt == null ? null : DateTime.tryParse(updatedAt!),
  );
}

ReminderRuleRow reminderRuleToRow(
  ReminderRule r, {
  required bool pendingSync,
}) => ReminderRuleRow(
  id: r.id,
  userId: r.userId,
  productId: r.productId,
  daysBefore: r.daysBefore,
  localTimeMinutes: r.localTimeMinutes,
  enabled: r.enabled,
  createdAt: r.createdAt.toUtc().toIso8601String(),
  updatedAt: r.updatedAt?.toUtc().toIso8601String(),
  pendingSync: pendingSync,
);

extension ProfileMapper on Profile {
  UserProfile get model => UserProfile(
    id: id,
    displayName: displayName,
    avatarPath: avatarPath,
    preferredCurrency: preferredCurrency,
    dateFormat: dateFormat,
    email: email,
    updatedAt: updatedAt == null ? null : DateTime.tryParse(updatedAt!),
  );
}

DateTime? _d(String? iso) =>
    (iso == null || iso.isEmpty) ? null : DateTime.tryParse(iso);

String? _iso(DateTime? date) =>
    date == null ? null : date.toIso8601String().substring(0, 10);

UploadState _uploadState(String value) => UploadState.values.firstWhere(
  (e) => e.name == value,
  orElse: () => UploadState.localOnly,
);
