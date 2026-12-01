import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/wv_date.dart';
import '../../../shared/models/product.dart';
import '../../../shared/models/enums.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../products/data/product_repository.dart';

enum VaultFilter {
  all,
  active,
  expiringSoon,
  expired,
  noWarranty,
  needsReview,
  archived,
}

enum VaultSort { recentlyAdded, name, expiryDate, purchaseDate }

extension VaultFilterX on VaultFilter {
  String get label => switch (this) {
    VaultFilter.all => 'All',
    VaultFilter.active => 'Active',
    VaultFilter.expiringSoon => 'Expiring soon',
    VaultFilter.expired => 'Expired',
    VaultFilter.noWarranty => 'No warranty',
    VaultFilter.needsReview => 'Needs review',
    VaultFilter.archived => 'Archived',
  };

  bool matches(Product p) {
    if (this == VaultFilter.archived) return p.isArchived;
    if (p.isArchived) return false;
    return switch (this) {
      VaultFilter.all => true,
      VaultFilter.active =>
        p.status == ProductStatus.active || p.status == ProductStatus.upcoming,
      VaultFilter.expiringSoon => p.status == ProductStatus.expiringSoon,
      VaultFilter.expired => p.status == ProductStatus.expired,
      VaultFilter.noWarranty => p.status == ProductStatus.noWarranty,
      VaultFilter.needsReview => p.status == ProductStatus.needsReview,
      VaultFilter.archived => false,
    };
  }
}

class VaultState {
  const VaultState({
    this.query = '',
    this.filter = VaultFilter.all,
    this.sort = VaultSort.recentlyAdded,
    this.category,
  });

  final String query;
  final VaultFilter filter;
  final VaultSort sort;
  final ProductCategory? category;

  VaultState copyWith({
    String? query,
    VaultFilter? filter,
    VaultSort? sort,
    ProductCategory? category,
    bool clearCategory = false,
  }) => VaultState(
    query: query ?? this.query,
    filter: filter ?? this.filter,
    sort: sort ?? this.sort,
    category: clearCategory ? null : (category ?? this.category),
  );

  List<Product> apply(List<Product> products) {
    final q = query.trim().toLowerCase();
    var out = products.where((p) {
      if (!filter.matches(p)) return false;
      if (category != null && p.categoryEnum != category) return false;
      if (q.isEmpty) return true;
      // docs/02.E: search name, brand, model, serial, seller.
      return [
        p.name,
        p.brand,
        p.modelNumber,
        p.serialNumber,
        p.sellerName,
      ].any((field) => field?.toLowerCase().contains(q) ?? false);
    }).toList();

    int cmp(DateTime? a, DateTime? b, bool desc) {
      if (a == null && b == null) return 0;
      if (a == null) return 1; // nulls last regardless of direction
      if (b == null) return -1;
      return desc ? b.compareTo(a) : a.compareTo(b);
    }

    out.sort(
      (a, b) => switch (sort) {
        VaultSort.recentlyAdded => b.createdAt.compareTo(a.createdAt),
        VaultSort.name => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        VaultSort.expiryDate => cmp(
          a.warrantyEndDate,
          b.warrantyEndDate,
          false,
        ),
        VaultSort.purchaseDate => cmp(a.purchaseDate, b.purchaseDate, true),
      },
    );
    return out;
  }
}

class VaultController extends Notifier<VaultState> {
  @override
  VaultState build() => VaultState();

  void setQuery(String q) => state = state.copyWith(query: q);
  void setFilter(VaultFilter f) => state = state.copyWith(filter: f);
  void setSort(VaultSort s) => state = state.copyWith(sort: s);
  void setCategory(ProductCategory? category) => state = state.copyWith(
    category: category,
    clearCategory: category == null,
  );
  void reset() => state = VaultState();
}

final NotifierProvider<VaultController, VaultState> vaultControllerProvider =
    NotifierProvider<VaultController, VaultState>(VaultController.new);

final vaultProductsProvider = StreamProvider.autoDispose<List<Product>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return Stream.value(const []);
  return ref.watch(productRepositoryProvider).watchProducts(userId);
});

/// Filtered + sorted view consumed by the vault list.
final vaultVisibleProductsProvider = Provider.autoDispose<List<Product>>((ref) {
  final products = ref.watch(vaultProductsProvider).value ?? const <Product>[];
  final state = ref.watch(vaultControllerProvider);
  return state.apply(products);
});
