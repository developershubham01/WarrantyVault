import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/products_dao.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/wv_date.dart';
import '../../../shared/models/product.dart';
import '../../../shared/models/product_document.dart';
import '../../../shared/models/reminder.dart';
import '../../../shared/models/product_document.dart' show ServiceEvent;
import '../../auth/presentation/auth_controller.dart';
import '../../documents/data/document_repository.dart';
import '../../products/data/product_repository.dart';
import '../../reminders/data/reminder_repository.dart';

enum ActivityType { reminder, added, document, service }

/// One merged activity row.
class ActivityEvent {
  const ActivityEvent({
    required this.type,
    required this.occurredAt,
    required this.productId,
    this.productName,
    this.detail,
    this.upcoming = false,
  });

  final ActivityType type;
  final DateTime occurredAt;
  final String productId;
  final String? productName;
  final String? detail;
  final bool upcoming; // true for scheduled (future) reminders
}

/// Activity screen (docs/03): upcoming reminders first, then recent events,
/// filterable by type. This is the in-app reminder center that never breaks.
class ActivityController extends Notifier<List<ActivityEvent>> {
  @override
  List<ActivityEvent> build() {
    final userId = ref.watch(currentUserIdProvider);
    if (userId == null) return const [];

    // Watch everything live; recompute on any change.
    final products =
        ref.watch(vaultProductsStreamProvider).value ?? const <Product>[];
    final docs =
        ref.watch(vaultDocsStreamProvider).value ?? const <ProductDocument>[];
    final rules =
        ref.watch(userRulesStreamProvider(userId)).value ??
        const <ReminderRule>[];
    final serviceEvents =
        ref.watch(userServiceEventsStreamProvider(userId)).value ??
        const <ServiceEvent>[];

    final byId = {for (final p in products) p.id: p};
    final now = DateTime.now();
    final events = <ActivityEvent>[];

    // 1) Upcoming reminders (in-app fallback, docs/07).
    for (final rule in rules) {
      final product = byId[rule.productId];
      if (product == null || product.isArchived || !rule.enabled) continue;
      if (product.warrantyEndDate == null || !product.datesConfirmed) continue;
      final reminderDate = WvDate.dateOnly(product.warrantyEndDate!)
          .subtract(Duration(days: rule.daysBefore));
      final fireAt = DateTime(
        reminderDate.year,
        reminderDate.month,
        reminderDate.day,
        rule.localTimeMinutes ~/ 60,
        rule.localTimeMinutes % 60,
      );
      if (fireAt.isAfter(now)) {
        events.add(
          ActivityEvent(
            type: ActivityType.reminder,
            occurredAt: fireAt,
            productId: product.id,
            productName: product.name,
            detail: rule.daysBefore == 0
                ? 'Expires today'
                : 'Expires in ${WvDate.daysFromToday(product.warrantyEndDate!)} days',
            upcoming: true,
          ),
        );
      }
    }

    // 2) Recently added products.
    for (final p in products.where((p) => !p.isArchived).take(15)) {
      events.add(
        ActivityEvent(
          type: ActivityType.added,
          occurredAt: p.createdAt,
          productId: p.id,
          productName: p.name,
          detail: 'Added to vault',
        ),
      );
    }

    // 3) Document events.
    for (final d in docs.take(15)) {
      events.add(
        ActivityEvent(
          type: ActivityType.document,
          occurredAt: d.createdAt,
          productId: d.productId ?? '',
          productName: byId[d.productId]?.name,
          detail: 'Document · ${d.documentType.label}',
        ),
      );
    }

    // 4) Service events.
    for (final e in serviceEvents.take(20)) {
      events.add(
        ActivityEvent(
          type: ActivityType.service,
          occurredAt: e.serviceDate ?? e.createdAt,
          productId: e.productId,
          productName: byId[e.productId]?.name,
          detail: e.issueDescription ?? 'Service event',
        ),
      );
    }

    // Upcoming first (soonest), then newest events.
    events.sort((a, b) {
      if (a.upcoming != b.upcoming) return a.upcoming ? -1 : 1;
      if (a.upcoming) return a.occurredAt.compareTo(b.occurredAt);
      return b.occurredAt.compareTo(a.occurredAt);
    });
    return events;
  }
}

final vaultProductsStreamProvider = StreamProvider<List<Product>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return Stream.value(const []);
  return ref.watch(productRepositoryProvider).watchProducts(userId);
});

final vaultDocsStreamProvider = StreamProvider<List<ProductDocument>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return Stream.value(const []);
  return ref.watch(documentRepositoryProvider).watchAll(userId);
});

final userRulesStreamProvider = StreamProvider.autoDispose
    .family<List<ReminderRule>, String>((ref, userId) {
      return ref.watch(reminderRepositoryProvider).watchRules(userId);
    });

final userServiceEventsStreamProvider = StreamProvider.autoDispose
    .family<List<ServiceEvent>, String>((ref, userId) {
      return ref
          .watch(productsDaoProvider)
          .watchAllServiceEvents(userId)
          .map((rows) => rows.map((r) => r.model).toList());
    });

final activityControllerProvider =
    NotifierProvider.autoDispose<ActivityController, List<ActivityEvent>>(
      ActivityController.new,
    );
