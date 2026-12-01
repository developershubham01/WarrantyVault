/// Typed failures used across the app (docs/05 "Error handling").
///
/// Failures carry user-safe messages; technical detail stays in [debugInfo]
/// and is only logged, never shown, per docs/09.
sealed class AppFailure {
  const AppFailure(this.userMessage, {this.debugInfo});

  final String userMessage;
  final String? debugInfo;

  @override
  String toString() => '$runtimeType($userMessage)';
}

class AuthFailure extends AppFailure {
  const AuthFailure(super.userMessage, {super.debugInfo});
}

class ValidationFailure extends AppFailure {
  const ValidationFailure(super.userMessage, {super.debugInfo});
}

class NetworkFailure extends AppFailure {
  const NetworkFailure(super.userMessage, {super.debugInfo});
}

class StorageFailure extends AppFailure {
  const StorageFailure(super.userMessage, {super.debugInfo});
}

class PermissionFailure extends AppFailure {
  const PermissionFailure(super.userMessage, {super.debugInfo});
}

class SubscriptionFailure extends AppFailure {
  const SubscriptionFailure(super.userMessage, {super.debugInfo});
}

class QuotaFailure extends AppFailure {
  const QuotaFailure(super.userMessage, {super.debugInfo});
}

class UnknownFailure extends AppFailure {
  const UnknownFailure(super.userMessage, {super.debugInfo});
}
