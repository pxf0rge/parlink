import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/network/api_client.dart';
import 'package:parlink/features/notifications/domain/app_notification_item.dart';

class NotificationsRepository {
  NotificationsRepository({ApiClient? apiClient})
      : _api = apiClient ?? AppServices.apiClient;

  final ApiClient _api;

  Future<({List<AppNotificationItem> items, int unreadCount})> fetchInbox() async {
    final data = await _api.get('/api/notifications');
    final list = data['notifications'];
    final items = list is List
        ? list
            .whereType<Map>()
            .map((e) => AppNotificationItem.fromJson(Map<String, dynamic>.from(e)))
            .toList(growable: false)
        : const <AppNotificationItem>[];
    final unread = (data['unreadCount'] as num?)?.toInt() ??
        items.where((n) => !n.read).length;
    return (items: items, unreadCount: unread);
  }

  Future<AppNotificationItem?> markRead(String id) async {
    final data = await _api.post('/api/notifications/$id/read');
    final raw = data['notification'];
    if (raw is! Map) return null;
    return AppNotificationItem.fromJson(Map<String, dynamic>.from(raw));
  }

  Future<List<AppNotificationItem>> markAllRead() async {
    final data = await _api.post('/api/notifications/read-all');
    final list = data['notifications'];
    if (list is! List) return const [];
    return list
        .whereType<Map>()
        .map((e) => AppNotificationItem.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false);
  }

  Future<Map<String, bool>> fetchSettings() async {
    final data = await _api.get('/api/app-settings');
    final raw = data['settings'];
    if (raw is! Map) {
      return {
        'notifyOnRequests': true,
        'notifyOnMessages': true,
        'notifyOnSessions': true,
        'notifyOnDigest': false,
      };
    }
    final j = Map<String, dynamic>.from(raw);
    return {
      'notifyOnRequests': j['notifyOnRequests'] == true,
      'notifyOnMessages': j['notifyOnMessages'] == true,
      'notifyOnSessions': j['notifyOnSessions'] == true,
      'notifyOnDigest': j['notifyOnDigest'] == true,
    };
  }

  Future<Map<String, bool>> updateSettings(Map<String, bool> patch) async {
    final data = await _api.patch('/api/app-settings', body: patch);
    final raw = data['settings'];
    if (raw is! Map) return patch;
    final j = Map<String, dynamic>.from(raw);
    return {
      'notifyOnRequests': j['notifyOnRequests'] == true,
      'notifyOnMessages': j['notifyOnMessages'] == true,
      'notifyOnSessions': j['notifyOnSessions'] == true,
      'notifyOnDigest': j['notifyOnDigest'] == true,
    };
  }
}
