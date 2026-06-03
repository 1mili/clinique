import 'dart:async';
import 'dart:io' show Platform;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auth_service.dart';

class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService _instance = PushNotificationService._();
  factory PushNotificationService() => _instance;

  final _localNotifications = FlutterLocalNotificationsPlugin();
  final _supabase = Supabase.instance.client;
  final _auth = AuthService();

  bool _initialized = false;
  FirebaseMessaging? _messaging;
  String? _currentToken;
  StreamSubscription? _tokenSub;
  StreamSubscription? _foregroundSub;
  StreamSubscription? _openedSub;

  void Function(String type, String? refId)? onNotificationTap;

  Future<void> init() async {
    if (_initialized) return;
    try {
      await Firebase.initializeApp();
      _messaging = FirebaseMessaging.instance;
    } catch (e) {
      return;
    }

    // Handle background messages (required for mobile)
    FirebaseMessaging.onBackgroundMessage(_backgroundHandler);

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    await _localNotifications.initialize(
      const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
      onDidReceiveNotificationResponse: _onLocalNotificationTap,
    );

    await _requestPermission();
    await _registerToken();
    _tokenSub = _messaging!.onTokenRefresh.listen((_) => _registerToken());

    _foregroundSub = FirebaseMessaging.onMessage.listen(_showLocalNotification);

    _openedSub = FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _handleNotificationTap(message.data);
    });

    final initialMessage = await _messaging!.getInitialMessage();
    if (initialMessage != null) {
      _handleNotificationTap(initialMessage.data);
    }

    _initialized = true;
  }

  @pragma('vm:entry-point')
  static Future<void> _backgroundHandler(RemoteMessage message) async {
    // Background messages are handled by the OS notification tray.
    // The service worker (web) or system tray (mobile) shows them automatically.
    // No action needed here — the notification is already displayed by FCM.
  }

  Future<void> _requestPermission() async {
    if (Platform.isAndroid) {
      final android = _localNotifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestNotificationsPermission();
    }
    final ios = _messaging;
    if (ios != null) {
      await ios.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
    }
  }

  Future<void> _registerToken() async {
    try {
      final m = _messaging;
      if (m == null) return;
      final token = await m.getToken();
      if (token == null || token == _currentToken) return;
      _currentToken = token;

      final user = _auth.currentUser;
      if (user == null) return;

      String platform;
      if (Platform.isAndroid) {
        platform = 'android';
      } else if (Platform.isIOS) {
        platform = 'ios';
      } else {
        platform = 'web';
      }

      final existing = await _supabase
          .from('device_tokens')
          .select('id')
          .eq('user_id', user.id)
          .eq('token', token)
          .maybeSingle();

      if (existing != null) return;

      await _supabase.from('device_tokens').upsert({
        'user_id': user.id,
        'token': token,
        'platform': platform,
      }, onConflict: 'token');
    } catch (_) {}
  }

  Future<void> unregisterAll() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return;
      await _supabase
          .from('device_tokens')
          .delete()
          .eq('user_id', user.id);
      _currentToken = null;
    } catch (_) {}
  }

  void dispose() {
    _tokenSub?.cancel();
    _foregroundSub?.cancel();
    _openedSub?.cancel();
    _initialized = false;
  }

  void _showLocalNotification(RemoteMessage message) {
    final title = message.notification?.title ?? message.data['title'] ?? '';
    final body = message.notification?.body ?? message.data['body'] ?? '';
    if (title.isEmpty) return;

    const androidDetails = AndroidNotificationDetails(
      'clinique_chat_default',
      'Clinique Chat',
      channelDescription: 'Chat and appointment notifications',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
    );
    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: '${message.data['type']}|${message.data['ref_id'] ?? ''}',
    );
  }

  void _onLocalNotificationTap(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || !payload.contains('|')) return;
    final parts = payload.split('|');
    if (parts.length >= 2) {
      _navigate(parts[0], parts[1].isNotEmpty ? parts[1] : null);
    }
  }

  void _handleNotificationTap(Map<String, dynamic> data) {
    final type = data['type'] as String?;
    final refId = data['ref_id'] as String?;
    if (type != null) {
      _navigate(type, refId);
    }
  }

  void _navigate(String type, String? refId) {
    onNotificationTap?.call(type, refId);
  }
}
