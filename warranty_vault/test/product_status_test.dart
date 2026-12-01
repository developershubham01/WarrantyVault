import 'package:flutter_test/flutter_test.dart';
import 'package:warranty_vault/core/utils/wv_date.dart';
import 'package:warranty_vault/shared/models/product.dart';

void main() {
  DateTime d(int y, int m, int day) => DateTime(y, m, day);

  group('computeStatus', () {
    test('no dates → noWarranty', () {
      expect(
        computeStatus(
          todayDate: d(2026, 6, 15),
          warrantyStart: null,
          warrantyEnd: null,
          datesConfirmed: true,
        ),
        ProductStatus.noWarranty,
      );
    });

    test('contradictory dates → needsReview (even if confirmed)', () {
      expect(
        computeStatus(
          todayDate: d(2026, 6, 15),
          warrantyStart: d(2026, 1, 1),
          warrantyEnd: d(2025, 12, 31),
          datesConfirmed: true,
        ),
        ProductStatus.needsReview,
      );
    });

    test('unconfirmed dates → needsReview regardless of window', () {
      expect(
        computeStatus(
          todayDate: d(2026, 6, 15),
          warrantyStart: d(2026, 1, 1),
          warrantyEnd: d(2027, 1, 1),
          datesConfirmed: false,
        ),
        ProductStatus.needsReview,
      );
    });

    test('future start → upcoming', () {
      expect(
        computeStatus(
          todayDate: d(2026, 6, 15),
          warrantyStart: d(2026, 7, 1),
          warrantyEnd: d(2027, 7, 1),
          datesConfirmed: true,
        ),
        ProductStatus.upcoming,
      );
    });

    test('start today → active (inclusive)', () {
      expect(
        computeStatus(
          todayDate: d(2026, 6, 15),
          warrantyStart: d(2026, 6, 15),
          warrantyEnd: d(2027, 6, 15),
          datesConfirmed: true,
        ),
        ProductStatus.active,
      );
    });

    test('day after end → expired', () {
      expect(
        computeStatus(
          todayDate: d(2027, 6, 16),
          warrantyStart: d(2026, 6, 15),
          warrantyEnd: d(2027, 6, 15),
          datesConfirmed: true,
        ),
        ProductStatus.expired,
      );
    });

    test('end today → expiringSoon (last day of coverage)', () {
      expect(
        computeStatus(
          todayDate: d(2027, 6, 15),
          warrantyStart: d(2026, 6, 15),
          warrantyEnd: d(2027, 6, 15),
          datesConfirmed: true,
        ),
        ProductStatus.expiringSoon,
      );
    });

    test('exactly on warning boundary (30 days) → expiringSoon', () {
      expect(
        computeStatus(
          todayDate: d(2027, 5, 16),
          warrantyStart: d(2026, 6, 15),
          warrantyEnd: d(2027, 6, 15),
          datesConfirmed: true,
        ),
        ProductStatus.expiringSoon,
      );
    });

    test('31 days out → active', () {
      expect(
        computeStatus(
          todayDate: d(2027, 5, 15),
          warrantyStart: d(2026, 6, 15),
          warrantyEnd: d(2027, 6, 15),
          datesConfirmed: true,
        ),
        ProductStatus.active,
      );
    });

    test('custom warning window', () {
      expect(
        computeStatus(
          todayDate: d(2027, 5, 15),
          warrantyStart: d(2026, 6, 15),
          warrantyEnd: d(2027, 6, 15),
          datesConfirmed: true,
          warningWindowDays: 45,
        ),
        ProductStatus.expiringSoon,
      );
    });

    test('leap year: Feb 29 end date handled', () {
      expect(
        computeStatus(
          todayDate: d(2028, 2, 1),
          warrantyStart: d(2027, 3, 1),
          warrantyEnd: d(2028, 2, 29),
          datesConfirmed: true,
        ),
        ProductStatus.expiringSoon,
      );
    });

    test('leap year: day after Feb 29 → expired', () {
      expect(
        computeStatus(
          todayDate: d(2028, 3, 1),
          warrantyStart: d(2027, 3, 1),
          warrantyEnd: d(2028, 2, 29),
          datesConfirmed: true,
        ),
        ProductStatus.expired,
      );
    });

    test('month boundary: end Jan 31 → Feb 1 is expired', () {
      expect(
        computeStatus(
          todayDate: d(2027, 2, 1),
          warrantyStart: d(2026, 2, 1),
          warrantyEnd: d(2027, 1, 31),
          datesConfirmed: true,
        ),
        ProductStatus.expired,
      );
    });

    test('needsReview beats expired for contradictory dates', () {
      expect(
        computeStatus(
          todayDate: d(2026, 6, 15),
          warrantyStart: d(2026, 5, 1),
          warrantyEnd: d(2026, 4, 1),
          datesConfirmed: true,
        ),
        ProductStatus.needsReview,
      );
    });
  });

  group('WvDate', () {
    test('dateOnly strips time', () {
      final dt = DateTime(2026, 3, 5, 14, 32, 11);
      expect(WvDate.dateOnly(dt), DateTime(2026, 3, 5));
    });

    test('daysBetween handles order and time', () {
      final a = DateTime(2026, 1, 1, 23, 59);
      final b = DateTime(2026, 1, 2, 0, 1);
      expect(WvDate.daysBetween(a, b), 1);
      expect(WvDate.daysBetween(b, a), -1);
    });

    test('round trip iso', () {
      final date = d(2026, 12, 31);
      final iso = WvDate.toIso(date);
      expect(iso, '2026-12-31');
      expect(WvDate.tryParseIso(iso), date);
    });

    test('tryParseIso tolerates timestamps', () {
      expect(WvDate.tryParseIso('2026-01-02T18:00:00Z'), d(2026, 1, 2));
      expect(WvDate.tryParseIso(null), isNull);
      expect(WvDate.tryParseIso('garbage'), isNull);
    });

    test('flexible parsing of user formats', () {
      expect(WvDate.tryParseFlexible('2026-05-04'), d(2026, 5, 4));
      expect(WvDate.tryParseFlexible('04/05/2026'), d(2026, 5, 4));
      expect(WvDate.tryParseFlexible('4 May 2026'), d(2026, 5, 4));
      expect(WvDate.tryParseFlexible('4 Maytember 2026'), isNull);
    });
  });
}
