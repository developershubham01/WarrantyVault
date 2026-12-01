import 'package:flutter_test/flutter_test.dart';
import 'package:warranty_vault/features/scanner/logic/receipt_parser.dart';

void main() {
  const parser = ReceiptParser();

  group('ReceiptParser', () {
    test('extracts labelled total, invoice number and dates', () {
      const text = '''
      ELECTRONIC MART
      42 MG Road, Bengaluru
      GSTIN: 29ABCDE1234F1Z5
      Tax Invoice No: INV-2026-00432
      Date: 12/03/2026
      --------------------------------
      Samsung Galaxy Buds 3 Pro   12,999.00
      Subtotal                    12,999.00
      GST 18%                      2,339.82
      TOTAL AMOUNT                15,338.82
      Thank you for shopping!
      ''';
      final s = parser.parse(text);
      expect(s.invoiceNumber, 'INV-2026-00432');
      expect(s.totalAmount, 15338.82);
      expect(s.purchaseDates, isNotEmpty);
      expect(s.purchaseDates.first.value, DateTime(2026, 3, 12));
      expect(s.merchant, isNotNull);
    });

    test('multiple dates are all returned (user must choose)', () {
      const text = '''
      Bill Date: 02/01/2026
      Delivery Date: 05/01/2026
      Warranty valid till 04/01/2027
      ''';
      final s = parser.parse(text);
      expect(s.purchaseDates.length, greaterThanOrEqualTo(2));
      // Labelled dates get the higher confidence.
      expect(s.purchaseDates.first.confidence, 0.9);
    });

    test('dd/mm vs mm/dd stays deterministic dd/mm', () {
      final s = parser.parse('Date: 05/01/2026');
      expect(s.purchaseDates.first.value.day, 5);
      expect(s.purchaseDates.first.value.month, 1);
    });

    test('month-name dates parsed', () {
      final s = parser.parse('Purchased on 4 May 2026');
      expect(s.purchaseDates.first.value, DateTime(2026, 5, 4));
    });

    test('currency-prefixed totals found', () {
      final s = parser.parse('Total: ₹8,499.00');
      expect(s.totalAmount, 8499.0);
    });

    test('serial numbers and IMEI captured', () {
      const text = '''
      S/N: SNX9K2LM8P
      IMEI: 356938035643809
      ''';
      final s = parser.parse(text);
      expect(s.serials, contains('SNX9K2LM8P'));
      expect(s.serials, contains('356938035643809'));
    });

    test('warranty hints parsed as suggestions only', () {
      final s = parser.parse('1 year warranty from date of purchase');
      expect(s.warrantyHints, hasLength(1));
      expect(s.warrantyHints.first.months, 12);
    });

    test('warranty months variant', () {
      final s = parser.parse('6 months warranty');
      expect(s.warrantyHints.first.months, 6);
    });

    test('nonsense dates are rejected', () {
      final s = parser.parse('Date: 99/99/9999  Date: 32/13/2026');
      expect(s.purchaseDates, isEmpty);
    });

    test('far-future dates rejected (sanity window +90 days)', () {
      final s = parser.parse('Date: 01/01/2099');
      expect(s.purchaseDates, isEmpty);
    });

    test('merchant skips noise lines', () {
      final s = parser.parse('''
      TAX INVOICE
      CROMA ELECTRONICS
      ''');
      expect(s.merchant, 'CROMA ELECTRONICS');
    });

    test('empty text yields empty suggestion', () {
      final s = parser.parse('');
      expect(s.isEmpty, isTrue);
    });
  });
}
