import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Android notification channel for warranty reminders (docs/07).
const String kExpiryChannelId = 'expiry_reminders';
const String kExpiryChannelName = 'Warranty expiry reminders';

/// Tap payload contract (docs/07): minimal JSON, never document contents.
/// { "type": "warranty_expiry", "product_id": "...", "dedupe_key": "..." }
typedef NotificationTapHandler = void Function(Map<String, dynamic> payload);

/// Local notification scheduling (docs/07 architecture: device-side
/// scheduling is the offline-capable layer; push is additive, never assumed).
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  NotificationTapHandler? _tapHandler;

  bool _initialized = false;
  bool get isInitialized => _initialized;

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      kExpiryChannelId,
      kExpiryChannelName,
      channelDescription: 'Reminders before your warranties expire',
      importance: Importance.high,
      priority: Priority.high,
      styleInformation: BigTextStyleInformation(''),
      category: AndroidNotificationCategory.reminder,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      categoryIdentifier: 'warranty_expiry',
    ),
  );

  Future<void> initialize({required NotificationTapHandler onTap}) async {
    if (_initialized) return;
    _tapHandler = onTap;

    try {
      await _configureTimeZone();

      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(),
        ),
        onDidReceiveNotificationResponse: _handleResponse,
      );

      // Create channels up front (Android 8+; idempotent).
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.createNotificationChannel(
        const AndroidNotificationChannel(
          kExpiryChannelId,
          kExpiryChannelName,
          description: 'Reminders before your warranties expire',
          importance: Importance.high,
        ),
      );

      _initialized = true;
    } catch (e) {
      // Platform channel unavailable (headless/test environments): reminders
      // fall back to the in-app Activity center, which is always
      // authoritative (docs/07).
      debugPrint('[notifications] init unavailable: $e');
    }
  }

  Future<void> _configureTimeZone() async {
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      try {
        tz.setLocalLocation(tz.getLocation(info.identifier));
      } on tz.LocationNotFoundException {
        // Fall back to the device's UTC offset for edge-case zone names.
        final offset = DateTime.now().timeZoneOffset;
        final sign = offset.isNegative ? '+' : '-';
        final hours = offset.inHours.abs();
        tz.setLocalLocation(tz.getLocation('Etc/GMT$sign$hours'));
      }
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('UTC'));
    }
  }

  /// Requests permission, returns true when granted (docs/07 permission
  /// strategy: ask in context, never nag after denial).
  Future<bool> requestPermission() async {
    if (!_initialized) return false;
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final granted = await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      return granted ?? false;
    }
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? false;
  }

  Future<bool> areNotificationsEnabled() async {
    if (!_initialized) return false;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final enabled = await android?.areNotificationsEnabled();
    return enabled ?? true;
  }

  /// Schedules one reminder occurrence. Idempotent per [id]: re-scheduling
  /// the same id replaces the pending request (duplicate prevention).
  Future<void> schedule({
    required int id,
    required String dedupeKey,
    required String productId,
    required String title,
    required String body,
    required DateTime fireAtLocal,
  }) async {
    if (!_initialized) return;
    final scheduled = tz.TZDateTime.from(fireAtLocal, tz.local);
    // docs/07: never schedule in the past.
    if (!scheduled.isAfter(tz.TZDateTime.now(tz.local))) return;

    final payload = jsonEncode({
      'type': 'warranty_expiry',
      'product_id': productId,
      'dedupe_key': dedupeKey,
    });

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: scheduled,
      notificationDetails: _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payload,
    );
  }

  /// Immediate test notification (docs/02.D "Receive a test notification").
  Future<void> showTestNotification() async {
    if (!_initialized) return;
    await _plugin.show(
      id: 999001,
      title: 'WarrantyVault test reminder',
      body: 'This is how expiry reminders will look. You are all set.',
      notificationDetails: _details,
      payload: jsonEncode({'type': 'test'}),
    );
  }

  Future<void> cancel(int id) async {
    if (!_initialized) return;
    await _plugin.cancel(id: id);
  }

  /// Cancels everything not in [keep] — safe because only this app owns the
  /// notification ids (all derived from our dedupe keys).
  Future<void> cancelExcept(Iterable<int> keep) async {
    final keepSet = keep.toSet();
    for (final pendingRequest in await pending()) {
      if (!keepSet.contains(pendingRequest.id)) {
        await cancel(pendingRequest.id);
      }
    }
  }

  Future<void> cancelAll() async {
    if (!_initialized) return;
    await _plugin.cancelAll();
  }

  Future<List<PendingNotificationRequest>> pending() async {
    if (!_initialized) return const [];
    return _plugin.pendingNotificationRequests();
  }

  void _handleResponse(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || _tapHandler == null) return;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map<String, dynamic>) {
        _tapHandler!(decoded);
      }
    } catch (_) {
      // Ignore malformed payloads; never crash on a notification tap.
    }
  }
}

/// Time-of-day minutes → next local occurrence (used by reminder planner).
DateTime nextOccurrenceAt(DateTime anchorDay, int minutesAfterMidnight) {
  final date = DateTime(anchorDay.year, anchorDay.month, anchorDay.day);
  return date.add(Duration(minutes: minutesAfterMidnight));
}
