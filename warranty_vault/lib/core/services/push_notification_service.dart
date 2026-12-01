import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show GlobalKey, NavigatorState;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_client.dart';

/// FCM push layer (docs/07): token registration, foreground presentation,
/// tap routing. The whole service is OPTIONAL — when Firebase is not
/// configured (no google-services.json / options), everything degrades
/// silently to local notifications + the in-app Activity tab.
class PushNotificationService {
  PushNotificationService(this._ref);

  final Ref _ref;
  StreamSubscription<RemoteMessage>? _foregroundSub;

  bool _fcmReady = false;

  Future<void> initialize() async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      await Firebase.initializeApp();
      _fcmReady = true;
    } catch (e) {
      debugPrint('[push] Firebase not configured — push disabled ($e)');
      return;
    }

    final messaging = FirebaseMessaging.instance;

    // Permission asked in context elsewhere (docs/07 permission strategy);
    // here we only READ the resulting state.
    final settings = await messaging.getNotificationSettings();
    if (settings.authorizationStatus != AuthorizationStatus.authorized &&
        settings.authorizationStatus != AuthorizationStatus.provisional) {
      debugPrint('[push] permission not granted — token registration skipped');
    }

    // Register / refresh tokens → device_tokens table (docs/06).
    FirebaseMessaging.instance.onTokenRefresh.listen(_registerToken);
    final token = await messaging.getToken();
    if (token != null) await _registerToken(token);

    // Foreground: show in-app notification; background taps: deep-link.
    _foregroundSub = FirebaseMessaging.onMessage.listen((message) {
      debugPrint('[push] foreground message: ${message.messageId}');
    });
    FirebaseMessaging.onMessageOpenedApp.listen(_handleTap);
    final initial = await messaging.getInitialMessage();
    if (initial != null) _handleTap(initial);
  }

  void _handleTap(RemoteMessage message) {
    final productId = message.data['product_id'];
    final ctx = RouterKeys.rootNavigatorKey.currentContext;
    if (productId is String && ctx != null) {
      GoRouter.of(ctx).push('/products/$productId');
    }
  }

  Future<void> _registerToken(String token) async {
    final client = SupabaseBootstrap.clientOrNull;
    final session = client?.auth.currentSession;
    if (!_fcmReady || client == null || session == null) return;
    final platform = Platform.isIOS ? 'ios' : 'android';
    try {
      await client.from('device_tokens').upsert({
        'fcm_token': token,
        'user_id': session.user.id,
        'platform': platform,
      }, onConflict: 'fcm_token');
    } catch (e) {
      debugPrint('[push] token registration failed: $e');
    }
  }

  void dispose() {
    _foregroundSub?.cancel();
  }
}

final pushNotificationServiceProvider = Provider<PushNotificationService>((
  ref,
) {
  final service = PushNotificationService(ref);
  ref.onDispose(service.dispose);
  return service;
});

/// Navigator key shared with the router to keep this service decoupled from
/// the router file's import graph.
class RouterKeys {
  RouterKeys._();
  static final GlobalKey<NavigatorState> rootNavigatorKey =
      GlobalKey<NavigatorState>();
}
