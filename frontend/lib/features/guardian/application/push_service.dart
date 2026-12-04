import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/session.dart';
import '../../../core/network/api_client.dart';
import '../../auth/application/auth_controller.dart';
import '../data/guardian_api.dart';

/// Where a tapped guardian notification leads (API.md §15).
String routeForPush(String? type) =>
    type == 'guardian_alert' ? '/guardian/alerts' : '/guardian';

final _local = FlutterLocalNotificationsPlugin();

const _channel = AndroidNotificationDetails(
  'guardian',
  'Pendamping',
  channelDescription: 'Peringatan dan permintaan dari Mode Pendamping',
  importance: Importance.high,
  priority: Priority.high,
  icon: 'ic_notification',
);

Future<void> _initLocal(void Function(String route)? open) => _local.initialize(
  settings: const InitializationSettings(
    android: AndroidInitializationSettings('ic_notification'),
  ),
  onDidReceiveNotificationResponse: open == null
      ? null
      : (r) => open(routeForPush(r.payload)),
);

/// The server sends data messages (title/body in data) so the app decides
/// what to show and where a tap goes.
Future<void> _show(RemoteMessage m) => _local.show(
  id: m.hashCode,
  title: m.data['title'] as String?,
  body: m.data['body'] as String?,
  notificationDetails: const NotificationDetails(android: _channel),
  payload: m.data['type'] as String?,
);

/// Runs in its own isolate while the app is closed or in the background.
@pragma('vm:entry-point')
Future<void> firebaseBackgroundMessage(RemoteMessage m) async {
  await Firebase.initializeApp();
  await _initLocal(null);
  await _show(m);
}

/// FCM for guardian notifications (PRD F-14, API.md §15). Without the
/// Firebase config (google-services.json) Firebase does not start and the
/// polling fallback keeps working.
class PushService {
  PushService(this._ref);

  final Ref _ref;
  bool _started = false;

  Future<void> start({required void Function(String route) open}) async {
    if (_started) return;
    _started = true;
    try {
      await Firebase.initializeApp();
    } catch (e) {
      debugPrint('push off (no Firebase config): $e');
      return;
    }
    await _initLocal(open);
    // A tap on a notification that started the app.
    final launch = await _local.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      open(routeForPush(launch!.notificationResponse?.payload));
    }

    FirebaseMessaging.onBackgroundMessage(firebaseBackgroundMessage);
    FirebaseMessaging.onMessage.listen((m) {
      _show(m);
      _ref.invalidate(guardianOverviewProvider); // badge and cards at once
    });
    // shortcut: registration tokens (deprecated in firebase_messaging 17 for
    // register()/onRegistered, which give an installation id). The server's
    // HTTP v1 send (API.md §15) targets tokens; switch both sides together.
    // ignore: deprecated_member_use
    FirebaseMessaging.instance.onTokenRefresh.listen(_register);
    // Register whenever someone signs in (the server unlinks it on logout).
    _ref.listen(authProvider, (prev, next) {
      if (next.value != null && prev?.value?.id != next.value!.id) {
        unawaited(_registerCurrent());
      }
    }, fireImmediately: true);
  }

  Future<void> _registerCurrent() async {
    // Android 13+: ask only once someone uses an account, not at first launch.
    await FirebaseMessaging.instance.requestPermission();
    // ignore: deprecated_member_use
    final token = await FirebaseMessaging.instance.getToken();
    if (token != null) await _register(token);
  }

  Future<void> _register(String token) async {
    final deviceId = _ref.read(sessionProvider).deviceId;
    if (deviceId == null || _ref.read(authProvider).value == null) return;
    try {
      await _ref
          .read(dioProvider)
          .put(
            '/devices/fcm-token',
            data: {'device_id': deviceId, 'fcm_token': token},
          );
    } catch (e) {
      debugPrint('fcm token not registered: $e'); // retried on next start
    }
  }
}

final pushServiceProvider = Provider<PushService>(PushService.new);
