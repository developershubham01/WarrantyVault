import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../app_database.dart';
import '../daos/documents_dao.dart';
import '../daos/products_dao.dart';
import '../daos/reminders_dao.dart';
import '../daos/sync_dao.dart';
import '../../../shared/models/product.dart';
import '../../../shared/models/product_document.dart';
import '../../../shared/models/reminder.dart';
import '../../../shared/models/user_profile.dart';

/// Outcome of one sync pass, surfaced in the UI (Profile → sync status).
class SyncOutcome {
  const SyncOutcome({
    required this.at,
    this.pushedRows = 0,
    this.pulledRows = 0,
    this.uploadedFiles = 0,
    this.errors = const [],
  });

  final DateTime at;
  final int pushedRows;
  final int pulledRows;
  final int uploadedFiles;
  final List<String> errors;

  bool get hasErrors => errors.isNotEmpty;

  String get summary {
    if (errors.isNotEmpty) return 'Synced with issues';
    return 'Synced · $pushedRows sent · $pulledRows received';
  }
}

/// Offline-first sync between Drift and Supabase (docs/06, user phase 7).
///
/// Model:
///  * push: dirty local rows (pendingSync) are upserted (last-write-wins on
///    server `updated_at` compare done here via merge).
///  * delete: offline tombstones replayed as server deletes.
///  * pull: `updated_at > cursor` delta per table, merged against local rows.
///  * documents: metadata rows sync like rows; binaries upload when online
///    and download lazily on first open.
class SyncEngine {
  SyncEngine({
    required AppDatabase db,
    required ProductsDao productsDao,
    required DocumentsDao documentsDao,
    required RemindersDao remindersDao,
    required SyncDao syncDao,
    required SupabaseClient? client,
  }) : _db = db,
       _products = productsDao,
       _documents = documentsDao,
       _reminders = remindersDao,
       _sync = syncDao,
       _client = client;

  final AppDatabase _db;
  final ProductsDao _products;
  final DocumentsDao _documents;
  final RemindersDao _reminders;
  final SyncDao _sync;
  final SupabaseClient? _client;

  bool get _enabled => _client != null;

  static const _tables = [
    'products',
    'documents',
    'service_events',
    'reminder_preferences',
  ];

  Future<SyncOutcome> syncAll(String userId) async {
    final errors = <String>[];
    var pushed = 0;
    var pulled = 0;
    var uploaded = 0;

    if (!_enabled) {
      return SyncOutcome(
        at: DateTime.now(),
        errors: const ['Cloud sync is not configured'],
      );
    }

    try {
      await _replayDeletes(userId);
    } catch (e) {
      errors.add('Deletes failed: ${_short(e)}');
    }

    try {
      pushed += await _pushProducts(userId);
    } catch (e) {
      errors.add('Products push failed: ${_short(e)}');
    }
    try {
      pushed += await _pushServiceEvents(userId);
    } catch (e) {
      errors.add('Service history push failed: ${_short(e)}');
    }
    try {
      pushed += await _pushReminderRules(userId);
    } catch (e) {
      errors.add('Reminder push failed: ${_short(e)}');
    }

    try {
      uploaded = await _uploadPendingFiles(userId);
    } catch (e) {
      errors.add('Document upload failed: ${_short(e)}');
    }

    final nowIso = DateTime.now().toUtc().toIso8601String();
    try {
      pulled += await _pullProducts(userId, nowIso);
      pulled += await _pullDocuments(userId, nowIso);
      pulled += await _pullServiceEvents(userId, nowIso);
      pulled += await _pullReminderRules(userId, nowIso);
      await _pullProfileAndSubscription(userId);
    } catch (e) {
      errors.add('Pull failed: ${_short(e)}');
    }

    debugPrint(
      '[sync] pushed=$pushed pulled=$pulled uploaded=$uploaded errors=$errors',
    );
    return SyncOutcome(
      at: DateTime.now(),
      pushedRows: pushed,
      pulledRows: pulled,
      uploadedFiles: uploaded,
      errors: errors,
    );
  }

  // ----------------------------------------------------------------- deletes

  Future<void> _replayDeletes(String userId) async {
    final tombstones = await _sync.pendingDeletes();
    for (final t in tombstones) {
      try {
        await _client!.from(t.remoteTable).delete().match({'id': t.id});
        await _sync.removePendingDelete(t.id);
      } catch (e) {
        // Keep tombstone for retry; if the row is already gone (404-ish), drop it.
        final msg = e.toString();
        if (msg.contains('PGRST116') || msg.contains('0 rows')) {
          await _sync.removePendingDelete(t.id);
        } else {
          rethrow;
        }
      }
    }
  }

  // -------------------------------------------------------------------- push

  Future<int> _pushProducts(String userId) async {
    final dirty = await _products.dirtyRows(userId);
    for (final row in dirty) {
      final product = row.model;
      await _client!.from('products').upsert(product.toSupabaseJson());
      await _products.markSynced(row.id);
    }
    return dirty.length;
  }

  Future<int> _pushServiceEvents(String userId) async {
    final dirty = await _products.dirtyServiceEvents(userId);
    for (final row in dirty) {
      await _client!.from('service_events').upsert(row.model.toSupabaseJson());
      await _products.markServiceEventSynced(row.id);
    }
    return dirty.length;
  }

  Future<int> _pushReminderRules(String userId) async {
    final dirty = await _reminders.dirtyRows(userId);
    for (final row in dirty) {
      await _client!
          .from('reminder_preferences')
          .upsert(row.model.toSupabaseJson());
      await _reminders.markSynced(row.id);
    }
    return dirty.length;
  }

  /// Uploads document binaries whose metadata row is already/being synced.
  Future<int> _uploadPendingFiles(String userId) async {
    final dirty = await _documents.dirtyRows(userId);
    var count = 0;
    for (final row in dirty) {
      final doc = row.model;
      if (doc.uploadState == UploadState.uploading) continue;
      if (doc.localPath == null) {
        // Metadata-only row (pulled from another device): nothing to upload.
        await _documents.markSynced(doc.id);
        continue;
      }
      final file = File(doc.localPath!);
      if (!await file.exists()) {
        await _documents.updateState(doc.id, UploadState.failed.name);
        continue;
      }
      try {
        await _documents.updateState(doc.id, UploadState.uploading.name);
        await _client!.storage
            .from('product-documents')
            .upload(
              doc.storagePath,
              file,
              fileOptions: const FileOptions(upsert: true),
            );
        await _documents.updateState(doc.id, UploadState.synced.name);
        await _documents.markSynced(doc.id);
        count++;
      } catch (e) {
        await _documents.updateState(doc.id, UploadState.failed.name);
        rethrow;
      }
    }
    return count;
  }

  // -------------------------------------------------------------------- pull

  Future<int> _pullProducts(String userId, String nowIso) async {
    final cursor = await _sync.lastPulledAt('products');
    final rows = await _client!
        .from('products')
        .select()
        .gte('updated_at', cursor ?? '1970-01-01T00:00:00Z');
    var pulled = 0;
    for (final json in (rows as List).cast<Map<String, dynamic>>()) {
      if ((json['user_id'] as String?) != userId) continue;
      final remote = Product.fromSupabaseJson(json);
      final local = await _products.getById(remote.id);
      // Last-write-wins: never clobber dirty local edits that are newer.
      if (local != null && local.pendingSync) {
        if (DateTime.parse(local.updatedAt).isAfter(remote.updatedAt.toUtc()))
          continue;
      }
      await _products.upsert(productToRow(remote, pendingSync: false));
      pulled++;
    }
    await _sync.setLastPulledAt('products', nowIso);
    return pulled;
  }

  Future<int> _pullDocuments(String userId, String nowIso) async {
    final cursor = await _sync.lastPulledAt('documents');
    final rows = await _client!
        .from('documents')
        .select()
        .gte('updated_at', cursor ?? '1970-01-01T00:00:00Z');
    var pulled = 0;
    for (final json in (rows as List).cast<Map<String, dynamic>>()) {
      if ((json['user_id'] as String?) != userId) continue;
      final remote = ProductDocument.fromSupabaseJson(json);
      final local = await _documents.getById(remote.id);
      if (local != null && local.pendingSync) {
        final localUpdated =
            DateTime.tryParse(local.updatedAt ?? local.createdAt) ??
            DateTime(1970);
        final remoteUpdated = (remote.updatedAt ?? remote.createdAt).toUtc();
        if (localUpdated.isAfter(remoteUpdated)) continue;
      }
      // Keep any already-downloaded local file reference.
      await _documents.upsert(
        DocumentRow(
          id: remote.id,
          userId: remote.userId,
          productId: remote.productId,
          documentType: remote.documentType.value,
          originalFileName: remote.originalFileName,
          storagePath: remote.storagePath,
          mimeType: remote.mimeType,
          fileSizeBytes: remote.fileSizeBytes,
          capturedAt: remote.capturedAt?.toUtc().toIso8601String(),
          createdAt: remote.createdAt.toUtc().toIso8601String(),
          updatedAt: remote.updatedAt?.toUtc().toIso8601String(),
          uploadState: UploadState.synced.name,
          localPath: local?.localPath,
          pendingSync: false,
        ),
      );
      pulled++;
    }
    await _sync.setLastPulledAt('documents', nowIso);
    return pulled;
  }

  Future<int> _pullServiceEvents(String userId, String nowIso) async {
    final cursor = await _sync.lastPulledAt('service_events');
    final rows = await _client!
        .from('service_events')
        .select()
        .gte('updated_at', cursor ?? '1970-01-01T00:00:00Z');
    var pulled = 0;
    for (final json in (rows as List).cast<Map<String, dynamic>>()) {
      if ((json['user_id'] as String?) != userId) continue;
      final remote = ServiceEvent.fromSupabaseJson(json);
      final existing = await (_db.select(
        _db.serviceEventRows,
      )..where((t) => t.id.equals(remote.id))).getSingleOrNull();
      if (existing != null && existing.pendingSync) {
        if (DateTime.parse(existing.updatedAt)
            .isAfter(remote.updatedAt.toUtc()))
          continue;
      }
      await _products.upsertServiceEvent(
        serviceEventToRow(remote, pendingSync: false),
      );
      pulled++;
    }
    await _sync.setLastPulledAt('service_events', nowIso);
    return pulled;
  }

  Future<int> _pullReminderRules(String userId, String nowIso) async {
    final cursor = await _sync.lastPulledAt('reminder_preferences');
    final rows = await _client!
        .from('reminder_preferences')
        .select()
        .gte('created_at', cursor ?? '1970-01-01T00:00:00Z');
    var pulled = 0;
    for (final json in (rows as List).cast<Map<String, dynamic>>()) {
      if ((json['user_id'] as String?) != userId) continue;
      final remote = ReminderRule.fromSupabaseJson(json);
      final existing = await _reminders.getById(remote.id);
      if (existing != null && existing.pendingSync) {
        final localUpdated =
            DateTime.tryParse(existing.updatedAt ?? existing.createdAt) ??
            DateTime(1970);
        final remoteUpdated = (remote.updatedAt ?? remote.createdAt).toUtc();
        if (localUpdated.isAfter(remoteUpdated)) continue;
      }
      await _reminders.upsert(reminderRuleToRow(remote, pendingSync: false));
      pulled++;
    }
    await _sync.setLastPulledAt('reminder_preferences', nowIso);
    return pulled;
  }

  Future<void> _pullProfileAndSubscription(String userId) async {
    try {
      final profileJson = await _client!
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();
      if (profileJson != null) {
        final profile = UserProfile.fromSupabaseJson(profileJson);
        await _sync.upsertProfile(
          Profile(
            id: profile.id,
            displayName: profile.displayName,
            avatarPath: profile.avatarPath,
            preferredCurrency: profile.preferredCurrency,
            dateFormat: profile.dateFormat,
            email: profile.email,
            updatedAt: profile.updatedAt?.toUtc().toIso8601String(),
          ),
        );
      }
    } catch (e) {
      debugPrint('[sync] profile pull skipped: ${_short(e)}');
    }

    try {
      final subJson = await _client!
          .from('subscriptions')
          .select()
          .eq('user_id', userId)
          .maybeSingle();
      if (subJson != null) {
        final ent = SubscriptionEntitlement.fromJson(subJson);
        await _sync.upsertSubscription(
          Subscription(
            userId: userId,
            provider: ent.provider,
            planId: ent.planId,
            status: ent.status,
            currentPeriodEnd: ent.currentPeriodEnd?.toUtc().toIso8601String(),
            updatedAt: DateTime.now().toUtc().toIso8601String(),
          ),
        );
      }
    } catch (e) {
      debugPrint('[sync] subscription pull skipped: ${_short(e)}');
    }
  }

  String _short(Object e) {
    final first = e.toString().split('\n').first;
    return first.length <= 80 ? first : first.substring(0, 80);
  }
}
