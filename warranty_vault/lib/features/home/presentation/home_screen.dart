import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/utils/wv_date.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../core/widgets/states.dart';
import '../../../core/widgets/wv_button.dart';
import '../../../core/widgets/wv_card.dart';
import '../../../shared/models/product.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../vault/presentation/widgets/product_tile.dart';
import 'home_controller.dart';

/// Home (docs/03): greeting, next-expiry spotlight, compact metrics,
/// upcoming list, recently added, quick actions. Real data only — the empty
/// state IS the onboarding for this screen.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final auth = ref.watch(authControllerProvider);
    final summary = ref.watch(homeSummaryProvider);

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        bottom: false,
        child: summary.when(
          loading: () => const _HomeSkeleton(),
          error: (e, _) => ErrorState(
            message: 'Could not load your dashboard. Pull to retry.',
            onRetry: () => ref.invalidate(homeSummaryProvider),
          ),
          data: (s) => RefreshIndicator(
            color: c.accent,
            onRefresh: () async => ref.invalidate(homeSummaryProvider),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                AppSpacing.md,
                AppSpacing.xl,
                96,
              ),
              children: [
                _Header(name: auth.isGuest ? 'there' : _firstName(s, auth)),
                const SizedBox(height: AppSpacing.xxl),
                if (s.total == 0) ...[
                  _FirstProductCta(onAdd: () => context.push('/products/new')),
                ] else ...[
                  ExpirySpotlight(product: s.nextExpiry),
                  const SizedBox(height: AppSpacing.lg),
                  _MetricRow(
                    total: s.total,
                    active: s.active,
                    expiringSoon: s.expiringSoon,
                    needsReview: s.needsReview,
                  ),
                  if (s.upcoming.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xxl),
                    SectionHeader(
                      title: 'Upcoming expiries',
                      actionLabel: 'See vault',
                      onAction: () => context.go('/vault'),
                    ),
                    ...s.upcoming.map(
                      (p) => Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: ProductTile(product: p, compact: true),
                      ),
                    ),
                  ],
                  if (s.recentlyAdded.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    SectionHeader(title: 'Recently added'),
                    SizedBox(
                      height: 148,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: s.recentlyAdded.length,
                        separatorBuilder: (_, _2) =>
                            const SizedBox(width: AppSpacing.md),
                        itemBuilder: (context, i) =>
                            RecentProductCard(product: s.recentlyAdded[i]),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xxl),
                  _QuickActions(onScan: () => context.push('/scan')),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _firstName(HomeSummary s, AuthState auth) {
    final email = auth.email;
    if (email != null && email.contains('@')) {
      return email.split('@').first;
    }
    return 'there';
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _greeting(),
                style: AppTypography.caption(c.textSecondary)
                    .copyWith(fontSize: 13),
              ),
              const SizedBox(height: 2),
              Text(
                'Hello, $name',
                style: AppTypography.display(c.textPrimary)
                    .copyWith(fontSize: 26),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => DefaultTabController.maybeOf(context) == null
              ? GoRouter.of(context).go('/profile')
              : null,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: c.accentSoft,
              shape: BoxShape.circle,
              border: Border.all(color: c.border),
            ),
            child: Icon(Icons.person_outline, color: c.accent, size: 22),
          ),
        ),
      ],
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'GOOD MORNING';
    if (hour < 17) return 'GOOD AFTERNOON';
    return 'GOOD EVENING';
  }
}

/// The signature hero card (docs/04 #1): next expiry, days remaining.
class ExpirySpotlight extends StatelessWidget {
  const ExpirySpotlight({super.key, required this.product});

  final Product? product;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final sc = context.statusColors;

    if (product == null) {
      return WvCard(
        color: c.accentSoft,
        borderColor: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Your next warranty expiry',
              style: AppTypography.label(c.accent),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Nothing expiring yet',
              style: AppTypography.screenTitle(c.textPrimary)
                  .copyWith(fontSize: 22),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Add a product with its warranty dates to start tracking.',
              style: AppTypography.body(c.textSecondary).copyWith(fontSize: 14),
            ),
          ],
        ),
      );
    }

    final p = product!;
    final days = WvDate.daysFromToday(p.warrantyEndDate!);
    final expired = days < 0;
    final color = expired
        ? sc.expired
        : days <= 30
        ? sc.expiring
        : sc.active;

    return WvCard(
      onTap: () => GoRouter.of(context).push('/products/${p.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'YOUR NEXT WARRANTY EXPIRY',
                style: AppTypography.caption(c.textSecondary)
                    .copyWith(letterSpacing: 1.1, fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: ShapeDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  expired
                      ? 'EXPIRED'
                      : days == 0
                      ? 'TODAY'
                      : 'IN $days DAYS',
                  style: AppTypography.numeric(
                    color,
                    fontSize: 11.5,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            p.name,
            style: AppTypography.screenTitle(c.textPrimary)
                .copyWith(fontSize: 21),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            [
              p.brand,
              p.modelNumber,
            ].whereType<String>().where((s) => s.isNotEmpty).join(' · '),
            style: AppTypography.body(c.textSecondary).copyWith(fontSize: 13.5),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Icon(
                Icons.event_available_outlined,
                size: 17,
                color: c.textSecondary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                WvDate.displayFull(p.warrantyEndDate),
                style: AppTypography.numeric(
                  c.textPrimary,
                  fontSize: 15,
                  weight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              Text(
                'View record',
                style: AppTypography.label(c.accent).copyWith(fontSize: 13.5),
              ),
              const SizedBox(width: 2),
              Icon(Icons.chevron_right, size: 18, color: c.accent),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({
    required this.total,
    required this.active,
    required this.expiringSoon,
    required this.needsReview,
  });

  final int total;
  final int active;
  final int expiringSoon;
  final int needsReview;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _Metric(value: total, label: 'Products', emphasize: true),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _Metric(value: active, label: 'Covered'),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: _Metric(
            value: expiringSoon,
            label: 'Expiring',
            warn: expiringSoon > 0,
          ),
        ),
        if (needsReview > 0) ...[
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: _Metric(value: needsReview, label: 'Review', warn: true),
          ),
        ],
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.value,
    required this.label,
    this.warn = false,
    this.emphasize = false,
  });

  final int value;
  final String label;
  final bool warn;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return WvCard(
      padding: const EdgeInsets.symmetric(
        vertical: AppSpacing.lg,
        horizontal: AppSpacing.md,
      ),
      color: c.surface,
      child: Column(
        children: [
          Text(
            '$value',
            style: AppTypography.numeric(
              warn ? c.warning : c.textPrimary,
              fontSize: 24,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: AppTypography.caption(c.textSecondary)),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onScan});

  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: 'Quick actions'),
        Row(
          children: [
            Expanded(
              child: _QuickAction(
                icon: Icons.document_scanner_outlined,
                label: 'Scan receipt',
                onTap: onScan,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _QuickAction(
                icon: Icons.add_shopping_cart_outlined,
                label: 'Add product',
                onTap: () => GoRouter.of(context).push('/products/new'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return WvCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: c.accentSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: c.accent),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              label,
              style: AppTypography.bodyStrong(c.textPrimary)
                  .copyWith(fontSize: 14.5),
              maxLines: 2,
            ),
          ),
        ],
      ),
    );
  }
}

class _FirstProductCta extends StatelessWidget {
  const _FirstProductCta({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return WvCard(
      color: c.accentSoft,
      borderColor: Colors.transparent,
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Column(
        children: [
          const BrandMark(size: 56),
          const SizedBox(height: AppSpacing.xl),
          Text(
            'Add your first product',
            style: AppTypography.screenTitle(c.textPrimary)
                .copyWith(fontSize: 21),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Keep the invoice and warranty details of anything you buy — '
            'ready the day something stops working.',
            textAlign: TextAlign.center,
            style: AppTypography.body(c.textSecondary).copyWith(fontSize: 14),
          ),
          const SizedBox(height: AppSpacing.xl),
          WvButton(
            label: 'Add a product',
            icon: Icons.add_rounded,
            onPressed: onAdd,
          ),
          const SizedBox(height: AppSpacing.sm),
          WvButton(
            label: 'Scan a receipt instead',
            variant: WvButtonVariant.subtle,
            icon: Icons.document_scanner_outlined,
            onPressed: () => GoRouter.of(context).push('/scan'),
          ),
        ],
      ),
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: AppSpacing.page,
      children: const [
        Skeleton(height: 30, width: 180),
        SizedBox(height: 24),
        Skeleton(height: 140, radius: 20),
        SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: Skeleton(height: 76, radius: 20)),
            SizedBox(width: 12),
            Expanded(child: Skeleton(height: 76, radius: 20)),
            SizedBox(width: 12),
            Expanded(child: Skeleton(height: 76, radius: 20)),
          ],
        ),
        SizedBox(height: 24),
        Skeleton(height: 76, radius: 20),
        SizedBox(height: 12),
        Skeleton(height: 76, radius: 20),
      ],
    );
  }
}
