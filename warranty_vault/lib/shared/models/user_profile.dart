/// User profile (docs/06 profiles) + cached subscription entitlement
/// (docs/10: entitlements are server-authoritative).
library;

class UserProfile {
  const UserProfile({
    required this.id,
    this.displayName,
    this.avatarPath,
    this.preferredCurrency = 'INR',
    this.dateFormat = 'dd MMM yyyy',
    this.email,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String? displayName;
  final String? avatarPath;
  final String preferredCurrency;
  final String dateFormat;
  final String? email;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  /// Best available display name, with a friendly fallback.
  String get bestName {
    if (displayName != null && displayName!.trim().isNotEmpty)
      return displayName!.trim();
    if (email != null && email!.isNotEmpty) return email!.split('@').first;
    return 'there';
  }

  Map<String, dynamic> toSupabaseJson() => {
    'id': id,
    'display_name': displayName,
    'avatar_path': avatarPath,
    'preferred_currency': preferredCurrency,
    'date_format': dateFormat,
    'updated_at': (updatedAt ?? DateTime.now()).toUtc().toIso8601String(),
  };

  static UserProfile fromSupabaseJson(
    Map<String, dynamic> json, {
    String? email,
  }) => UserProfile(
    id: json['id'] as String,
    displayName: json['display_name'] as String?,
    avatarPath: json['avatar_path'] as String?,
    preferredCurrency: (json['preferred_currency'] as String?) ?? 'INR',
    dateFormat: (json['date_format'] as String?) ?? 'dd MMM yyyy',
    email: email,
    createdAt: json['created_at'] == null
        ? null
        : DateTime.parse(json['created_at'] as String),
    updatedAt: json['updated_at'] == null
        ? null
        : DateTime.parse(json['updated_at'] as String),
  );
}

/// Subscription plan / entitlement snapshot (docs/06 subscriptions, docs/10).
class SubscriptionEntitlement {
  const SubscriptionEntitlement({
    this.provider,
    this.planId,
    this.status,
    this.currentPeriodEnd,
  });

  final String? provider;
  final String? planId;
  final String? status;
  final DateTime? currentPeriodEnd;

  static const SubscriptionEntitlement free = SubscriptionEntitlement();

  bool get isPlus {
    if (status == null || currentPeriodEnd == null) return false;
    const activeStates = {'active', 'in_grace_period', 'in_grace'};
    return activeStates.contains(status!.toLowerCase()) &&
        currentPeriodEnd!.isAfter(DateTime.now());
  }

  String get planLabel => switch (planId) {
    'wv_plus_monthly' => 'Plus · Monthly',
    'wv_plus_yearly' => 'Plus · Yearly',
    null => 'Free',
    _ => 'Plus',
  };

  factory SubscriptionEntitlement.fromJson(Map<String, dynamic> json) =>
      SubscriptionEntitlement(
        provider: json['provider'] as String?,
        planId: json['plan_id'] as String?,
        status: json['status'] as String?,
        currentPeriodEnd: json['current_period_end'] == null
            ? null
            : DateTime.parse(json['current_period_end'] as String),
      );
}
