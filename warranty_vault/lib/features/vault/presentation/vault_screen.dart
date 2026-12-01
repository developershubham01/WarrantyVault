import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_spacing.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/widgets/states.dart';
import '../../../shared/models/enums.dart';
import '../../../shared/models/product.dart';
import '../../products/presentation/add_product/add_method_sheet.dart';
import 'vault_controller.dart';
import 'widgets/product_tile.dart';

/// Vault (docs/03): search, filter chips, sort control, product list.
class VaultScreen extends ConsumerWidget {
  const VaultScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final state = ref.watch(vaultControllerProvider);
    final controller = ref.read(vaultControllerProvider.notifier);
    final products = ref.watch(vaultVisibleProductsProvider);
    final totalCount = ref.watch(vaultProductsProvider).value?.length ?? 0;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text('Vault', style: AppTypography.screenTitle(c.textPrimary)),
        actions: [
          _SortButton(current: state.sort, onSelected: controller.setSort),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.sm,
              AppSpacing.xl,
              AppSpacing.md,
            ),
            child: TextField(
              onChanged: controller.setQuery,
              style: AppTypography.body(c.textPrimary),
              cursorColor: c.accent,
              decoration: InputDecoration(
                hintText: 'Search name, brand, model, serial…',
                prefixIcon: Icon(Icons.search, color: c.textSecondary),
                suffixIcon: state.query.isEmpty
                    ? null
                    : IconButton(
                        icon: Icon(
                          Icons.close,
                          size: 18,
                          color: c.textSecondary,
                        ),
                        onPressed: () {
                          controller.setQuery('');
                          FocusScope.of(context).unfocus();
                        },
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
              children: [
                ...VaultFilter.values.map(
                  (f) => Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: Text(f.label),
                      selected: state.filter == f,
                      onSelected: (_) => controller.setFilter(f),
                      labelStyle: AppTypography.label(
                        state.filter == f ? c.accent : c.textSecondary,
                      ).copyWith(fontSize: 12.5, fontWeight: FontWeight.w600),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                FilterChip(
                  label: Text(state.category?.label ?? 'Category'),
                  selected: state.category != null,
                  onSelected: (_) => _pickCategory(context, ref),
                  avatar: Icon(
                    Icons.category_outlined,
                    size: 15,
                    color: state.category != null ? c.accent : c.textSecondary,
                  ),
                  labelStyle: AppTypography.label(
                    state.category != null ? c.accent : c.textSecondary,
                  ).copyWith(fontSize: 12.5, fontWeight: FontWeight.w600),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
          Expanded(
            child: ref.watch(vaultProductsProvider).isLoading
                ? ListView(
                    padding: AppSpacing.page,
                    children: const [
                      Skeleton(height: 78, radius: 20),
                      SizedBox(height: 12),
                      Skeleton(height: 78, radius: 20),
                      SizedBox(height: 12),
                      Skeleton(height: 78, radius: 20),
                    ],
                  )
                : _VaultList(products: products, totalCount: totalCount),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showAddMethodSheet(context),
        backgroundColor: c.accent,
        foregroundColor: c.accentOnAccent,
        elevation: 2,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add'),
      ),
    );
  }

  Future<void> _pickCategory(BuildContext context, WidgetRef ref) async {
    final controller = ref.read(vaultControllerProvider.notifier);
    final current = ref.read(vaultControllerProvider).category;
    final picked = await showModalBottomSheet<ProductCategory>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final cat in ProductCategory.values)
              ListTile(
                leading: Icon(cat.icon),
                title: Text(cat.label),
                selected: cat == current,
                onTap: () => Navigator.of(context).pop(cat),
              ),
          ],
        ),
      ),
    );
    controller.setCategory(picked);
  }
}

class _VaultList extends StatelessWidget {
  const _VaultList({required this.products, required this.totalCount});

  final List<Product> products;
  final int totalCount;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (totalCount == 0) {
      return EmptyState(
        icon: Icons.inventory_2_outlined,
        title: 'Your vault is empty',
        message:
            'Add a product with its purchase and warranty details, '
            'or scan a receipt to fill things in automatically.',
        actionLabel: 'Add your first product',
        onAction: () => context.push('/products/new'),
      );
    }
    if (products.isEmpty) {
      return EmptyState(
        icon: Icons.search_off,
        title: 'No matches',
        message:
            'Nothing matches the current search and filters. '
            'Try different words or clear the filter.',
      );
    }
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        110,
      ),
      itemCount: products.length,
      separatorBuilder: (_, _2) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, i) => ProductTile(product: products[i]),
    );
  }
}

class _SortButton extends StatelessWidget {
  const _SortButton({required this.current, required this.onSelected});

  final VaultSort current;
  final ValueChanged<VaultSort> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<VaultSort>(
      icon: const Icon(Icons.sort),
      tooltip: 'Sort',
      onSelected: onSelected,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      itemBuilder: (context) => [
        for (final s in VaultSort.values)
          PopupMenuItem(
            value: s,
            child: Row(
              children: [
                Icon(current == s ? Icons.check : Icons.unfold_more, size: 18),
                const SizedBox(width: 10),
                Text(switch (s) {
                  VaultSort.recentlyAdded => 'Recently added',
                  VaultSort.name => 'Name (A–Z)',
                  VaultSort.expiryDate => 'Expiry date',
                  VaultSort.purchaseDate => 'Purchase date',
                }),
              ],
            ),
          ),
      ],
    );
  }
}
