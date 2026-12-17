import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../data/datasources/remote/notifications_datasource.dart';
import '../../domain/repositories/user_repository.dart';
import '../../presentation/routes/app_router.dart';
import '../constants/banks.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // No-op background handler — keeps isolate alive for future analytics.
}

/// Privacy-first FCM: anonymous token + topics from local preferences.
class PushNotificationService {
  PushNotificationService(this._userRepository, this._notifications);

  final UserRepository _userRepository;
  final NotificationsDataSource _notifications;

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    try {
      await Firebase.initializeApp();
    } catch (e) {
      debugPrint('Firebase init skipped: $e');
      return;
    }

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings();
    await _local.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: (resp) {
        _handleDeepLink(resp.payload);
      },
    );

    if (Platform.isAndroid) {
      const channel = AndroidNotificationChannel(
        'lanka_offers_default',
        'Lanka Offers',
        description: 'Offer alerts and announcements',
        importance: Importance.high,
      );
      await _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(channel);
    }

    FirebaseMessaging.onMessage.listen(_showForeground);
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _handleDeepLink(message.data['deepLink']?.toString());
    });
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) {
      Future<void>.delayed(const Duration(milliseconds: 600), () {
        _handleDeepLink(initial.data['deepLink']?.toString());
      });
    }
    FirebaseMessaging.instance.onTokenRefresh.listen((newToken) async {
      if (newToken.isEmpty) return;
      final prefs = await _userRepository.getPreferences();
      if (!prefs.notificationsEnabled) return;
      final topics = topicsFromPrefs(
        banks: prefs.selectedBanks,
        categories: prefs.preferredCategories,
      );
      await _notifications.registerDevice(token: newToken, topics: topics);
    });
    _initialized = true;

    final prefs = await _userRepository.getPreferences();
    if (prefs.notificationsEnabled) {
      await requestPermissionAndRegister();
    }
  }

  String _bankCode(String nameOrCode) {
    final raw = nameOrCode.trim().toLowerCase();
    for (final bank in CanonicalBanks.all) {
      if (bank.code == raw ||
          bank.name.toLowerCase() == raw ||
          bank.short.toLowerCase() == raw) {
        return bank.code;
      }
    }
    return raw.replaceAll(RegExp(r'[^a-z0-9]+'), '_');
  }

  List<String> topicsFromPrefs({
    required List<String> banks,
    required List<String> categories,
  }) {
    final topics = <String>{'audience_all'};
    for (final b in banks) {
      final code = _bankCode(b);
      if (code.isNotEmpty) topics.add('bank_$code');
    }
    for (final c in categories) {
      final slug =
          c
              .trim()
              .toLowerCase()
              .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
              .replaceAll(RegExp(r'^_|_$'), '');
      if (slug.isNotEmpty) topics.add('category_$slug');
    }
    return topics.toList();
  }

  Future<void> requestPermissionAndRegister() async {
    final messaging = FirebaseMessaging.instance;
    final settings = await messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    if (settings.authorizationStatus == AuthorizationStatus.denied) return;

    final token = await messaging.getToken();
    if (token == null || token.isEmpty) return;

    final prefs = await _userRepository.getPreferences();
    final topics = topicsFromPrefs(
      banks: prefs.selectedBanks,
      categories: prefs.preferredCategories,
    );

    for (final topic in topics) {
      try {
        await messaging.subscribeToTopic(topic);
      } catch (_) {}
    }

    await _notifications.registerDevice(token: token, topics: topics);
  }

  void _handleDeepLink(String? rawLink) {
    final link = rawLink?.trim();
    if (link == null || link.isEmpty) return;
    final offerMatch = RegExp(
      r'^/offers?/([^/?#]+)',
      caseSensitive: false,
    ).firstMatch(link);
    if (offerMatch != null) {
      final id = offerMatch.group(1)!;
      goRouter.push('/offer/$id');
      return;
    }
    if (link.startsWith('/')) {
      goRouter.go(link);
    }
  }

  Future<void> _showForeground(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    await _local.show(
      notification.hashCode,
      notification.title,
      notification.body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'lanka_offers_default',
          'Lanka Offers',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: message.data['deepLink']?.toString(),
    );
  }
}
