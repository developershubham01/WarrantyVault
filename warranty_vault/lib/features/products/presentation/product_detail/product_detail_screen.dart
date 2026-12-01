import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../../app/theme/app_spacing.dart';
import '../../../../app/theme/app_typography.dart';
import '../../../../core/utils/wv_date.dart';
import '../../../../core/widgets/feedback.dart';
import '../../../../core/widgets/states.dart';
import '../../../../core/widgets/status_pill.dart';
import '../../../../core/widgets/wv_button.dart';
import '../../../../core/widgets/wv_card.dart';
import '../../../../shared/models/reminder.dart';
import '../../../../shared/models/product.dart';
import '../../../documents/presentation/widgets/document_strip.dart';
import '../../../reminders/presentation/reminder_prefs_sheet.dart';
import '../../../service_history/presentation/service_event_sheet.dart';
import '../../../service_history/presentation/timeline.dart';
import '../../../vault/presentation/widgets/product_tile.dart';
import 'product_detail_controller.dart';

/// Product record (docs/03): hero, status, invoice action, details,
/// documents, reminders, service timeline, edit/archive/delete.
class ProductDetailScreen extends ConsumerWidget {
  const ProductDetailScreen({super.key, required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final state = ref.watch(productDetailControllerProvider(productId));

    if (state.loading) {
      return Scaffold(
        backgroundColor: c.background,
        appBar: AppBar(),
        body: ListView(
          padding: AppSpacing.page,
          children: const [
            Skeleton(height: 120, radius: 20),
            SizedBox(height: 16),
            Skeleton(height: 90, radius: 20),
            SizedBox(height: 16),
            Skeleton(height: 160, radius: 20),
          ],
        ),
      );
    }

    if (state.notFound || state.product == null) {
      return Scaffold(
        backgroundColor: c.background,
        appBar: AppBar(),
        body: EmptyState(
          icon: Icons.inventory_2_outlined,
          title: 'Product not found',
          message: 'This record may have been deleted on another device.',
          actionLabel: 'Back to vault',
          onAction: () => context.go('/vault'),
        ),
      );
    }

    final product = state.product!;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        actions: [
          WvIconButton(
            icon: Icons.edit_outlined,
            tooltip: 'Edit product',
            onPressed: () => context.push('/products/${product.id}/edit'),
          ),
          PopupMenuButton<String>(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            onSelected: (action) async {
              if (action == 'archive') {
                await ref
                    .read(productDetailControllerProvider(productId).notifier)
                    .archive(!product.isArchived);
                if (context.mounted) {
                  WvSnackbar.show(
                    context,
                    product.isArchived
                        ? 'Restored to vault'
                        : 'Product archived',
                  );
                }
              } else if (action == 'delete') {
                await _confirmDelete(context, ref, product);
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'archive',
                child: Row(
                  children: [
                    Icon(
                      product.isArchived
                          ? Icons.unarchive_outlined
                          : Icons.archive_outlined,
                      size: 19,
                    ),
                    const SizedBox(width: 10),
                    Text(product.isArchived ? 'Restore' : 'Archive'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, size: 19, color: c.danger),
                    const SizedBox(width: 10),
                    Text('Delete', style: TextStyle(color: c.danger)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.xl, 0, AppSpacing.xl, 40),
        children: [
          _Hero(product: product),
          const SizedBox(height: AppSpacing.lg),
          _WarrantyCard(product: product),
          const SizedBox(height: AppSpacing.xxl),
          DocumentStripSection(
            documents: state.documents,
            productId: product.id,
            userId: product.userId,
          ),
          const SizedBox(height: AppSpacing.xxl),
          _ReminderSection(product: product, rules: state.reminderRules),
          const SizedBox(height: AppSpacing.xxl),
          _ServiceHistorySection(product: product, events: state.serviceEvents),
          const SizedBox(height: AppSpacing.xxl),
          _DetailsSection(product: product),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    Product product,
  ) async {
    // docs/02.B: warn that linked documents and history go too.
    final confirmed = await confirmAction(
      context,
      title: 'Delete ${product.name}?',
      message:
          'This removes the product, its documents and service history from '
          'your vault (and from the cloud on next sync). This cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed) return;
    await ref
        .read(productDetailControllerProvider(product.id).notifier)
        .deleteProduct();
    if (context.mounted) {
      WvSnackbar.show(context, 'Product deleted', icon: Icons.delete_outline);
      context.go('/vault');
    }
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return WvCard(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProductMonogram(product: product, size: 56),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: AppTypography.screenTitle(c.textPrimary)
                          .copyWith(fontSize: 22),
                    ),
                    if (product.brand != null ||
                        product.modelNumber != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        [product.brand, product.modelNumber]
                            .whereType<String>()
                            .where((s) => s.isNotEmpty)
                            .join(' · '),
                        style: AppTypography.body(c.textSecondary)
                            .copyWith(fontSize: 14),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              StatusPill(status: product.status),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  product.statusHint,
                  style: AppTypography.caption(c.textSecondary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          if (product.isArchived) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: c.surfaceMuted,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.archive_outlined,
                    size: 15,
                    color: c.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Archived',
                    style: AppTypography.caption(c.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WarrantyCard extends StatelessWidget {
  const _WarrantyCard({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final sc = context.statusColors;
    final end = product.warrantyEndDate;
    final days = end == null ? null : WvDate.daysFromToday(end);
    final hasCoverage =
        end != null && product.datesConfirmed && days != null && days >= 0;

    return WvCard(
      color: hasCoverage ? c.accentSoft : c.surface,
      borderColor: hasCoverage ? Colors.transparent : null,
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'WARRANTY',
                  style: AppTypography.caption(c.textSecondary).copyWith(
                    letterSpacing: 1.1,
                    fontWeight: FontWeight.w600,
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  switch (product.status) {
                    ProductStatus.noWarranty => 'Not recorded',
                    ProductStatus.needsReview => 'Needs review',
                    ProductStatus.upcoming => 'Starts soon',
                    ProductStatus.active => 'Active',
                    ProductStatus.expiringSoon => 'Expiring soon',
                    ProductStatus.expired => 'Expired',
                  },
                  style: AppTypography.screenTitle(
                    hasCoverage ? c.accent : c.textPrimary,
                  ).copyWith(fontSize: 19),
                ),
                const SizedBox(height: 4),
                Text(
                  end == null
                      ? 'Add dates to track coverage'
                      : 'Ends ${WvDate.displayFull(end)}',
                  style: AppTypography.numeric(c.textSecondary, fontSize: 13.5),
                ),
              ],
            ),
          ),
          if (days != null && product.datesConfirmed) ...[
            const SizedBox(width: AppSpacing.md),
            SizedBox(
              width: 74,
              height: 74,
              child: Stack(
                children: [
                  CircularProgressIndicator(
                    value: days <= 0
                        ? 0
                        : days >= 365
                        ? 1
                        : days / 365,
                    strokeWidth: 7,
                    color: days <= 0
                        ? sc.expired
                        : days <= 30
                        ? sc.expiring
                        : c.accent,
                    backgroundColor: c.surfaceMuted,
                  ),
                  Center(
                    child: Text(
                      days <= 0 ? '0' : '$days',
                      style: AppTypography.numeric(
                        c.textPrimary,
                        fontSize: 20,
                        weight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReminderSection extends StatelessWidget {
  const _ReminderSection({required this.product, required this.rules});

  final Product product;
  final List<ReminderRule> rules;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final enabled = rules.where((r) => r.enabled).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Reminders',
          actionLabel: 'Manage',
          onAction: () =>
              showReminderPrefsSheet(context, productId: product.id),
        ),
        if (enabled.isEmpty)
          WvCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Icon(
                  Icons.notifications_off_outlined,
                  color: c.textSecondary,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'No reminders set for this product yet.',
                    style: AppTypography.body(c.textSecondary)
                        .copyWith(fontSize: 14),
                  ),
                ),
              ],
            ),
          )
        else
          WvCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              children: [
                for (final (i, rule) in enabled.indexed) ...[
                  if (i > 0) const Divider(),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Row(
                      children: [
                        Icon(Icons.alarm, size: 17, color: c.accent),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            rule.daysBefore == 0
                                ? 'On expiry day'
                                : '${rule.daysBefore} day${rule.daysBefore == 1 ? '' : 's'} before expiry',
                            style: AppTypography.body(c.textPrimary)
                                .copyWith(fontSize: 14),
                          ),
                        ),
                        Text(
                          rule.localTimeLabel,
                          style: AppTypography.numeric(
                            c.textSecondary,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _ServiceHistorySection extends StatelessWidget {
  const _ServiceHistorySection({required this.product, required this.events});

  final Product product;
  final List events;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          title: 'Service history',
          actionLabel: 'Add event',
          onAction: () => showServiceEventSheet(context, productId: product.id),
        ),
        if (events.isEmpty)
          WvCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Icon(
                  Icons.history,
                  color: context.colors.textSecondary,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    'Repairs, services and claims for this product will appear here.',
                    style: AppTypography.body(context.colors.textSecondary)
                        .copyWith(fontSize: 14),
                  ),
                ),
              ],
            ),
          )
        else
          ServiceTimeline(events: events.cast(), productId: product.id),
      ],
    );
  }
}

class _DetailsSection extends StatelessWidget {
  const _DetailsSection({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rows = <(String, String)>[
      if (product.serialNumber != null)
        ('Serial number', product.serialNumber!),
      if (product.purchaseDate != null)
        ('Purchase date', WvDate.display(product.purchaseDate)),
      if (product.purchasePrice != null)
        (
          'Purchase price',
          '${product.currency ?? ''} ${product.purchasePrice!.toStringAsFixed(2)}',
        ),
      if (product.sellerName != null) ('Seller', product.sellerName!),
      if (product.warrantyType != null)
        (
          'Warranty type',
          product.warrantyTypeEnum?.label ?? product.warrantyType!,
        ),
      if (product.warrantyProvider != null)
        ('Provider', product.warrantyProvider!),
      ('Added', WvDate.display(product.createdAt)),
    ];
    if (rows.isEmpty && product.notes == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(title: 'Details'),
        WvCard(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.sm,
          ),
          child: Column(
            children: [
              for (final (i, row) in rows.indexed) ...[
                if (i > 0) const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 118,
                        child: Text(
                          row.$1,
                          style: AppTypography.caption(c.textSecondary),
                        ),
                      ),
                      Expanded(
                        child: SelectableText(
                          row.$2,
                          style: AppTypography.body(c.textPrimary)
                              .copyWith(fontSize: 14),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        if (product.notes != null && product.notes!.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          WvCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Notes', style: AppTypography.label(c.textSecondary)),
                const SizedBox(height: AppSpacing.sm),
                SelectableText(
                  product.notes!,
                  style: AppTypography.body(c.textPrimary)
                      .copyWith(fontSize: 14),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
