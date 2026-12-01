/// Heuristic receipt parsing for OCR results (docs/08).
///
/// Output is ALWAYS a *suggestion*: fields are optional, ambiguous values
/// (multiple dates) are returned as a list, and the UI forces review before
/// anything is saved. Pure Dart — no Flutter dependencies — so it is fully
/// unit-testable (docs/12).
library;

class OcrSuggestion {
  const OcrSuggestion({
    this.merchant,
    this.invoiceNumber,
    this.purchaseDates = const [],
    this.totalAmount,
    this.serials = const [],
    this.warrantyHints = const [],
    this.itemLines = const [],
    this.rawConfidence,
  });

  final String? merchant;
  final String? invoiceNumber;

  /// All plausible dates found, labeled (docs/08: "if OCR detects multiple
  /// dates, ask the user to choose").
  final List<OcrDate> purchaseDates;

  final double? totalAmount;
  final List<String> serials;

  /// Warranty durations like "1 year warranty" — suggestions only, never
  /// saved as confirmed expiry (docs/08 critical safeguards).
  final List<OcrWarrantyHint> warrantyHints;
  final List<String> itemLines;
  final double? rawConfidence;

  bool get isEmpty =>
      merchant == null &&
      invoiceNumber == null &&
      purchaseDates.isEmpty &&
      totalAmount == null &&
      serials.isEmpty &&
      warrantyHints.isEmpty;
}

class OcrDate {
  const OcrDate({
    required this.value,
    required this.label,
    required this.confidence,
  });

  final DateTime value;
  final String label;
  final double confidence; // 0..1
}

class OcrWarrantyHint {
  const OcrWarrantyHint({required this.months, required this.sourceLine});

  final int months;
  final String sourceLine;

  String get label => months == 12
      ? '1 year'
      : months % 12 == 0
      ? '${months ~/ 12} years'
      : '$months months';
}

class ReceiptParser {
  const ReceiptParser();

  static final _dateFormats = <RegExp, String>{
    RegExp(r'\b(\d{4})-(\d{1,2})-(\d{1,2})\b'): 'ymd',
    RegExp(r'\b(\d{1,2})[/.-](\d{1,2})[/.-](\d{2,4})\b'): 'dmy',
    RegExp(
      r'\b(\d{1,2})[ -]?(jan|feb|mar|apr|may|jun|jul|aug|sep|oct|nov|dec)[a-z]*[ -]?(\d{2,4})\b',
      caseSensitive: false,
    ): 'dmony',
  };

  static final _totalRe = RegExp(
    r'(?:grand\s*total|net\s*amount|total\s*amount|amount\s*payable|bill\s*amount|total)\s*[:\-]?\s*(?:inr|rs\.?|₹|\$|€|£)?\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
    caseSensitive: false,
  );

  static final _anyAmountRe = RegExp(
    r'(?:inr|rs\.?|₹|\$|€|£)\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)',
    caseSensitive: false,
  );

  static final _invoiceRe = RegExp(
    r'(?:invoice|inv|bill|tax\s*invoice|receipt)\s*(?:no\.?|number|#|id)?\s*[:\-]?\s*([A-Z0-9][A-Z0-9\-/_.]{2,})',
    caseSensitive: false,
  );

  static final _serialRe = RegExp(
    r'(?:s\.?/?n\.?|serial\s*(?:no\.?|number|#)?|imei)\s*[:\-]?\s*([A-Z0-9][A-Z0-9\-/]{4,})',
    caseSensitive: false,
  );

  static final _warrantyRe = RegExp(
    r'(\d{1,2})\s*(?:year|yr|month|mon|mo)s?\s*(?:warranty|guarantee|warrenty)',
    caseSensitive: false,
  );

  static final _merchantNoise = RegExp(
    r'^(tax\s*invoice|invoice|receipt|bill|cash\s*memo|customer\s*copy|original\s*for\s*recipient|thanks|thank\s*you|gst|gstin|pan|state|phone|tel|www\.|http|email|e-?mail|address|date|no\.?)',
    caseSensitive: false,
  );

  OcrSuggestion parse(String rawText) {
    final lines = rawText
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList(growable: false);

    final dates = <OcrDate>[];
    for (final line in lines) {
      for (final entry in _dateFormats.entries) {
        for (final m in entry.key.allMatches(line)) {
          final parsed = _parseWithFormat(m, entry.value);
          if (parsed != null) {
            final hasLabel = RegExp(
              r'date',
              caseSensitive: false,
            ).hasMatch(line);
            dates.add(
              OcrDate(
                value: parsed,
                label: _labelDate(parsed),
                confidence: hasLabel ? 0.9 : 0.55,
              ),
            );
          }
        }
      }
    }
    // Deduplicate by date, keep highest confidence.
    final byDate = <DateTime, OcrDate>{};
    for (final d in dates) {
      final existing = byDate[d.value];
      if (existing == null || d.confidence > existing.confidence)
        byDate[d.value] = d;
    }
    final uniqueDates = byDate.values.toList()
      ..sort((a, b) => b.confidence.compareTo(a.confidence));

    double? total;
    for (final line in lines) {
      final m = _totalRe.firstMatch(line);
      if (m != null) {
        final value = double.tryParse(m.group(1)!.replaceAll(',', ''));
        if (value != null) {
          total = (total ?? 0) < value || total == null ? value : total;
        }
      }
    }

    String? invoice;
    for (final line in lines) {
      final m = _invoiceRe.firstMatch(line);
      if (m != null) {
        invoice = m.group(1);
        break;
      }
    }

    final serials = <String>{};
    for (final line in lines) {
      final m = _serialRe.firstMatch(line);
      if (m != null) serials.add(m.group(1)!.toUpperCase());
    }

    final hints = <OcrWarrantyHint>[];
    for (final line in lines) {
      final m = _warrantyRe.firstMatch(line);
      if (m != null) {
        final n = int.tryParse(m.group(1)!);
        if (n != null && n > 0 && n <= 120) {
          final isMonths = RegExp(
            r'mon|mo\b',
            caseSensitive: false,
          ).hasMatch(m.group(0)!);
          hints.add(
            OcrWarrantyHint(months: isMonths ? n : n * 12, sourceLine: line),
          );
        }
      }
    }

    return OcrSuggestion(
      merchant: _findMerchant(lines),
      invoiceNumber: invoice,
      purchaseDates: uniqueDates.take(4).toList(),
      totalAmount: total,
      serials: serials.take(3).toList(),
      warrantyHints: hints.take(2).toList(),
      itemLines: _findItemLines(lines),
    );
  }

  String? _findMerchant(List<String> lines) {
    for (final line in lines.take(6)) {
      final clean = line.replaceAll(RegExp(r'[*_#|]'), '').trim();
      if (clean.length < 3 || clean.length > 42) continue;
      if (_merchantNoise.hasMatch(clean)) continue;
      if (RegExp(r'^\d+$').hasMatch(clean)) continue;
      return clean;
    }
    return null;
  }

  List<String> _findItemLines(List<String> lines) => lines
      .where(
        (l) =>
            l.length > 6 &&
            RegExp(r'\d').hasMatch(l) &&
            !l.toLowerCase().contains('total') &&
            !l.toLowerCase().contains('gst') &&
            !l.toLowerCase().contains('tax'),
      )
      .take(5)
      .toList();

  DateTime? _parseWithFormat(RegExpMatch m, String format) {
    int? year, month, day;
    if (format == 'ymd') {
      year = int.tryParse(m.group(1)!);
      month = int.tryParse(m.group(2)!);
      day = int.tryParse(m.group(3)!);
    } else if (format == 'dmy') {
      day = int.tryParse(m.group(1)!);
      month = int.tryParse(m.group(2)!);
      year = int.tryParse(m.group(3)!);
      if (year != null && year < 100) year += year > 70 ? 1900 : 2000;
    } else {
      day = int.tryParse(m.group(1)!);
      final monName = m.group(2)!.toLowerCase();
      month = switch (monName) {
        'jan' => 1,
        'feb' => 2,
        'mar' => 3,
        'apr' => 4,
        'may' => 5,
        'jun' => 6,
        'jul' => 7,
        'aug' => 8,
        'sep' => 9,
        'oct' => 10,
        'nov' => 11,
        'dec' => 12,
        _ => null,
      };
      year = int.tryParse(m.group(3)!);
      if (year != null && year < 100) year += year > 70 ? 1900 : 2000;
    }
    if (year == null || month == null || day == null) return null;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    if (year < 1990 || year > DateTime.now().year + 1) return null;
    try {
      final d = DateTime(year, month, day);
      // Sanity: purchase dates in the far future are nonsense (documents
      // can legitimately be dated slightly ahead — allow +90 days).
      if (d.isAfter(DateTime.now().add(const Duration(days: 90)))) return null;
      return d;
    } catch (_) {
      return null;
    }
  }

  String _labelDate(DateTime d) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }
}
