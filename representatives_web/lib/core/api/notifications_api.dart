import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:parlink_representatives_web/core/api/api_config.dart';
import 'package:parlink_representatives_web/core/prefs/app_prefs.dart';
import 'package:parlink_representatives_web/core/utils/jalali.dart';
import 'package:parlink_representatives_web/domain/enums.dart';
import 'package:parlink_representatives_web/domain/models/app_notification.dart';

/// API اعلان‌ها + تنظیمات اعلان/حریم.
abstract final class NotificationsApi {
  static String get _baseUrl => ApiConfig.baseUrl;

  static Future<_Client?> _client() async {
    if (ApiConfig.inTest) return null;
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return null;
    return _Client(token);
  }

  static Future<({List<AppNotification> items, int unreadCount})> fetchInbox() async {
    final c = await _client();
    if (c == null) {
      return (items: const <AppNotification>[], unreadCount: 0);
    }
    try {
      final data = await c.get('/api/notifications');
      final list = data['notifications'];
      final items = list is List
          ? list
              .whereType<Map>()
              .map((e) => fromJson(Map<String, dynamic>.from(e)))
              .toList(growable: false)
          : const <AppNotification>[];
      final unread = (data['unreadCount'] as num?)?.toInt() ??
          items.where((n) => !n.read).length;
      return (items: items, unreadCount: unread);
    } catch (_) {
      return (items: const <AppNotification>[], unreadCount: 0);
    } finally {
      c.close();
    }
  }

  static Future<AppNotification?> markRead(String id) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.post('/api/notifications/$id/read', {});
      final raw = data['notification'];
      if (raw is! Map) return null;
      return fromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  static Future<List<AppNotification>?> markAllRead() async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.post('/api/notifications/read-all', {});
      final list = data['notifications'];
      if (list is! List) return const [];
      return list
          .whereType<Map>()
          .map((e) => fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false);
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  static Future<Map<String, bool>?> fetchSettings() async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.get('/api/app-settings');
      final raw = data['settings'];
      if (raw is! Map) return null;
      return _settingsMap(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  static Future<Map<String, bool>?> updateSettings(
    Map<String, bool> patch,
  ) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.patch('/api/app-settings', patch);
      final raw = data['settings'];
      if (raw is! Map) return null;
      return _settingsMap(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  static AppNotification fromJson(Map<String, dynamic> j) {
    final created = (j['createdAt'] ?? '').toString();
    final timeLabel = (j['timeLabel'] ?? '').toString();
    return AppNotification(
      id: (j['id'] ?? '').toString(),
      category: _category((j['category'] ?? 'system').toString()),
      title: (j['title'] ?? '').toString(),
      body: (j['body'] ?? '').toString(),
      timeLabel: timeLabel.isNotEmpty ? timeLabel : _formatTime(created),
      read: j['read'] == true,
      refKind: (j['refKind'] ?? '').toString(),
      refId: (j['refId'] ?? '').toString(),
    );
  }

  static Map<String, bool> _settingsMap(Map<String, dynamic> j) => {
        'notifyOnRequests': j['notifyOnRequests'] == true,
        'notifyOnMessages': j['notifyOnMessages'] == true,
        'notifyOnSessions': j['notifyOnSessions'] == true,
        'notifyOnDigest': j['notifyOnDigest'] == true,
        'privateMode': j['privateMode'] == true,
      };

  static NotificationCategory _category(String key) => switch (key) {
        'citizens' => NotificationCategory.citizens,
        'messages' => NotificationCategory.messages,
        'sessions' => NotificationCategory.sessions,
        'activities' => NotificationCategory.activities,
        _ => NotificationCategory.system,
      };

  static String _formatTime(String raw) {
    if (raw.isEmpty) return '';
    final dt = DateTime.tryParse(raw.replaceFirst(' ', 'T'));
    if (dt == null) return raw;
    return JalaliDates.formatDateTime(dt.toLocal());
  }
}

class _Client {
  _Client(this.token) : _http = http.Client();

  final String token;
  final http.Client _http;

  Future<Map<String, dynamic>> get(String path) async {
    final res = await _http.get(
      Uri.parse('${NotificationsApi._baseUrl}$path'),
      headers: _headers(),
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final res = await _http.post(
      Uri.parse('${NotificationsApi._baseUrl}$path'),
      headers: _headers(json: true),
      body: jsonEncode(body),
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> patch(
    String path,
    Map<String, dynamic> body,
  ) async {
    final res = await _http.patch(
      Uri.parse('${NotificationsApi._baseUrl}$path'),
      headers: _headers(json: true),
      body: jsonEncode(body),
    );
    return _decode(res);
  }

  Map<String, String> _headers({bool json = false}) => {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        if (json) 'Content-Type': 'application/json',
      };

  Map<String, dynamic> _decode(http.Response res) {
    final decoded = jsonDecode(res.body);
    if (decoded is! Map<String, dynamic>) {
      throw StateError('bad response');
    }
    if (res.statusCode >= 400 || decoded['success'] == false) {
      throw StateError((decoded['message'] ?? 'error').toString());
    }
    return decoded;
  }

  void close() => _http.close();
}
