import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/config/supabase_client.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/daos/documents_dao.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/database/sync/sync_provider.dart';
import '../../../core/errors/failures.dart';
import '../../../core/services/file_service.dart';
import '../../../core/utils/result.dart';
import '../../../core/utils/uuid.dart';
import '../../../shared/models/enums.dart';
import '../../../shared/models/product_document.dart';
import '../../auth/presentation/auth_controller.dart';

/// Document repository: validates, stores a private local copy, then uploads
/// to the private `product-documents` bucket (docs/06, docs/09).
class DocumentRepository {
  DocumentRepository(this._ref);

  final Ref _ref;
  final _uuid = const Uuid();

  DocumentsDao get _dao => _ref.read(documentsDaoProvider);
  FileService get _files => const FileService();

  Stream<List<ProductDocument>> watchForProduct(String productId) => _dao
      .watchForProduct(productId)
      .map((rows) => rows.map((r) => r.model).toList());

  Stream<List<ProductDocument>> watchAll(String userId) =>
      _dao.watchAll(userId).map((rows) => rows.map((r) => r.model).toList());

  Future<ProductDocument?> getById(String id) async =>
      (await _dao.getById(id))?.model;

  /// Creates metadata + local copy; the binary upload happens on the next
  /// sync (or immediately via [retryUpload]). Returns failure-safe result.
  Future<Result<ProductDocument>> addFromFile({
    required File file,
    required String userId,
    String? productId,
    required DocumentType type,
  }) async {
    final mime = await _files.detectMimeType(file);
    final size = await file.length();
    final validation = _files.validateUpload(
      fileName: file.path.split(Platform.pathSeparator).last,
      mimeType: mime,
      sizeBytes: size,
    );
    if (validation != null) return Result.failure(validation);

    final id = _uuid.v4();
    final safeName = _sanitize(file.path.split(Platform.pathSeparator).last);
    final storagePath = '$userId/${productId ?? 'unlinked'}/$id/$safeName';

    File? localCopy;
    try {
      localCopy = await _files.persistLocally(file, id);
    } catch (e) {
      return Result.failure(
        const StorageFailure('Could not read that file. Try again.'),
      );
    }

    final doc = ProductDocument(
      id: id,
      userId: userId,
      productId: productId,
      documentType: type,
      originalFileName: safeName,
      storagePath: storagePath,
      mimeType: mime,
      fileSizeBytes: size,
      capturedAt: DateTime.now().toUtc(),
      createdAt: DateTime.now().toUtc(),
      uploadState: UploadState.localOnly,
      localPath: localCopy.path,
    );

    await _dao.upsert(documentToRow(doc, pendingSync: true));
    _triggerSync(userId, uploadOnly: true);
    return Result.success(doc);
  }

  Future<Result<ProductDocument>> rename(String id, String newName) async {
    final row = await _dao.getById(id);
    if (row == null) {
      return Result.failure(const StorageFailure('Document not found.'));
    }
    final updated = row.model.copyWith(
      originalFileName: _sanitize(newName),
      updatedAt: DateTime.now().toUtc(),
    );
    await _dao.upsert(documentToRow(updated, pendingSync: true));
    _triggerSync(updated.userId);
    return Result.success(updated);
  }

  Future<void> delete(ProductDocument doc) async {
    try {
      await SupabaseBootstrap.clientOrNull?.storage
          .from('product-documents')
          .remove([doc.storagePath]);
    } catch (_) {
      // Server-side removal retried via tombstone if the row still exists.
    }
    await _files.deleteQuietly(doc.localPath);
    await _dao.deleteById(doc.id);
    if (!doc.userId.startsWith('local-')) {
      await _ref
          .read(syncDaoProvider)
          .addPendingDelete(
            remoteId: doc.id,
            tableName: 'documents',
            userId: doc.userId,
          );
    }
    _triggerSync(doc.userId);
  }

  /// Re-attempt a failed upload.
  Future<void> retryUpload(ProductDocument doc) async {
    await _dao.updateState(doc.id, UploadState.localOnly.name);
    _triggerSync(doc.userId, uploadOnly: true);
  }

  /// Short-lived signed URL for preview/download (docs/06: short-lived,
  /// server-side ownership enforced by storage policies).
  Future<Result<String>> signedUrl(
    ProductDocument doc, {
    int expirySeconds = 300,
  }) async {
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) {
      return Result.failure(
        const NetworkFailure('Cloud access is not configured.'),
      );
    }
    try {
      final url = await client.storage
          .from('product-documents')
          .createSignedUrl(doc.storagePath, expirySeconds);
      return Result.success(url);
    } catch (e) {
      return Result.failure(
        const StorageFailure(
          'Could not open the document. Check your connection.',
        ),
      );
    }
  }

  /// Downloads the remote file into the local cache and returns the path.
  Future<Result<String>> downloadToLocal(ProductDocument doc) async {
    if (doc.localPath != null && await File(doc.localPath!).exists()) {
      return Result.success(doc.localPath!);
    }
    final client = SupabaseBootstrap.clientOrNull;
    if (client == null) {
      return Result.failure(
        const NetworkFailure('Cloud access is not configured.'),
      );
    }
    try {
      final bytes = await client.storage
          .from('product-documents')
          .download(doc.storagePath);
      final file = await _files.writeTemp(doc.id, bytes);
      await _dao.updateState(
        doc.id,
        doc.uploadState.name,
        localPath: file.path,
      );
      return Result.success(file.path);
    } catch (e) {
      return Result.failure(
        const StorageFailure(
          'Download failed. Check your connection and retry.',
        ),
      );
    }
  }

  String _sanitize(String name) {
    final cleaned = name
        .replaceAll(RegExp(r'[^\w\-. ()+]'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return cleaned.isEmpty ? 'document' : cleaned;
  }

  void _triggerSync(String userId, {bool uploadOnly = false}) {
    if (userId.startsWith('local-')) return;
    Future<void>.microtask(() {
      _ref.read(syncEngineProvider(userId)).syncAll(userId);
    });
  }
}

final Provider<DocumentRepository> documentRepositoryProvider =
    Provider<DocumentRepository>((ref) => DocumentRepository(ref));

/// Live document list for one product.
final productDocsStreamProvider = StreamProvider.autoDispose
    .family<List<ProductDocument>, String>((ref, productId) {
      return ref.watch(documentRepositoryProvider).watchForProduct(productId);
    });

/// Live document list for the whole account.
final allDocsStreamProvider = StreamProvider.autoDispose
    .family<List<ProductDocument>, String>((ref, userId) {
      return ref.watch(documentRepositoryProvider).watchAll(userId);
    });
