import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../core/widgets/wv_button.dart';
import '../../../../core/widgets/wv_card.dart';
import '../../../../core/widgets/wv_text_field.dart';

/// Notification settings (docs/02.D + docs/07 permission strategy):
/// status, quiet hours, notification time, test notification, settings path.
class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen> {
  bool? _enabled;
  int _defaultMinutes = 9 * 60;
  int _quietStart = 22 * 60;
  int _quietEnd = 7 * 60;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final enabled = await NotificationService.instance
        .areNotificationsEnabled();
    if (mounted) setState(() => _enabled = enabled);
  }

  Future<void> _request() async {
    await NotificationService.instance.requestPermission();
    await _check();
  }

  String _fmt(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(title: const Text('Notifications')),
      body: ListView(
        padding: AppSpacing.page,
        children: [
          // Permission status (docs/07: clear status + settings path).
          WvCard(
            color: _enabled == true ? c.accentSoft : c.warningSoft,
            borderColor: Colors.transparent,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      _enabled == true
                          ? Icons.check_circle_outline
                          : Icons.warning_amber_outlined,
                      size: 19,
                      color: _enabled == true ? c.accent : c.warning,
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        _enabled == true
                            ? 'Notifications are enabled on this device'
                            : 'Notifications are turned off — reminders will '
                                  'appear only in the Activity tab',
                        style: AppTypography.body(c.textPrimary)
                            .copyWith(fontSize: 14),
                      ),
                    ),
                  ],
                ),
                if (_enabled != true) ...[
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: WvButton(
                          label: 'Allow notifications',
                          onPressed: _request,
                          expand: true,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: WvButton(
                          label: 'Open settings',
                          variant: WvButtonVariant.outlined,
                          onPressed: () => openAppSettings(),
                          expand: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text(
            'Default reminder time',
            style: AppTypography.sectionTitle(c.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Used for new products. Existing reminders keep their own time.',
            style: AppTypography.caption(c.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final h in [7, 9, 12, 18, 20])
                ChoiceChip(
                  label: Text('${h.toString().padLeft(2, '0')}:00'),
                  selected: _defaultMinutes == h * 60,
                  onSelected: (_) => setState(() => _defaultMinutes = h * 60),
                  labelStyle: AppTypography.numeric(
                    _defaultMinutes == h * 60 ? c.accent : c.textPrimary,
                    fontSize: 13,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text('Quiet hours', style: AppTypography.sectionTitle(c.textPrimary)),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Reminders never fire inside this window; they move to its end.',
            style: AppTypography.caption(c.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: WvTextField(
                  controller: TextEditingController(text: _fmt(_quietStart)),
                  label: 'From',
                  onChanged: (_) {},
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: WvTextField(
                  controller: TextEditingController(text: _fmt(_quietEnd)),
                  label: 'Until',
                  onChanged: (_) {},
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          WvButton(
            label: 'Send test notification',
            icon: Icons.notifications_active_outlined,
            onPressed: () async {
              await _request();
              await NotificationService.instance.showTestNotification();
              if (context.mounted) {
                WvSnackbar.show(
                  context,
                  'If you see it, you are all set',
                  icon: Icons.alarm,
                );
              }
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          WvCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Icon(Icons.battery_saver, size: 17, color: c.textSecondary),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'Battery optimisation can delay exact alarms on some phones. '
                    'The Activity tab always shows the true reminder schedule.',
                    style: AppTypography.caption(c.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
