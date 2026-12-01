import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/wv_date.dart';
import '../../../shared/models/product.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../products/data/product_repository.dart';

/// Dashboard summary derived from the live product stream.
class HomeSummary {
  const HomeSummary({
    required this.total,
    required this.active,
    required this.expiringSoon,
    required this.nextExpiry,
    required this.upcoming,
    required this.recentlyAdded,
    required this.needsReview,
  });

  final int total;
  final int active;
  final int expiringSoon;
  final Product? nextExpiry;
  final List<Product> upcoming;
  final List<Product> recentlyAdded;
  final int needsReview;

  static HomeSummary empty() => const HomeSummary(
    total: 0,
    active: 0,
    expiringSoon: 0,
    nextExpiry: null,
    upcoming: [],
    recentlyAdded: [],
    needsReview: 0,
  );
}

final homeSummaryProvider = StreamProvider.autoDispose<HomeSummary>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return Stream.value(HomeSummary.empty());
  return ref.watch(productRepositoryProvider).watchProducts(userId).map((all) {
    final live = all.where((p) => !p.isArchived).toList();

    final withExpiry =
        live
            .where((p) => p.warrantyEndDate != null && p.datesConfirmed)
            .toList()
          ..sort((a, b) => a.warrantyEndDate!.compareTo(b.warrantyEndDate!));

    final expiringSoon = withExpiry
        .where(
          (p) =>
              p.status == ProductStatus.expiringSoon ||
              p.status == ProductStatus.expired,
        )
        .length;
    final active =
        withExpiry.where((p) => p.status == ProductStatus.active).length +
        withExpiry.where((p) => p.status == ProductStatus.upcoming).length;

    final upcoming = withExpiry
        .where((p) => WvDate.daysFromToday(p.warrantyEndDate!) >= 0)
        .take(3)
        .toList();

    return HomeSummary(
      total: live.length,
      active: active,
      expiringSoon: expiringSoon,
      nextExpiry: withExpiry.isEmpty ? null : withExpiry.first,
      upcoming: upcoming,
      recentlyAdded:
          (live.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt)))
              .take(5)
              .toList(),
      needsReview: live
          .where((p) => p.status == ProductStatus.needsReview)
          .length,
    );
  });
});
