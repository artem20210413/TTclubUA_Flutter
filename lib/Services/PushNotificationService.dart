import 'dart:convert';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../Storage/UserStorage.dart';
import '../api/routs/fcm.dart';
import '../pages/Nav/Mention/Profile.dart';

class PushNotificationService {
  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  static final PushNotificationService _instance = PushNotificationService._internal();
  factory PushNotificationService() => _instance;
  PushNotificationService._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  /// The app's MaterialApp navigator key, passed in from main().
  GlobalKey<NavigatorState>? _navigatorKey;

  /// Number of mounted [Nav] screens. Taps navigate only while the user is
  /// inside the app (Nav is on screen); a counter, not a bool, because a new
  /// Nav is mounted before the old one is disposed on route replacement.
  int _mountedNavCount = 0;

  /// Data of a tapped push that arrived before Nav was on screen (the app was
  /// launched from the notification and is still on onboarding/login).
  Map<String, dynamic>? _pendingTapData;

  Future<void> initialize({required GlobalKey<NavigatorState> navigatorKey}) async {
    _navigatorKey = navigatorKey;

    // 1. Твій запит дозволів
    NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    const AndroidInitializationSettings initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings initializationSettingsIOS = DarwinInitializationSettings();
    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );
    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      // Tap on a notification we showed ourselves while the app was open.
      onDidReceiveNotificationResponse: (NotificationResponse details) {
        _onTap(_decodePayload(details.payload));
      },
    );

    // The app was launched by tapping such a notification left in the tray.
    final launchDetails =
        await flutterLocalNotificationsPlugin.getNotificationAppLaunchDetails();
    if (launchDetails?.didNotificationLaunchApp ?? false) {
      _onTap(_decodePayload(launchDetails!.notificationResponse?.payload));
    }

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      if (kDebugMode) print('Користувач дозволив сповіщення');

      // 2. Слухачі повідомлень (те, що ми винесли з main)

      // Terminated state
      RemoteMessage? initialMessage = await _fcm.getInitialMessage();
      if (initialMessage != null) _onTap(initialMessage.data);

      // Foreground state
      // FirebaseMessaging.onMessage.listen(_handleMessage);
      FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
        final notification = message.notification;
        final data = message.data; // Дані, які прийшли без тексту (payload)

        if (notification != null) {
          await flutterLocalNotificationsPlugin.show(
            // Генеруємо унікальний ID, щоб повідомлення не перетирали одне одного
            notification.hashCode,
            notification.title,
            notification.body,
            NotificationDetails(
              android: AndroidNotificationDetails(
                'high_importance_channel', // ID каналу (має збігатися з налаштуваннями в Manifest)
                'Клубні сповіщення',        // Назва каналу в налаштуваннях телефону
                channelDescription: 'Сповіщення про розіграші та новини TT Club UA',
                importance: Importance.max,
                priority: Priority.high,
                icon: '@mipmap/ic_launcher', // Переконайся, що іконка вірна
              ),
              iOS: const DarwinNotificationDetails(
                presentAlert: true,
                presentBadge: true,
                presentSound: true,
              ),
            ),
            // Передаємо дані з пуша в локальне сповіщення, щоб обробити клік по ньому
            payload: jsonEncode(message.data),
          );

          // Твоя логіка оновлення UI (наприклад, лічильник замовлень або розіграшів)

        }
      });

      // Background state (клік по пушу)
      FirebaseMessaging.onMessageOpenedApp
          .listen((RemoteMessage message) => _onTap(message.data));

      // 3. Твоя логіка оновлення токена
      _fcm.onTokenRefresh.listen((newToken) async {
        await _sendTokenToBackend(newToken);
      });
    }
  }

  /// Called by Nav once it is on screen: a tap that launched the app is
  /// handled now, later taps navigate immediately.
  void onNavMounted() {
    _mountedNavCount++;
    final pending = _pendingTapData;
    _pendingTapData = null;
    if (pending != null) _openFromPush(pending);
  }

  void onNavDisposed() {
    if (_mountedNavCount > 0) _mountedNavCount--;
  }

  void _onTap(Map<String, dynamic>? data) {
    if (data == null) return;
    if (_mountedNavCount > 0) {
      _openFromPush(data);
    } else {
      _pendingTapData = data;
    }
  }

  // Типи — NotificationsPushType на бекенді.
  void _openFromPush(Map<String, dynamic> data) {
    if (kDebugMode) print('🔔 Клік по пушу: $data');
    final navigator = _navigatorKey?.currentState;
    if (navigator == null) return;

    switch (data['type']) {
      case 'fa_fa':
        // Профіль того, хто привітав. Без sender_id (старий бекенд) пуш
        // просто відкриває застосунок.
        final senderId = int.tryParse('${data['sender_id'] ?? ''}');
        if (senderId == null) return;
        navigator.push(
          MaterialPageRoute(
              builder: (_) => Profile(id: senderId, fromFaFa: true)),
        );
    }
  }

  Map<String, dynamic>? _decodePayload(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try {
      final decoded = jsonDecode(payload);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  // Твій метод отримання токена (викликаємо в main або після логіну)
  Future<void> syncToken() async {
    try {
      // On iOS, getToken() requires the APNS token to be set first; right
      // after requestPermission() it may not be ready yet, so poll for it
      // with a short timeout before asking Firebase for the FCM token.
      if (Platform.isIOS) {
        final apnsReady = await _waitForApnsToken();
        if (!apnsReady) {
          // Expected on the iOS Simulator, which never issues a real APNs
          // token — not an error, just skip syncing FCM for this session.
          if (kDebugMode) {
            print('ℹ️ APNS токен недоступний (ймовірно симулятор), синхронізацію FCM пропущено');
          }
          return;
        }
      }

      String? token = await _fcm.getToken();
      if (token != null) {
        await _sendTokenToBackend(token);
      }
    } catch (e) {
      if (kDebugMode) print('Помилка отримання FCM токена: $e');
    }
  }

  Future<bool> _waitForApnsToken({
    Duration timeout = const Duration(seconds: 10),
    Duration pollInterval = const Duration(milliseconds: 500),
  }) async {
    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      final apnsToken = await _fcm.getAPNSToken();
      if (apnsToken != null) return true;
      await Future.delayed(pollInterval);
    }
    return await _fcm.getAPNSToken() != null;
  }

  // Твій метод відправки на сервер
  Future<void> _sendTokenToBackend(String fcmToken) async {
    final authToken = await UserStorage.getToken();
    if (authToken == null) {
      if (kDebugMode) print('⚠️ Юзер не авторизований, токен не відправлено');
      return;
    }

    if (kDebugMode) print('🚀 Відправка FCM токена на сервер: $fcmToken');

    try {
      API_FCM_TOKEN_SEND(authToken, fcmToken);
      // Тут твій виклик API:
      // await UPDATE_FCM_TOKEN(authToken, token);
    } catch (e) {
      if (kDebugMode) print('❌ Не вдалося оновити токен на бекенді: $e');
    }
  }
}