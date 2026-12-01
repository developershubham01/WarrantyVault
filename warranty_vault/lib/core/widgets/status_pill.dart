import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_typography.dart';
import '../utils/wv_date.dart';

/// Warranty status pill (docs/04 signature component #2).
///
/// Never relies on color alone: every state pairs a distinct icon + label.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.status, this.dense = false});

  final ProductStatus status;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final sc = context.statusColors;
    final (Color fg, Color bg, IconData icon, String label) = switch (status) {
      ProductStatus.active => (
        sc.active,
        sc.activeSoft,
        Icons.verified_outlined,
        'Active',
      ),
      ProductStatus.expiringSoon => (
        sc.expiring,
        sc.expiringSoft,
        Icons.schedule_outlined,
        'Expiring soon',
      ),
      ProductStatus.expired => (
        sc.expired,
        sc.expiredSoft,
        Icons.timer_off_outlined,
        'Expired',
      ),
      ProductStatus.noWarranty => (
        sc.none,
        sc.noneSoft,
        Icons.help_outline,
        'No warranty',
      ),
      ProductStatus.needsReview => (
        sc.review,
        sc.reviewSoft,
        Icons.error_outline,
        'Needs review',
      ),
      ProductStatus.upcoming => (
        sc.active,
        sc.activeSoft,
        Icons.upcoming_outlined,
        'Upcoming',
      ),
    };

    return Semantics(
      label: 'Status: $label',
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: dense ? 8 : 10,
          vertical: dense ? 3 : 5,
        ),
        decoration: ShapeDecoration(color: bg, shape: const StadiumBorder()),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: dense ? 12 : 14, color: fg),
            const SizedBox(width: 5),
            Text(
              label,
              style: AppTypography.label(fg).copyWith(
                fontSize: dense ? 11.5 : 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small "in X days" badge with tabular figures, used on cards and spotlight.
class DaysLeftBadge extends StatelessWidget {
  const DaysLeftBadge({super.key, required this.expiryDate});

  final DateTime? expiryDate;

  @override
  Widget build(BuildContext context) {
    if (expiryDate == null) {
      return Text(
        'No expiry set',
        style: AppTypography.caption(context.colors.textSecondary),
      );
    }
    final days = WvDate.daysFromToday(expiryDate!);
    final c = context.colors;
    final sc = context.statusColors;
    final String text;
    final Color color;
    if (days < 0) {
      text = 'Expired ${-days}d ago';
      color = sc.expired;
    } else if (days == 0) {
      text = 'Expires today';
      color = sc.expiring;
    } else if (days == 1) {
      text = 'Expires tomorrow';
      color = sc.expiring;
    } else {
      text = '$days days left';
      color = days <= 30 ? sc.expiring : sc.active;
    }
    return Text(
      text,
      style: AppTypography.numeric(
        color,
        fontSize: 13,
        weight: FontWeight.w600,
      ),
    );
  }
}
