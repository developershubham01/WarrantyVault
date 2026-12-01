import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../shared/models/product.dart';
import '../../../../shared/models/product_document.dart';
import '../../../../shared/models/reminder.dart';
import '../../../auth/presentation/auth_controller.dart';
import '../../../documents/data/document_repository.dart';
import '../../../reminders/data/reminder_repository.dart';
import '../../../service_history/data/service_event_repository.dart';
import '../../data/product_repository.dart';

/// Loads everything the product detail screen shows.
class ProductDetailState {
  const ProductDetailState({
    required this.loading,
    this.product,
    this.documents = const [],
    this.serviceEvents = const [],
    this.reminderRules = const [],
    this.notFound = false,
  });

  final bool loading;
  final Product? product;
  final List<ProductDocument> documents;
  final List<ServiceEvent> serviceEvents;
  final List<ReminderRule> reminderRules;
  final bool notFound;

  ProductDetailState copyWith({
    bool? loading,
    Product? product,
    List<ProductDocument>? documents,
    List<ServiceEvent>? serviceEvents,
    List<ReminderRule>? reminderRules,
    bool? notFound,
  }) => ProductDetailState(
    loading: loading ?? this.loading,
    product: product ?? this.product,
    documents: documents ?? this.documents,
    serviceEvents: serviceEvents ?? this.serviceEvents,
    reminderRules: reminderRules ?? this.reminderRules,
    notFound: notFound ?? this.notFound,
  );
}

/// Riverpod 3 family notifier: the product id arrives via the constructor.
class ProductDetailController extends Notifier<ProductDetailState> {
  ProductDetailController(this.productId);

  final String productId;

  @override
  ProductDetailState build() {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) {
      return const ProductDetailState(loading: false, notFound: true);
    }

    // Derive the whole state from live streams — the screen re-renders
    // whenever any slice changes, in the repository layer.
    final products =
        ref.watch(productsStreamProvider(userId)).value ?? const <Product>[];
    final docs =
        ref.watch(productDocsStreamProvider(productId)).value ??
        const <ProductDocument>[];
    final events =
        ref.watch(productEventsStreamProvider(productId)).value ??
        const <ServiceEvent>[];
    final rules =
        ref.watch(productRulesStreamProvider(productId)).value ??
        const <ReminderRule>[];

    Product? product;
    for (final p in products) {
      if (p.id == productId) {
        product = p;
        break;
      }
    }

    final sortedEvents = events.toList()
      ..sort(
        (a, b) => (b.serviceDate ?? DateTime(1970)).compareTo(
          a.serviceDate ?? DateTime(1970),
        ),
      );

    return ProductDetailState(
      loading: false,
      product: product,
      notFound: product == null,
      documents: docs,
      serviceEvents: sortedEvents,
      reminderRules: rules,
    );
  }

  Future<void> archive(bool archived) async {
    final product = state.product;
    if (product == null) return;
    await ref.read(productRepositoryProvider).setArchived(product.id, archived);
  }

  Future<void> deleteProduct() async {
    final product = state.product;
    if (product == null) return;
    await ref.read(productRepositoryProvider).delete(product.id);
  }
}

final productDetailControllerProvider = NotifierProvider.autoDispose
    .family<ProductDetailController, ProductDetailState, String>(
      ProductDetailController.new,
    );
