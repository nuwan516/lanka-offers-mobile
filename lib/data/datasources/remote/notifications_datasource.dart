import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../domain/entities/push_notification.dart';

class NotificationsDataSource {
  NotificationsDataSource(this._prefs);

  final SharedPreferences _prefs;

  static const String _prodOffersUrl = 'https://api.lanka-offers.me';
  static const String _tokenKey = 'fcm_device_token';

  String get _base {
    const api = String.fromEnvironment('API_URL');
    if (api.isNotEmpty) return api;
    return _prodOffersUrl;
  }

  String? get storedToken => _prefs.getString(_tokenKey);

  Future<void> saveToken(String token) => _prefs.setString(_tokenKey, token);

  Future<List<PushNotificationItem>> fetchNotifications() async {
    try {
      final token = storedToken;
      final uri = Uri.parse('$_base/api/notifications');
      final response = await http
          .get(
            uri,
            headers: {
              if (token != null && token.isNotEmpty) 'X-Device-Token': token,
            },
          )
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return const [];
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final raw = body['items'] as List<dynamic>? ?? const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map(PushNotificationItem.fromJson)
          .where((n) => n.id.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> markRead(String id) async {
    final token = storedToken;
    if (token == null || token.isEmpty) return;
    try {
      final uri = Uri.parse('$_base/api/notifications/$id/read');
      await http
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'X-Device-Token': token,
            },
            body: jsonEncode({'token': token}),
          )
          .timeout(const Duration(seconds: 8));
    } catch (_) {}
  }

  Future<void> registerDevice({
    required String token,
    required List<String> topics,
    String? locale,
  }) async {
    await saveToken(token);
    final platform = Platform.isIOS ? 'ios' : 'android';
    try {
      final uri = Uri.parse('$_base/api/devices/register');
      await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'token': token,
              'platform': platform,
              'topics': topics,
              if (locale != null) 'locale': locale,
            }),
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {}
  }
}
