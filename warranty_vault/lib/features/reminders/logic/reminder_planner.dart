import '../../../core/utils/wv_date.dart';
import '../../../shared/models/reminder.dart';

/// One planned notification occurrence.
class PlannedReminder {
  const PlannedReminder({
    required this.ruleId,
    required this.productId,
    required this.daysBefore,
    required this.dedupeKey,
    required this.notificationId,
    required this.fireAt,
  });

  final String ruleId;
  final String productId;
  final int daysBefore;
  final String dedupeKey;
  final int notificationId;
  final DateTime fireAt;
}

/// Pure reminder-schedule computation (docs/07 "Scheduling rules").
///
/// This is the single source of truth for which local notifications exist;
/// the server mirror (notification_jobs) uses the same dedupe keys.
class ReminderPlanner {
  const ReminderPlanner({this.now});

  /// Injectable clock for tests.
  final DateTime? now;

  List<PlannedReminder> plan({
    required String productId,
    required String productName,
    required DateTime? warrantyEndDate,
    required bool datesConfirmed,
    required List<ReminderRule> rules,
    List<int> defaultLeadDays = const [30, 7, 1],
  }) {
    final atNow = now ?? DateTime.now();
    if (warrantyEndDate == null || !datesConfirmed) return const [];

    final effectiveRules = rules.isEmpty
        ? defaultLeadDays
              .map(
                (d) => ReminderRule(
                  id: 'default-$d',
                  userId: '',
                  productId: productId,
                  daysBefore: d,
                  localTimeMinutes: ReminderRule.defaultMinutes,
                  createdAt: atNow,
                ),
              )
              .toList()
        : rules;

    final out = <PlannedReminder>[];
    final seenKeys = <String>{};

    for (final rule in effectiveRules) {
      if (!rule.enabled) continue;
      if (rule.daysBefore < 0) continue;

      final reminderDate = WvDate.dateOnly(warrantyEndDate)
          .subtract(Duration(days: rule.daysBefore));
      final fireAt = DateTime(
        reminderDate.year,
        reminderDate.month,
        reminderDate.day,
        rule.localTimeMinutes ~/ 60,
        rule.localTimeMinutes % 60,
      );

      // Past reminder dates are never scheduled (docs/07).
      if (!fireAt.isAfter(atNow)) continue;

      final item = ReminderItem(
        productId: productId,
        productName: productName,
        ruleId: rule.id,
        daysBefore: rule.daysBefore,
        fireAt: fireAt,
        expiryDate: warrantyEndDate,
      );

      // One reminder per product + lead time + schedule version (docs/07).
      if (!seenKeys.add(item.dedupeKey)) continue;

      out.add(
        PlannedReminder(
          ruleId: rule.id,
          productId: productId,
          daysBefore: rule.daysBefore,
          dedupeKey: item.dedupeKey,
          notificationId: item.notificationId,
          fireAt: fireAt,
        ),
      );
    }

    out.sort((a, b) => a.fireAt.compareTo(b.fireAt));
    return out;
  }
}
