import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../../core/config/app_config.dart';
import '../../../core/services/analytics_service.dart';
import '../data/auth_repository.dart';

enum AuthMode { unknown, signedIn, guest, signedOut }

class AuthState {
  const AuthState({required this.mode, this.userId, this.email});

  final AuthMode mode;
  final String? userId;
  final String? email;

  bool get isAuthenticated =>
      mode == AuthMode.signedIn || mode == AuthMode.guest;
  bool get isGuest => mode == AuthMode.guest;
}

/// Resolves and tracks the auth session.
///
/// Startup resolution: Supabase session → guest flag → signed out.
/// Guest data migrates on sign-in/up via [AuthRepository.adoptGuestData].
class AuthController extends Notifier<AuthState> {
  static const _guestKey = 'wv.guest_mode';
  static const _guestUserId = 'local-guest';

  StreamSubscription<sb.AuthState>? _sub;

  @override
  AuthState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    _listen();
    ref.onDispose(() => _sub?.cancel());

    final session = ref.read(authRepositoryProvider).currentSession;
    if (session != null) {
      return AuthState(
        mode: AuthMode.signedIn,
        userId: session.user.id,
        email: session.user.email,
      );
    }
    if (prefs.getBool(_guestKey) ?? false) {
      return const AuthState(mode: AuthMode.guest, userId: _guestUserId);
    }
    return const AuthState(mode: AuthMode.signedOut);
  }

  void _listen() {
    final repo = ref.read(authRepositoryProvider);
    _sub?.cancel();
    _sub = repo.onAuthStateChange.listen((event) async {
      if (!ref.mounted) return;
      switch (event.event) {
        case sb.AuthChangeEvent.signedIn:
        case sb.AuthChangeEvent.userUpdated:
          final s = event.session;
          if (s != null) {
            if (state.isGuest) {
              await repo.adoptGuestData(s.user.id);
            }
            await ref.read(sharedPreferencesProvider).setBool(_guestKey, false);
            state = AuthState(
              mode: AuthMode.signedIn,
              userId: s.user.id,
              email: s.user.email,
            );
          }
        case sb.AuthChangeEvent.signedOut:
          state = const AuthState(mode: AuthMode.signedOut);
        default:
          break;
      }
    });
  }

  /// Starts Google sign-in via native Google Play Services or Supabase OAuth.
  Future<String?> signInWithGoogle() async {
    final repo = ref.read(authRepositoryProvider);
    final res = await repo.signInWithGoogle();
    final failure = res.failureOrNull;
    if (failure != null) {
      if (failure.userMessage.contains('cancelled')) return null;
      return failure.userMessage;
    }

    final userId = res.valueOrNull!;
    if (userId == 'oauth-started') {
      // Browser OAuth redirect initiated
      return null;
    }

    if (state.isGuest) {
      await repo.adoptGuestData(userId);
    }
    await ref.read(sharedPreferencesProvider).setBool(_guestKey, false);

    final email = userId.contains('@') ? userId : null;
    if (ref.mounted) {
      state = AuthState(
        mode: AuthMode.signedIn,
        userId: userId,
        email: email,
      );
    }
    ref.read(analyticsServiceProvider).logEvent('auth_google_sign_in');
    return null;
  }

  /// Returns null on success, otherwise a user-safe error message.
  Future<String?> signIn(String email, String password) async {
    final repo = ref.read(authRepositoryProvider);
    final res = await repo.signIn(email: email, password: password);
    final failure = res.failureOrNull;
    if (failure != null) return failure.userMessage;

    final userId = res.valueOrNull!;
    if (state.isGuest) {
      await repo.adoptGuestData(userId);
    }
    await ref.read(sharedPreferencesProvider).setBool(_guestKey, false);
    if (ref.mounted) {
      state = AuthState(mode: AuthMode.signedIn, userId: userId, email: email);
    }
    ref.read(analyticsServiceProvider).logEvent('auth_sign_in');
    return null;
  }

  /// Returns null on success, otherwise a user-safe error message.
  Future<String?> signUp(String email, String password) async {
    final repo = ref.read(authRepositoryProvider);
    final res = await repo.signUp(email: email, password: password);
    final failure = res.failureOrNull;
    if (failure != null) return failure.userMessage;

    final userId = res.valueOrNull!;
    if (state.isGuest) {
      await repo.adoptGuestData(userId);
    }
    await ref.read(sharedPreferencesProvider).setBool(_guestKey, false);
    if (ref.mounted) {
      state = AuthState(mode: AuthMode.signedIn, userId: userId, email: email);
    }
    ref.read(analyticsServiceProvider).logEvent('auth_sign_up');
    return null;
  }

  Future<String?> sendPasswordReset(String email) async {
    final res = await ref.read(authRepositoryProvider).sendPasswordReset(email);
    final failure = res.failureOrNull;
    if (failure != null) return failure.userMessage;
    ref
        .read(analyticsServiceProvider)
        .logEvent('auth_password_reset_requested');
    return null;
  }

  Future<void> enterGuestMode() async {
    await ref.read(sharedPreferencesProvider).setBool(_guestKey, true);
    if (ref.mounted) {
      state = const AuthState(mode: AuthMode.guest, userId: _guestUserId);
    }
    ref.read(analyticsServiceProvider).logEvent('auth_guest_mode');
  }

  /// Sign-out policy (documented in PROJECT_PROGRESS): account users get a
  /// full local wipe — data lives server-side and re-syncs on next sign-in.
  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    await ref.read(sharedPreferencesProvider).setBool(_guestKey, false);
    await ref.read(authRepositoryProvider).wipeLocalData();
    if (ref.mounted) state = const AuthState(mode: AuthMode.signedOut);
    ref.read(analyticsServiceProvider).logEvent('auth_sign_out');
  }

  Future<String?> deleteAccount() async {
    final repo = ref.read(authRepositoryProvider);
    final res = await repo.deleteAccount();
    final failure = res.failureOrNull;
    if (failure != null) return failure.userMessage;
    await repo.wipeLocalData();
    await ref.read(sharedPreferencesProvider).setBool(_guestKey, false);
    if (ref.mounted) state = const AuthState(mode: AuthMode.signedOut);
    ref.read(analyticsServiceProvider).logEvent('auth_account_deleted');
    return null;
  }
}

/// Initialized in bootstrap and overridden into the ProviderScope.
final Provider<SharedPreferences> sharedPreferencesProvider =
    Provider<SharedPreferences>(
      (ref) => throw UnimplementedError(
        'sharedPreferencesProvider must be overridden before runApp.',
      ),
    );

final NotifierProvider<AuthController, AuthState> authControllerProvider =
    NotifierProvider<AuthController, AuthState>(AuthController.new);

/// Current effective user id ('local-guest' in guest mode), null when signed out.
final Provider<String?> currentUserIdProvider = Provider<String?>((ref) {
  final auth = ref.watch(authControllerProvider);
  return auth.isAuthenticated ? auth.userId : null;
});
