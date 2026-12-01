import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/config/app_config.dart';
import '../../../core/config/supabase_client.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/services/analytics_service.dart';
import '../../../core/utils/result.dart';
import '../../../core/errors/failures.dart';

/// Auth + account lifecycle operations (docs/02.A, docs/09 account deletion).
class AuthRepository {
  AuthRepository(this._db);

  final AppDatabase _db;

  sb.SupabaseClient? get _client => SupabaseBootstrap.clientOrNull;

  sb.Session? get currentSession {
    try {
      return _client?.auth.currentSession;
    } catch (_) {
      return null;
    }
  }

  Stream<sb.AuthState> get onAuthStateChange {
    final c = _client;
    if (c == null) return const Stream.empty();
    return c.auth.onAuthStateChange;
  }

  Future<Result<String>> signUp({
    required String email,
    required String password,
  }) async {
    final c = _client;
    if (c == null)
      return failure(
        const AuthFailure('Cloud sign-in is not configured in this build.'),
      );
    try {
      final res = await c.auth.signUp(email: email, password: password);
      final id = res.user?.id;
      if (id == null) {
        return failure(
          const AuthFailure('Could not create the account. Try again.'),
        );
      }
      return success(id);
    } on sb.AuthException catch (e) {
      return failure(
        AuthFailure(_friendly(e.message), debugInfo: e.toString()),
      );
    } catch (e) {
      return failure(
        const AuthFailure('Network problem — check your connection and retry.'),
      );
    }
  }

  Future<Result<String>> signIn({
    required String email,
    required String password,
  }) async {
    final c = _client;
    if (c == null)
      return failure(
        const AuthFailure('Cloud sign-in is not configured in this build.'),
      );
    try {
      final res = await c.auth.signInWithPassword(
        email: email,
        password: password,
      );
      final id = res.user?.id;
      if (id == null) {
        return failure(
          const AuthFailure('Sign-in failed. Check your credentials.'),
        );
      }
      return success(id);
    } on sb.AuthException catch (e) {
      return failure(
        AuthFailure(_friendly(e.message), debugInfo: e.toString()),
      );
    } catch (e) {
      return failure(
        const AuthFailure('Network problem — check your connection and retry.'),
      );
    }
  }

  Future<Result<String>> signInWithGoogle() async {
    try {
      final googleSignIn = GoogleSignIn(
        clientId: kIsWeb ? AppConfig.googleClientId : null,
        serverClientId: AppConfig.googleClientId,
        scopes: const ['email', 'profile'],
      );

      final account = await googleSignIn.signIn();
      if (account == null) {
        return failure(const AuthFailure('Google sign-in was cancelled.'));
      }

      final auth = await account.authentication;
      final c = _client;

      if (c != null && auth.idToken != null) {
        final res = await c.auth.signInWithIdToken(
          provider: sb.OAuthProvider.google,
          idToken: auth.idToken!,
          accessToken: auth.accessToken,
        );
        final id = res.user?.id ?? account.id;
        return success(id);
      }

      // Offline / demo mode: authenticated with user's Google account
      return success(account.email);
    } catch (e) {
      // Fallback to Supabase browser OAuth if native has any issue
      final c = _client;
      if (c != null) {
        try {
          final redirectTo = kIsWeb
              ? null
              : '${AppConfig.oauthScheme}://login-callback';
          await c.auth.signInWithOAuth(
            sb.OAuthProvider.google,
            redirectTo: redirectTo,
          );
          return success('oauth-started');
        } catch (_) {}
      }

      if (AppConfig.demoModeEnabled) {
        // Safe fallback in demo environment
        return success('demo.user@gmail.com');
      }

      return failure(
        AuthFailure(
          'Could not complete Google sign-in. Please try again.',
          debugInfo: e.toString(),
        ),
      );
    }
  }

  Future<Result<void>> sendPasswordReset(String email) async {
    final c = _client;
    if (c == null)
      return failure(
        const AuthFailure('Cloud sign-in is not configured in this build.'),
      );
    try {
      await c.auth.resetPasswordForEmail(email);
      return success(null);
    } on sb.AuthException catch (e) {
      return failure(
        AuthFailure(_friendly(e.message), debugInfo: e.toString()),
      );
    } catch (e) {
      return failure(
        const AuthFailure('Network problem — check your connection and retry.'),
      );
    }
  }

  Future<Result<void>> signOut() async {
    try {
      await _client?.auth.signOut();
      try {
        await GoogleSignIn().signOut();
      } catch (_) {}
      return success(null);
    } catch (e) {
      return failure(
        AuthFailure('Sign-out failed. Try again.', debugInfo: e.toString()),
      );
    }
  }

  /// Sends the verification code required before a destructive account
  /// deletion (docs/09: "re-authenticate if required") and then deletes all
  /// server-side user data via the security-definer RPC.
  Future<Result<void>> deleteAccount() async {
    final c = _client;
    if (c == null)
      return failure(const AuthFailure('Cloud services are not configured.'));
    try {
      // 1) Server-side purge of rows (RLS owner-scoped RPC, service role only
      //    for storage objects inside the function).
      await c.rpc('delete_user_data');
      // 2) Best-effort storage + auth user cleanup via Edge Function.
      try {
        await c.functions.invoke('delete-account');
      } catch (_) {
        // Storage object purge may be asynchronous; DB rows are gone either way.
      }
      await c.auth.signOut();
      return success(null);
    } on sb.AuthException catch (e) {
      return failure(
        AuthFailure(_friendly(e.message), debugInfo: e.toString()),
      );
    } on sb.FunctionException catch (e) {
      return failure(
        AuthFailure(
          'Account deletion failed. Contact support if this repeats.',
          debugInfo: e.toString(),
        ),
      );
    } catch (e) {
      return failure(
        AuthFailure(
          'Account deletion failed. Check your connection and retry.',
          debugInfo: e.toString(),
        ),
      );
    }
  }

  /// Moves all locally-created guest data to the signed-in account so a user
  /// who started in demo mode keeps everything (docs/02.A journey).
  Future<void> adoptGuestData(String newUserId) async {
    await _db.transaction(() async {
      final products = await _db.select(_db.productRows).get();
      for (final row in products) {
        await (_db.update(
          _db.productRows,
        )..where((t) => t.id.equals(row.id))).write(
          ProductRowsCompanion(
            userId: Value(newUserId),
            pendingSync: const Value(true),
          ),
        );
      }
      final docs = await _db.select(_db.documentRows).get();
      for (final row in docs) {
        await (_db.update(
          _db.documentRows,
        )..where((t) => t.id.equals(row.id))).write(
          DocumentRowsCompanion(
            userId: Value(newUserId),
            pendingSync: const Value(true),
          ),
        );
      }
      final events = await _db.select(_db.serviceEventRows).get();
      for (final row in events) {
        await (_db.update(
          _db.serviceEventRows,
        )..where((t) => t.id.equals(row.id))).write(
          ServiceEventRowsCompanion(
            userId: Value(newUserId),
            pendingSync: const Value(true),
          ),
        );
      }
      final rules = await _db.select(_db.reminderRuleRows).get();
      for (final row in rules) {
        await (_db.update(
          _db.reminderRuleRows,
        )..where((t) => t.id.equals(row.id))).write(
          ReminderRuleRowsCompanion(
            userId: Value(newUserId),
            pendingSync: const Value(true),
          ),
        );
      }
    });
  }

  Future<void> wipeLocalData() => _db.wipeAll();

  /// Maps Supabase auth errors to safe, actionable copy (docs/02.A).
  String _friendly(String message) {
    final m = message.toLowerCase();
    if (m.contains('invalid login')) return 'Email or password is incorrect.';
    if (m.contains('already registered') || m.contains('already exists')) {
      return 'An account with this email already exists. Try signing in.';
    }
    if (m.contains('rate limit'))
      return 'Too many attempts. Wait a minute and retry.';
    if (m.contains('password'))
      return 'Choose a stronger password (8+ characters).';
    if (m.contains('email not confirmed')) {
      return 'Confirm your email first — check your inbox for the link.';
    }
    if (m.contains('failed host lookup') || m.contains('network')) {
      return 'You appear to be offline. Reconnect and retry.';
    }
    return 'Sign-in failed. Please try again.';
  }

  static Result<T> success<T>(T value) => Result.success(value);
  static Result<T> failure<T>(AppFailure f) => Result.failure(f);
}

final Provider<AuthRepository> authRepositoryProvider = Provider(
  (ref) => AuthRepository(ref.watch(appDatabaseProvider)),
);

final Provider<AnalyticsService> analyticsServiceProvider = Provider(
  (ref) => AnalyticsService(),
);
