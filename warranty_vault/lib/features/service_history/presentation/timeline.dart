import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/wv_date.dart';
import '../../../../core/widgets/wv_card.dart';
import '../../../../shared/models/product_document.dart';

/// Vertical timeline of service/repair/claim events (docs/04 #5).
class ServiceTimeline extends StatelessWidget {
  const ServiceTimeline({
    super.key,
    required this.events,
    required this.productId,
  });

  final List<ServiceEvent> events;
  final String productId;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      children: [
        for (final (i, event) in events.indexed)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Column(
                  children: [
                    if (i > 0)
                      Container(width: 1.5, color: c.border, height: 8)
                    else
                      const SizedBox(height: 8),
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: c.accentSoft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        event.statusEnum.icon,
                        size: 15,
                        color: c.accent,
                      ),
                    ),
                    if (i < events.length - 1)
                      Expanded(child: Container(width: 1.5, color: c.border))
                    else
                      const SizedBox(height: 8),
                  ],
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.md),
                    child: ServiceEventCard(
                      event: event,
                      productId: productId,
                      showActions: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// One service event card, also used standalone in the Activity feed.
class ServiceEventCard extends StatelessWidget {
  const ServiceEventCard({
    super.key,
    required this.event,
    required this.productId,
    this.showActions = false,
    this.productName,
  });

  final ServiceEvent event;
  final String productId;
  final bool showActions;
  final String? productName;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return WvCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  event.issueDescription?.isNotEmpty == true
                      ? event.issueDescription!
                      : 'Service visit',
                  style: AppTypography.bodyStrong(c.textPrimary)
                      .copyWith(fontSize: 14.5),
                ),
              ),
              Text(
                WvDate.display(event.serviceDate),
                style: AppTypography.numeric(c.textSecondary, fontSize: 12.5),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                event.statusEnum.label,
                style: AppTypography.label(c.accent).copyWith(fontSize: 12.5),
              ),
              if (event.serviceCenter?.isNotEmpty == true) ...[
                Text('·', style: AppTypography.caption(c.textSecondary)),
                Text(
                  event.serviceCenter!,
                  style: AppTypography.caption(c.textSecondary),
                ),
              ],
              if (event.cost != null && event.cost! > 0) ...[
                Text('·', style: AppTypography.caption(c.textSecondary)),
                Text(
                  '${event.currency ?? ''} ${event.cost!.toStringAsFixed(0)}',
                  style: AppTypography.numeric(c.textSecondary, fontSize: 12.5),
                ),
              ],
              if (productName != null) ...[
                Text('·', style: AppTypography.caption(c.textSecondary)),
                Text(
                  productName!,
                  style: AppTypography.caption(c.textSecondary),
                ),
              ],
            ],
          ),
          if (event.referenceNumber?.isNotEmpty == true) ...[
            const SizedBox(height: 6),
            Text(
              'Ref: ${event.referenceNumber}',
              style: AppTypography.numeric(c.textSecondary, fontSize: 12.5),
            ),
          ],
          if (event.notes?.isNotEmpty == true) ...[
            const SizedBox(height: 8),
            Text(
              event.notes!,
              style: AppTypography.body(c.textSecondary)
                  .copyWith(fontSize: 13.5),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}
