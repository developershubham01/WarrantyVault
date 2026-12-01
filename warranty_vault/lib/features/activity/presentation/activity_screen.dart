import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/widgets/states.dart' as es;
import '../../../core/widgets/wv_card.dart';
import '../../../shared/models/product_document.dart';
import '../presentation/activity_controller.dart';
import '../../service_history/presentation/timeline.dart';

/// Activity / reminder center (docs/03 + docs/07 in-app fallback).
class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  ActivityType? _filter;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final events = ref.watch(activityControllerProvider);
    final visible = _filter == null
        ? events
        : events.where((e) => e.type == _filter).toList();

    final upcoming = events.where((e) => e.upcoming).length;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text(
          'Activity',
          style: AppTypography.screenTitle(c.textPrimary),
        ),
      ),
      body: visible.isEmpty && _filter == null
          ? es.EmptyState(
              icon: Icons.notifications_none,
              title: 'All quiet',
              message:
                  'Upcoming reminders and recent changes will appear here. '
                  'This list works even when notifications are off.',
            )
          : Column(
              children: [
                if (upcoming > 0 && _filter == null) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      AppSpacing.xs,
                      AppSpacing.xl,
                      0,
                    ),
                    child: WvCard(
                      color: c.accentSoft,
                      borderColor: Colors.transparent,
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Row(
                        children: [
                          Icon(
                            Icons.alarm_on_outlined,
                            color: c.accent,
                            size: 20,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              '$upcoming reminder${upcoming == 1 ? '' : 's'} scheduled. '
                              'System notifications can be delayed — this list is '
                              'always current.',
                              style: AppTypography.caption(c.textPrimary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                SizedBox(
                  height: 52,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xl,
                      vertical: AppSpacing.sm,
                    ),
                    children: [
                      _chip(context, null, 'All'),
                      _chip(context, ActivityType.reminder, 'Reminders'),
                      _chip(context, ActivityType.added, 'Added'),
                      _chip(context, ActivityType.document, 'Documents'),
                      _chip(context, ActivityType.service, 'Service'),
                    ],
                  ),
                ),
                Expanded(
                  child: visible.isEmpty
                      ? es.EmptyState(
                          icon: Icons.filter_alt_off_outlined,
                          title: 'Nothing here',
                          message: 'No activity of this type yet.',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.xl,
                            AppSpacing.sm,
                            AppSpacing.xl,
                            110,
                          ),
                          itemCount: visible.length,
                          separatorBuilder: (_, _2) =>
                              const SizedBox(height: AppSpacing.md),
                          itemBuilder: (context, i) {
                            final e = visible[i];
                            return _ActivityTile(event: e);
                          },
                        ),
                ),
              ],
            ),
    );
  }

  Widget _chip(BuildContext context, ActivityType? type, String label) {
    final c = context.colors;
    final selected = _filter == type;
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.sm),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _filter = type),
        labelStyle: AppTypography.label(selected ? c.accent : c.textSecondary)
            .copyWith(fontSize: 12.5, fontWeight: FontWeight.w600),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.event});

  final ActivityEvent event;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (IconData icon, Color color, Color bg) = switch (event.type) {
      ActivityType.reminder when event.upcoming => (
        Icons.alarm,
        c.accent,
        c.accentSoft,
      ),
      ActivityType.reminder => (Icons.alarm, c.warning, c.warningSoft),
      ActivityType.added => (Icons.add_circle_outline, c.accent, c.accentSoft),
      ActivityType.document => (
        Icons.description_outlined,
        c.textSecondary,
        c.surfaceMuted,
      ),
      ActivityType.service => (
        Icons.build_outlined,
        c.textSecondary,
        c.surfaceMuted,
      ),
    };

    final timeLabel = event.upcoming
        ? _futureLabel(event.occurredAt)
        : _pastLabel(event.occurredAt);

    return WvCard(
      onTap: event.productId.isEmpty
          ? null
          : () => context.push('/products/${event.productId}'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.productName ?? 'Unlinked item',
                  style: AppTypography.bodyStrong(c.textPrimary)
                      .copyWith(fontSize: 14.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  event.detail ?? '',
                  style: AppTypography.caption(c.textSecondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Text(
            timeLabel,
            style: AppTypography.numeric(c.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }

  String _futureLabel(DateTime at) {
    final days = at.difference(DateTime.now()).inDays;
    if (days <= 0) return 'Today';
    if (days == 1) return 'Tomorrow';
    return 'In ${days}d';
  }

  String _pastLabel(DateTime at) {
    final diff = DateTime.now().difference(at);
    if (diff.inMinutes < 1) return 'Now';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${at.day}/${at.month}';
  }
}
