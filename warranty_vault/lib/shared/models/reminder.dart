import 'package:flutter/material.dart';

/// Reminder preference for a single product (docs/06 reminder_preferences).
class ReminderRule {
  const ReminderRule({
    required this.id,
    required this.userId,
    required this.productId,
    required this.daysBefore,
    required this.localTimeMinutes,
    this.enabled = true,
    required this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String userId;
  final String productId;

  /// Days before warranty end date (0 = on the expiry day itself).
  final int daysBefore;

  /// Minutes after midnight, local time (default 09:00 → 540).
  final int localTimeMinutes;
  final bool enabled;
  final DateTime createdAt;
  final DateTime? updatedAt;

  static const int defaultMinutes = 9 * 60;

  String get localTimeLabel {
    final h = localTimeMinutes ~/ 60;
    final m = localTimeMinutes % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
  }

  ReminderRule copyWith({
    int? daysBefore,
    int? localTimeMinutes,
    bool? enabled,
  }) => ReminderRule(
    id: id,
    userId: userId,
    productId: productId,
    daysBefore: daysBefore ?? this.daysBefore,
    localTimeMinutes: localTimeMinutes ?? this.localTimeMinutes,
    enabled: enabled ?? this.enabled,
    createdAt: createdAt,
    updatedAt: updatedAt ?? DateTime.now().toUtc(),
  );

  Map<String, dynamic> toSupabaseJson() => {
    'id': id,
    'user_id': userId,
    'product_id': productId,
    'days_before': daysBefore,
    'local_time': localTimeLabel,
    'enabled': enabled,
    'created_at': createdAt.toUtc().toIso8601String(),
    'updated_at': (updatedAt ?? createdAt).toUtc().toIso8601String(),
  };

  static ReminderRule fromSupabaseJson(Map<String, dynamic> json) {
    final time = (json['local_time'] as String?) ?? '09:00';
    final parts = time.split(':');
    return ReminderRule(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      productId: json['product_id'] as String,
      daysBefore: (json['days_before'] as num).toInt(),
      localTimeMinutes:
          int.parse(parts[0]) * 60 +
          (parts.length > 1 ? int.parse(parts[1]) : 0),
      enabled: (json['enabled'] as bool?) ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.parse(json['updated_at'] as String),
    );
  }
}

/// One scheduled reminder occurrence (computed, shown in-app — docs/07
/// "provide an in-app upcoming reminders list").
class ReminderItem {
  const ReminderItem({
    required this.productId,
    required this.productName,
    required this.ruleId,
    required this.daysBefore,
    required this.fireAt,
    required this.expiryDate,
  });

  final String productId;
  final String productName;
  final String ruleId;
  final int daysBefore;
  final DateTime fireAt;
  final DateTime expiryDate;

  /// Stable dedupe key shared by local scheduler and server jobs (docs/07).
  /// Format: p:{productId}:{daysBefore}:{expiryIso}. Versioning is achieved
  /// by the expiry component changing when the user edits dates.
  String get dedupeKey =>
      'p:$productId:$daysBefore:${expiryDate.toIso8601String().substring(0, 10)}';

  /// Notification id (32-bit) derived deterministically from the dedupe key.
  int get notificationId => dedupeKey.hashCode & 0x7fffffff;

  String label(BuildContext _) {
    if (daysBefore == 0) return 'Expires today';
    if (daysBefore == 1) return '1 day before expiry';
    return '$daysBefore days before expiry';
  }
}

/// User-facing notification preferences (global, stored in profile/meta).
class NotificationPreferences {
  const NotificationPreferences({
    this.pushEnabled = true,
    this.localEnabled = true,
    this.defaultLeadDays = const [30, 7, 1],
    this.quietStartMinutes = 22 * 60,
    this.quietEndMinutes = 7 * 60,
  });

  final bool pushEnabled;
  final bool localEnabled;

  /// Default lead times offered when enabling reminders for a new product.
  final List<int> defaultLeadDays;

  /// Quiet hours: notifications are never scheduled inside the window.
  final int quietStartMinutes;
  final int quietEndMinutes;

  NotificationPreferences copyWith({
    bool? pushEnabled,
    bool? localEnabled,
    List<int>? defaultLeadDays,
    int? quietStartMinutes,
    int? quietEndMinutes,
  }) => NotificationPreferences(
    pushEnabled: pushEnabled ?? this.pushEnabled,
    localEnabled: localEnabled ?? this.localEnabled,
    defaultLeadDays: defaultLeadDays ?? this.defaultLeadDays,
    quietStartMinutes: quietStartMinutes ?? this.quietStartMinutes,
    quietEndMinutes: quietEndMinutes ?? this.quietEndMinutes,
  );
}
