import 'package:flutter_test/flutter_test.dart';
import 'package:warranty_vault/features/reminders/logic/reminder_planner.dart';
import 'package:warranty_vault/shared/models/reminder.dart';

ReminderRule rule(int days, {bool enabled = true, int minutes = 540}) =>
    ReminderRule(
      id: 'rule-$days',
      userId: 'u1',
      productId: 'p1',
      daysBefore: days,
      localTimeMinutes: minutes,
      enabled: enabled,
      createdAt: DateTime(2026, 1, 1),
    );

void main() {
  final now = DateTime(2026, 6, 1, 12, 0);
  final expiry = DateTime(2026, 6, 21); // 20 days out

  group('ReminderPlanner', () {
    test('generates 30/7/1 defaults when no rules exist', () {
      final planned = ReminderPlanner(now: now).plan(
        productId: 'p1',
        productName: 'Fridge',
        warrantyEndDate: DateTime(2026, 12, 31),
        datesConfirmed: true,
        rules: const [],
      );
      expect(planned.map((p) => p.daysBefore), containsAll([30, 7, 1]));
    });

    test('uses user rules when present', () {
      final planned = ReminderPlanner(now: now).plan(
        productId: 'p1',
        productName: 'Fridge',
        warrantyEndDate: expiry,
        datesConfirmed: true,
        rules: [rule(14)],
      );
      expect(planned, hasLength(1));
      expect(planned.first.daysBefore, 14);
    });

    test('fires at the configured local time', () {
      final planned = ReminderPlanner(now: now).plan(
        productId: 'p1',
        productName: 'Fridge',
        warrantyEndDate: expiry,
        datesConfirmed: true,
        rules: [rule(14, minutes: 18 * 60)],
      );
      expect(planned.first.fireAt.hour, 18);
      expect(planned.first.fireAt.minute, 0);
    });

    test('never schedules in the past (docs/07)', () {
      final planned = ReminderPlanner(now: now).plan(
        productId: 'p1',
        productName: 'Fridge',
        warrantyEndDate: expiry,
        datesConfirmed: true,
        rules: [rule(30), rule(25)],
      );
      expect(planned, isEmpty);
    });

    test('unconfirmed dates produce nothing', () {
      final planned = ReminderPlanner(now: now).plan(
        productId: 'p1',
        productName: 'Fridge',
        warrantyEndDate: expiry,
        datesConfirmed: false,
        rules: [rule(7)],
      );
      expect(planned, isEmpty);
    });

    test('disabled rules skipped', () {
      final planned = ReminderPlanner(now: now).plan(
        productId: 'p1',
        productName: 'Fridge',
        warrantyEndDate: expiry,
        datesConfirmed: true,
        rules: [rule(14, enabled: false), rule(3)],
      );
      expect(planned, hasLength(1));
      expect(planned.first.daysBefore, 3);
    });

    test('negative lead times are rejected', () {
      final planned = ReminderPlanner(now: now).plan(
        productId: 'p1',
        productName: 'Fridge',
        warrantyEndDate: expiry,
        datesConfirmed: true,
        rules: [rule(-5)],
      );
      expect(planned, isEmpty);
    });

    test('dedupe key changes when expiry changes (schedule version)', () {
      final a = ReminderPlanner(now: now).plan(
        productId: 'p1',
        productName: 'Fridge',
        warrantyEndDate: expiry,
        datesConfirmed: true,
        rules: [rule(7)],
      );
      final b = ReminderPlanner(now: now).plan(
        productId: 'p1',
        productName: 'Fridge',
        warrantyEndDate: expiry.add(const Duration(days: 10)),
        datesConfirmed: true,
        rules: [rule(7)],
      );
      expect(a.first.dedupeKey, isNot(b.first.dedupeKey));
    });

    test('dedupe key stable across runs (duplicate prevention)', () {
      final a = ReminderPlanner(now: now).plan(
        productId: 'p1',
        productName: 'Fridge',
        warrantyEndDate: expiry,
        datesConfirmed: true,
        rules: [rule(7)],
      );
      final b = ReminderPlanner(now: now).plan(
        productId: 'p1',
        productName: 'Fridge',
        warrantyEndDate: expiry,
        datesConfirmed: true,
        rules: [rule(7)],
      );
      expect(a.first.dedupeKey, b.first.dedupeKey);
      expect(a.first.notificationId, b.first.notificationId);
    });

    test('notification ids are non-negative 32-bit ints', () {
      final planned = ReminderPlanner(now: now).plan(
        productId: 'p1',
        productName: 'Fridge',
        warrantyEndDate: DateTime(2027, 3, 3),
        datesConfirmed: true,
        rules: [rule(1), rule(2), rule(3)],
      );
      for (final p in planned) {
        expect(p.notificationId, greaterThanOrEqualTo(0));
        expect(p.notificationId, lessThanOrEqualTo(0x7fffffff));
      }
    });

    test('sorted chronologically', () {
      final planned = ReminderPlanner(now: now).plan(
        productId: 'p1',
        productName: 'Fridge',
        warrantyEndDate: expiry,
        datesConfirmed: true,
        rules: [rule(3), rule(14), rule(7)],
      );
      final times = planned.map((p) => p.fireAt).toList();
      final sorted = [...times]..sort();
      expect(times, sorted);
    });

    test('expiry-day reminder (0 days) fires on the day itself', () {
      final planned = ReminderPlanner(now: now).plan(
        productId: 'p1',
        productName: 'Fridge',
        warrantyEndDate: expiry,
        datesConfirmed: true,
        rules: [rule(0)],
      );
      expect(planned, hasLength(1));
      expect(planned.first.fireAt.day, 21);
    });
  });
}
