import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../core/widgets/wv_button.dart';
import '../../../../core/widgets/wv_card.dart';
import '../../../../shared/models/reminder.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/reminder_repository.dart'
    show reminderRepositoryProvider, productRulesStreamProvider;

/// Per-product reminder preferences (docs/02.D): enable/disable individual
/// lead times, custom lead days, preferred time, test notification.
Future<void> showReminderPrefsSheet(
  BuildContext context, {
  required String productId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _ReminderPrefsSheet(productId: productId),
  );
}

class _ReminderPrefsSheet extends ConsumerStatefulWidget {
  const _ReminderPrefsSheet({required this.productId});

  final String productId;

  @override
  ConsumerState<_ReminderPrefsSheet> createState() =>
      _ReminderPrefsSheetState();
}

class _ReminderPrefsSheetState extends ConsumerState<_ReminderPrefsSheet> {
  int _customDays = 14;
  bool _busy = false;

  static const _suggested = [30, 7, 1];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rulesAsync = ref.watch(productRulesStreamProvider(widget.productId));
    final userId = ref.watch(currentUserIdProvider);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.xl,
          right: AppSpacing.xl,
          bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.xl,
          top: 0,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Reminders for this product',
              style: AppTypography.screenTitle(c.textPrimary)
                  .copyWith(fontSize: 20),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Each reminder repeats on its own schedule. Times below are local to this device.',
              style: AppTypography.body(c.textSecondary)
                  .copyWith(fontSize: 13.5),
            ),
            const SizedBox(height: AppSpacing.lg),
            rulesAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text(
                'Could not load reminder preferences.',
                style: AppTypography.body(c.danger),
              ),
              data: (rules) => Column(
                children: [
                  for (final rule in rules)
                    _RuleTile(
                      rule: rule,
                      onToggle: (on) => _toggle(rule, on),
                      onTimeChanged: (minutes) => _updateTime(rule, minutes),
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Add a reminder', style: AppTypography.label(c.textSecondary)),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final d in _suggested)
                  ActionChip(
                    label: Text(
                      d == 0 ? 'On expiry day' : '$d days before',
                      style: AppTypography.label(c.textPrimary)
                          .copyWith(fontSize: 13),
                    ),
                    onPressed: _busy ? null : () => _addDays(d),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                SizedBox(
                  width: 110,
                  child: TextField(
                    keyboardType: TextInputType.number,
                    style: AppTypography.numeric(c.textPrimary),
                    decoration: const InputDecoration(
                      hintText: 'Custom',
                      isDense: true,
                    ),
                    onChanged: (v) => _customDays = int.tryParse(v) ?? 14,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: WvButton(
                    label: 'Add custom reminder',
                    variant: WvButtonVariant.outlined,
                    isLoading: _busy,
                    onPressed: () => _addDays(_customDays.clamp(0, 365)),
                    expand: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            WvCard(
              color: c.surfaceMuted,
              borderColor: Colors.transparent,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 17, color: c.textSecondary),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      'Reminders are scheduled on this device and mirrored to the '
                      'server. Battery savers can delay them — the in-app Activity '
                      'tab is always accurate.',
                      style: AppTypography.caption(c.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            WvButton(
              label: 'Send test notification',
              variant: WvButtonVariant.subtle,
              icon: Icons.notifications_active_outlined,
              onPressed: () async {
                await NotificationService.instance.requestPermission();
                await NotificationService.instance.showTestNotification();
                if (context.mounted) {
                  WvSnackbar.show(
                    context,
                    'Test notification sent',
                    icon: Icons.alarm,
                  );
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addDays(int days) async {
    if (days < 0) return;
    setState(() => _busy = true);
    final userId = ref.read(currentUserIdProvider) ?? 'local-guest';
    final existing = await ref
        .read(reminderRepositoryProvider)
        .rulesForProduct(widget.productId);
    if (existing.any((r) => r.daysBefore == days)) {
      setState(() => _busy = false);
      if (mounted) WvSnackbar.show(context, 'That reminder already exists');
      return;
    }
    final rule = ReminderRule(
      id: const Uuid().v4(),
      userId: userId,
      productId: widget.productId,
      daysBefore: days,
      localTimeMinutes: ReminderRule.defaultMinutes,
      enabled: true,
      createdAt: DateTime.now().toUtc(),
    );
    await ref.read(reminderRepositoryProvider).upsertRule(rule, userId: userId);
    setState(() => _busy = false);
    if (mounted) {
      WvSnackbar.show(
        context,
        'Reminder added',
        icon: Icons.alarm_add_outlined,
      );
    }
  }

  Future<void> _toggle(ReminderRule rule, bool enabled) async {
    final userId = ref.read(currentUserIdProvider) ?? 'local-guest';
    await ref
        .read(reminderRepositoryProvider)
        .upsertRule(rule.copyWith(enabled: enabled), userId: userId);
  }

  Future<void> _updateTime(ReminderRule rule, int minutes) async {
    final userId = ref.read(currentUserIdProvider) ?? 'local-guest';
    await ref
        .read(reminderRepositoryProvider)
        .upsertRule(rule.copyWith(localTimeMinutes: minutes), userId: userId);
  }
}

class _RuleTile extends StatelessWidget {
  const _RuleTile({
    required this.rule,
    required this.onToggle,
    required this.onTimeChanged,
  });

  final ReminderRule rule;
  final ValueChanged<bool> onToggle;
  final ValueChanged<int> onTimeChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  rule.daysBefore == 0
                      ? 'On expiry day'
                      : '${rule.daysBefore} day${rule.daysBefore == 1 ? '' : 's'} before expiry',
                  style: AppTypography.bodyStrong(c.textPrimary)
                      .copyWith(fontSize: 14.5),
                ),
                Text(
                  'Fires at ${rule.localTimeLabel}',
                  style: AppTypography.caption(c.textSecondary),
                ),
              ],
            ),
          ),
          PopupMenuButton<int>(
            icon: Icon(Icons.schedule, size: 20, color: c.textSecondary),
            tooltip: 'Change time',
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            onSelected: (h) => onTimeChanged(h * 60),
            itemBuilder: (context) => [
              for (final h in [7, 9, 12, 18, 20])
                PopupMenuItem(
                  value: h,
                  child: Text(
                    '${h.toString().padLeft(2, '0')}:00',
                    style: AppTypography.numeric(c.textPrimary),
                  ),
                ),
            ],
          ),
          Switch(value: rule.enabled, onChanged: onToggle),
        ],
      ),
    );
  }
}
