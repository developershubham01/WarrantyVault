import 'package:intl/intl.dart';

/// Canonical, timezone-safe date helpers.
///
/// Warranty dates are *calendar dates* (docs/06): they are stored as
/// date-only values and compared in local time, never converted across
/// timezones once parsed.
class WvDate {
  const WvDate._();

  static const String isoDatePattern = 'yyyy-MM-dd';
  static const String displayPattern = 'd MMM yyyy';
  static const String displayPatternFull = 'd MMMM yyyy';

  /// Today's date with time-of-day stripped, in local time.
  static DateTime today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// Strips time-of-day from [dateTime] (local calendar semantics).
  static DateTime dateOnly(DateTime dateTime) =>
      DateTime(dateTime.year, dateTime.month, dateTime.day);

  /// Whole days from [from] to [to] (positive when [to] is later).
  static int daysBetween(DateTime from, DateTime to) {
    final a = dateOnly(from);
    final b = dateOnly(to);
    return b.difference(a).inDays;
  }

  /// Days from today until [date] (negative when [date] is in the past).
  static int daysFromToday(DateTime date) => daysBetween(today(), date);

  /// Parses an ISO-8601 date (`yyyy-MM-dd`), tolerating full timestamps.
  static DateTime? tryParseIso(String? value) {
    if (value == null || value.isEmpty) return null;
    final d = DateTime.tryParse(value);
    if (d == null) return null;
    return dateOnly(d);
  }

  /// Formats as `yyyy-MM-dd` for storage / wire format.
  static String? toIso(DateTime? date) {
    if (date == null) return null;
    return DateFormat(isoDatePattern).format(date);
  }

  /// Formats as `d MMM yyyy` (docs/04: human-readable expiry).
  static String display(DateTime? date) {
    if (date == null) return '—';
    return DateFormat(displayPattern).format(date);
  }

  /// Formats as `d MMMM yyyy` for hero moments (expiry spotlight).
  static String displayFull(DateTime? date) {
    if (date == null) return '—';
    return DateFormat(displayPatternFull).format(date);
  }

  /// Parses common user input formats: `yyyy-MM-dd`, `dd/MM/yyyy`,
  /// `d MMM yyyy`, `d MMMM yyyy`.
  static DateTime? tryParseFlexible(String? input) {
    if (input == null || input.trim().isEmpty) return null;
    final value = input.trim();
    const formats = [
      'yyyy-MM-dd',
      'dd/MM/yyyy',
      'dd-MM-yyyy',
      'd MMM yyyy',
      'd MMMM yyyy',
      'dd MMM yyyy',
      'MM/dd/yyyy',
    ];
    for (final f in formats) {
      try {
        final parsed = DateFormat(f).parseStrict(value);
        return dateOnly(parsed);
      } on FormatException {
        continue;
      }
    }
    return null;
  }
}

/// Pure warranty-status calculation shared by UI, reminders and tests.
enum ProductStatus {
  noWarranty,
  upcoming,
  active,
  expiringSoon,
  expired,
  needsReview,
}

/// Calculates status per docs/01 §8.
///
/// Rules (in precedence order):
///  1. no start and no end  → noWarranty
///  2. contradictory dates (end before start) → needsReview
///  3. dates present but never user-confirmed → needsReview
///  4. start date in the future → upcoming
///  5. today > end → expired
///  6. active within [warningWindowDays] of end → expiringSoon
///  7. otherwise → active
ProductStatus computeStatus({
  required DateTime? todayDate,
  required DateTime? warrantyStart,
  required DateTime? warrantyEnd,
  required bool datesConfirmed,
  int warningWindowDays = 30,
}) {
  final today = todayDate ?? WvDate.today();
  if (warrantyStart == null && warrantyEnd == null) {
    return ProductStatus.noWarranty;
  }
  if (warrantyStart != null &&
      warrantyEnd != null &&
      warrantyEnd.isBefore(warrantyStart)) {
    return ProductStatus.needsReview;
  }
  if (!datesConfirmed && (warrantyStart != null || warrantyEnd != null)) {
    return ProductStatus.needsReview;
  }
  if (warrantyStart != null && today.isBefore(WvDate.dateOnly(warrantyStart))) {
    return ProductStatus.upcoming;
  }
  if (warrantyEnd != null && today.isAfter(WvDate.dateOnly(warrantyEnd))) {
    return ProductStatus.expired;
  }
  if (warrantyEnd != null) {
    final daysLeft = WvDate.daysBetween(today, warrantyEnd);
    if (daysLeft <= warningWindowDays) {
      return ProductStatus.expiringSoon;
    }
  }
  return ProductStatus.active;
}
