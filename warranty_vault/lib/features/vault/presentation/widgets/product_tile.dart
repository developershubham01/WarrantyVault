import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/wv_date.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/wv_card.dart';
import '../../../../shared/models/product.dart';

/// Product tile (docs/04 signature component #3): monogram/icon, title,
/// brand/model, expiry — status always icon + label, never color alone.
class ProductTile extends StatelessWidget {
  const ProductTile({super.key, required this.product, this.compact = false});

  final Product product;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final subtitle = [
      product.brand,
      product.modelNumber,
    ].whereType<String>().where((s) => s.isNotEmpty).join(' · ');

    return WvCard(
      onTap: () => GoRouter.of(context).push('/products/${product.id}'),
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: compact ? AppSpacing.md : AppSpacing.lg,
      ),
      child: Row(
        children: [
          ProductMonogram(product: product),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: AppTypography.bodyStrong(c.textPrimary)
                      .copyWith(fontSize: 15.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTypography.caption(c.textSecondary),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 5),
                Row(
                  children: [
                    StatusPill(status: product.status, dense: true),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        _expiryLabel(),
                        style: AppTypography.numeric(
                          c.textSecondary,
                          fontSize: 12.5,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Icon(Icons.chevron_right, size: 20, color: c.textSecondary),
        ],
      ),
    );
  }

  String _expiryLabel() {
    final end = product.warrantyEndDate;
    if (end == null) return 'No expiry recorded';
    final d = WvDate.daysFromToday(end);
    if (d < 0) return 'Ended ${WvDate.display(end)}';
    return 'Until ${WvDate.display(end)}';
  }
}

/// Category icon inside a tinted squircle; falls back to a monogram of the
/// product name when no category is set.
class ProductMonogram extends StatelessWidget {
  const ProductMonogram({super.key, required this.product, this.size = 46});

  final Product product;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final category = product.categoryEnum;
    final useIcon = product.category != null;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: c.accentSoft,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      alignment: Alignment.center,
      child: useIcon
          ? Icon(category.icon, size: size * 0.46, color: c.accent)
          : Text(
              product.name.isEmpty ? '?' : product.name[0].toUpperCase(),
              style: AppTypography.numeric(
                c.accent,
                fontSize: size * 0.42,
                weight: FontWeight.w700,
              ),
            ),
    );
  }
}

/// Horizontal "recently added" card used on Home.
class RecentProductCard extends StatelessWidget {
  const RecentProductCard({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return WvCard(
      onTap: () => GoRouter.of(context).push('/products/${product.id}'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: SizedBox(
        width: 168,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProductMonogram(product: product, size: 38),
            const Spacer(),
            Text(
              product.name,
              style: AppTypography.bodyStrong(c.textPrimary)
                  .copyWith(fontSize: 14),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            StatusPill(status: product.status, dense: true),
          ],
        ),
      ),
    );
  }
}
