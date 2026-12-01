import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:csv/csv.dart';

import '../../../core/database/app_database.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/database/daos/products_dao.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/wv_date.dart';
import '../../../shared/models/product.dart';
import '../../../shared/models/product_document.dart' show ServiceEvent;
import '../../auth/presentation/auth_controller.dart';
import '../../documents/data/document_repository.dart';

/// Data export (docs/09): metadata as CSV + JSON, plus a best-effort copy of
/// every locally-cached document, packaged as a zip and handed to the
/// platform share sheet. Ownership is implicit — only the signed-in user's
/// rows are read (RLS mirrors this server-side).
class ExportService {
  ExportService(this._ref);

  final Ref _ref;

  Future<File> buildCsv(String userId) async {
    final rows = await _ref
        .read(productsDaoProvider)
        .watchProducts(userId)
        .first;
    final products = rows.map((r) => r.model).toList();

    final events = await _ref
        .read(productsDaoProvider)
        .allServiceEvents(userId);

    final csv = CsvEncoder().convert([
      [
        'id',
        'name',
        'category',
        'brand',
        'model_number',
        'serial_number',
        'purchase_date',
        'purchase_price',
        'currency',
        'seller_name',
        'warranty_start_date',
        'warranty_end_date',
        'warranty_type',
        'warranty_provider',
        'is_archived',
        'notes',
        'created_at',
      ],
      ...products.map(
        (p) => [
          p.id,
          p.name,
          p.category,
          p.brand,
          p.modelNumber,
          p.serialNumber,
          WvDate.toIso(p.purchaseDate),
          p.purchasePrice,
          p.currency,
          p.sellerName,
          WvDate.toIso(p.warrantyStartDate),
          WvDate.toIso(p.warrantyEndDate),
          p.warrantyType,
          p.warrantyProvider,
          p.isArchived,
          p.notes,
          p.createdAt.toIso8601String(),
        ],
      ),
    ]);

    final serviceCsv = CsvEncoder().convert([
      [
        'id',
        'product_id',
        'service_date',
        'service_center',
        'issue',
        'reference',
        'status',
        'cost',
        'notes',
      ],
      ...events.map(
        (e) => [
          e.id,
          e.productId,
          WvDate.toIso(e.model.serviceDate),
          e.serviceCenter,
          e.issueDescription,
          e.referenceNumber,
          e.status,
          e.cost,
          e.notes,
        ],
      ),
    ]);

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/warranty_vault_products_${_stamp()}.csv');
    await file.writeAsString('Products\n$csv\n\nService history\n$serviceCsv');
    return file;
  }

  Future<File> buildJson(String userId) async {
    final products =
        (await _ref.read(productsDaoProvider).watchProducts(userId).first)
            .map((r) => r.model)
            .toList();
    final events =
        (await _ref.read(productsDaoProvider).allServiceEvents(userId))
            .map((r) => r.model)
            .toList();
    final docs = await _ref
        .read(documentRepositoryProvider)
        .watchAll(userId)
        .first;

    final payload = {
      'app': 'WarrantyVault',
      'format': 1,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'products': products.map((p) => p.toSupabaseJson()).toList(),
      'service_events': events.map((e) => e.toSupabaseJson()).toList(),
      'documents': docs
          .map(
            (d) => {
              'id': d.id,
              'product_id': d.productId,
              'document_type': d.documentType.value,
              'file_name': d.originalFileName,
              'mime_type': d.mimeType,
              'size_bytes': d.fileSizeBytes,
              'created_at': d.createdAt.toIso8601String(),
            },
          )
          .toList(),
    };

    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/warranty_vault_export_${_stamp()}.json');
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(payload),
    );
    return file;
  }

  /// CSV + JSON + local document copies zipped, ready to share.
  Future<File> buildFullArchive(String userId) async {
    final csv = await buildCsv(userId);
    final json = await buildJson(userId);
    final encoder = ZipEncoder();
    final archive = Archive()
      ..addFile(
        ArchiveFile('products.csv', csv.lengthSync(), csv.readAsBytesSync()),
      )
      ..addFile(
        ArchiveFile('data.json', json.lengthSync(), json.readAsBytesSync()),
      );

    final docs = await _ref
        .read(documentRepositoryProvider)
        .watchAll(userId)
        .first;
    for (final doc in docs) {
      final path = doc.localPath;
      if (path == null) continue;
      final f = File(path);
      if (await f.exists()) {
        final bytes = await f.readAsBytes();
        archive.addFile(
          ArchiveFile(
            'documents/${doc.id}_${doc.originalFileName}',
            bytes.length,
            bytes,
          ),
        );
      }
    }

    final dir = await getTemporaryDirectory();
    final out = File('${dir.path}/warranty_vault_export_${_stamp()}.zip');
    await out.writeAsBytes(encoder.encode(archive)!);
    return out;
  }

  Future<void> share(File file) async {
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path)], text: 'WarrantyVault data export'),
    );
  }

  String _stamp() => DateTime.now()
      .toUtc()
      .toIso8601String()
      .replaceAll(RegExp(r'[:.]'), '-')
      .substring(0, 19);
}

final Provider<ExportService> exportServiceProvider = Provider<ExportService>(
  (ref) => ExportService(ref),
);
