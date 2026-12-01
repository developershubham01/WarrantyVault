import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/daos/reminders_dao.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/database/sync/sync_provider.dart';
import '../../../core/services/notification_service.dart';
import '../../../shared/models/reminder.dart';
import '../../auth/presentation/auth_controller.dart';
import '../logic/reminder_planner.dart';

/// Reminder rule management + local schedule reconciliation (docs/07).
class ReminderRepository {
  ReminderRepository(this._ref);

  final Ref _ref;

  RemindersDao get _dao => _ref.read(remindersDaoProvider);

  Stream<List<ReminderRule>> watchRules(String userId) =>
      _dao.watchAll(userId).map((rows) => rows.map((r) => r.model).toList());

  Future<List<ReminderRule>> rulesForProduct(String productId) async =>
      (await _dao.forProduct(productId)).map((r) => r.model).toList();

  Stream<List<ReminderRule>> watchRulesForProduct(String productId) => _dao
      .watchForProduct(productId)
      .map((rows) => rows.map((r) => r.model).toList());

  Future<ReminderRule> upsertRule(
    ReminderRule rule, {
    required String userId,
  }) async {
    final marked = ReminderRule(
      id: rule.id,
      userId: rule.userId,
      productId: rule.productId,
      daysBefore: rule.daysBefore,
      localTimeMinutes: rule.localTimeMinutes,
      enabled: rule.enabled,
      createdAt: rule.createdAt,
      updatedAt: DateTime.now().toUtc(),
    );
    await _dao.upsert(reminderRuleToRow(marked, pendingSync: true));
    _triggerSync(userId);
    return marked;
  }

  Future<void> deleteRule(String ruleId, {required String userId}) async {
    await _dao.deleteById(ruleId);
    await reconcileAll(userId);
    _triggerSync(userId);
  }

  /// Full local re-schedule pass — run after login, sync pulls, expiry edits,
  /// token refresh (docs/07 "Reconcile scheduled reminders after …").
  Future<void> reconcileAll(String userId) async {
    final rules = await _dao.watchAll(userId).first;
    final rulesByProduct = <String, List<ReminderRule>>{};
    for (final r in rules) {
      rulesByProduct.putIfAbsent(r.productId, () => []).add(r.model);
    }

    final planner = const ReminderPlanner();
    final keepIds = <int>{};

    final productRows = await _ref
        .read(productsDaoProvider)
        .watchProducts(userId)
        .first;
    for (final row in productRows) {
      final product = row.model;
      if (product.isArchived) continue; // archived → no reminders (docs/07)
      final planned = planner.plan(
        productId: product.id,
        productName: product.name,
        warrantyEndDate: product.warrantyEndDate,
        datesConfirmed: product.datesConfirmed,
        rules: rulesByProduct[product.id] ?? const [],
      );
      for (final p in planned) {
        keepIds.add(p.notificationId);
        await NotificationService.instance.schedule(
          id: p.notificationId,
          dedupeKey: p.dedupeKey,
          productId: product.id,
          title: 'Warranty expiring soon',
          body: '${product.name} warranty ends soon. Review coverage now.',
          fireAtLocal: p.fireAt,
        );
      }
    }

    // Cancel anything stale (expiry edited, product deleted/archived).
    await NotificationService.instance.cancelExcept(keepIds);
  }

  void _triggerSync(String userId) {
    if (userId.startsWith('local-')) return;
    Future<void>.microtask(() {
      _ref.read(syncEngineProvider(userId)).syncAll(userId);
    });
  }
}

final Provider<ReminderRepository> reminderRepositoryProvider =
    Provider<ReminderRepository>((ref) => ReminderRepository(ref));

/// Live reminder rules for one product.
final productRulesStreamProvider = StreamProvider.autoDispose
    .family<List<ReminderRule>, String>((ref, productId) {
      return ref
          .watch(reminderRepositoryProvider)
          .watchRulesForProduct(productId);
    });

/// Live reminder rules for a user.
final userRulesStreamProvider = StreamProvider.autoDispose
    .family<List<ReminderRule>, String>((ref, userId) {
      return ref.watch(reminderRepositoryProvider).watchRules(userId);
    });
