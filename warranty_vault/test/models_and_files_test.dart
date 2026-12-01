import 'package:flutter_test/flutter_test.dart';
import 'package:warranty_vault/core/services/file_service.dart';
import 'package:warranty_vault/core/utils/wv_date.dart';
import 'package:warranty_vault/shared/models/enums.dart';
import 'package:warranty_vault/shared/models/product.dart';
import 'package:warranty_vault/shared/models/user_profile.dart';
import 'package:warranty_vault/shared/models/product_document.dart';

void main() {
  const service = FileService();

  group('FileService.validateUpload (docs/02.C, docs/08)', () {
    test('accepts valid pdf', () {
      final err = service.validateUpload(
        fileName: 'invoice.pdf',
        mimeType: 'application/pdf',
        sizeBytes: 1024,
      );
      expect(err, isNull);
    });

    test('accepts valid image types', () {
      const cases = {
        'image/jpeg': 'receipt.jpg',
        'image/png': 'scan.png',
        'image/heic': 'card.heic',
        'image/webp': 'pic.webp',
      };
      for (final entry in cases.entries) {
        final err = service.validateUpload(
          fileName: entry.value,
          mimeType: entry.key,
          sizeBytes: 500,
        );
        expect(err, isNull, reason: entry.key);
      }
    });

    test('rejects oversize files', () {
      final err = service.validateUpload(
        fileName: 'big.pdf',
        mimeType: 'application/pdf',
        sizeBytes: AllowedFileTypes.maxBytes + 1,
      );
      expect(err, isNotNull);
      expect(err!.userMessage, contains('MB'));
    });

    test('rejects empty files', () {
      final err = service.validateUpload(
        fileName: 'a.pdf',
        mimeType: 'application/pdf',
        sizeBytes: 0,
      );
      expect(err, isNotNull);
    });

    test('rejects disallowed MIME', () {
      final err = service.validateUpload(
        fileName: 'a.exe',
        mimeType: 'application/x-msdownload',
        sizeBytes: 100,
      );
      expect(err, isNotNull);
    });

    test('extension mismatch with mime is caught', () {
      final err = service.validateUpload(
        fileName: 'evil.sh',
        mimeType: 'application/pdf',
        sizeBytes: 100,
      );
      expect(err, isNotNull);
    });
  });

  group('Model JSON round trips', () {
    test('Product supabase json round trip', () {
      final p = Product(
        id: 'p1',
        userId: 'u1',
        name: 'Washing Machine',
        category: 'appliances',
        brand: 'LG',
        modelNumber: 'FHM1207SDL',
        serialNumber: 'SN123456',
        purchaseDate: DateTime(2026, 1, 10),
        purchasePrice: 32999,
        currency: 'INR',
        sellerName: 'Croma',
        warrantyStartDate: DateTime(2026, 1, 10),
        warrantyEndDate: DateTime(2027, 1, 10),
        warrantyType: 'manufacturer',
        notes: 'Front load 7kg',
        isArchived: false,
        datesConfirmed: true,
        createdAt: DateTime.utc(2026, 1, 10, 9),
        updatedAt: DateTime.utc(2026, 1, 10, 9),
      );
      final restored = Product.fromSupabaseJson(p.toSupabaseJson());
      expect(restored.name, p.name);
      expect(restored.warrantyEndDate, p.warrantyEndDate);
      expect(restored.purchasePrice, p.purchasePrice);
      expect(restored.categoryEnum, ProductCategory.appliances);
      expect(restored.status, ProductStatus.active);
    });

    test('ProductDocument supabase json round trip', () {
      final doc = ProductDocument(
        id: 'd1',
        userId: 'u1',
        productId: 'p1',
        documentType: DocumentType.invoice,
        originalFileName: 'invoice.pdf',
        storagePath: 'u1/p1/d1/invoice.pdf',
        mimeType: 'application/pdf',
        fileSizeBytes: 2048,
        createdAt: DateTime.utc(2026, 2, 1),
      );
      final restored = ProductDocument.fromSupabaseJson(doc.toSupabaseJson());
      expect(restored.documentType, DocumentType.invoice);
      expect(restored.storagePath, doc.storagePath);
      expect(restored.isPdf, isTrue);
      expect(restored.isImage, isFalse);
    });

    test('ServiceEvent supabase json round trip', () {
      final e = ServiceEvent(
        id: 'e1',
        userId: 'u1',
        productId: 'p1',
        serviceDate: DateTime(2026, 5, 2),
        serviceCenter: 'LG Service Hub',
        issueDescription: 'Not draining',
        referenceNumber: 'SR-88991',
        status: 'completed',
        cost: 850,
        currency: 'INR',
        createdAt: DateTime.utc(2026, 5, 2),
        updatedAt: DateTime.utc(2026, 5, 2),
      );
      final restored = ServiceEvent.fromSupabaseJson(e.toSupabaseJson());
      expect(restored.serviceCenter, e.serviceCenter);
      expect(restored.statusEnum, ServiceEventStatus.completed);
      expect(restored.cost, 850);
    });
  });

  group('Entitlement rules (docs/10)', () {
    SubscriptionEntitlement ent(String? status, DateTime? end) =>
        SubscriptionEntitlement(
          status: status,
          currentPeriodEnd: end,
          planId: 'wv_plus_monthly',
        );

    test('active within period → plus', () {
      expect(
        ent('active', DateTime.now().add(const Duration(days: 5))).isPlus,
        isTrue,
      );
    });

    test('grace period counts as plus', () {
      expect(
        ent(
          'in_grace_period',
          DateTime.now().add(const Duration(days: 1)),
        ).isPlus,
        isTrue,
      );
    });

    test('expired period → not plus', () {
      expect(
        ent('active', DateTime.now().subtract(const Duration(days: 1))).isPlus,
        isFalse,
      );
    });

    test('cancelled status → not plus', () {
      expect(
        ent('cancelled', DateTime.now().add(const Duration(days: 5))).isPlus,
        isFalse,
      );
    });

    test('missing status → not plus', () {
      expect(SubscriptionEntitlement.free.isPlus, isFalse);
    });
  });

  group('Free tier limits (docs/10)', () {
    test('15 products / 1 GB constants match the documented model', () {
      expect(AllowedFileTypes.freeProductLimit, 15);
      expect(AllowedFileTypes.freeStorageBytes, 1024 * 1024 * 1024);
      expect(AllowedFileTypes.maxBytes, 25 * 1024 * 1024);
    });
  });
}
