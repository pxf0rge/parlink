import 'package:flutter/foundation.dart';
import 'package:parlink/features/notifications/data/notifications_repository.dart';
import 'package:parlink/features/notifications/domain/app_notification_item.dart';

/// کش اعلان‌های شهروند برای نشان خوانده‌نشده در خانه.
class NotificationsStore extends ChangeNotifier {
  NotificationsStore._();
  static final NotificationsStore instance = NotificationsStore._();

  final NotificationsRepository _repo = NotificationsRepository();

  List<AppNotificationItem> _items = const [];
  int _unreadCount = 0;
  bool _loading = false;
  bool _loaded = false;
  Map<String, bool> _settings = {
    'notifyOnRequests': true,
    'notifyOnMessages': true,
    'notifyOnSessions': true,
    'notifyOnDigest': false,
  };

  List<AppNotificationItem> get items => List.unmodifiable(_items);
  int get unreadCount => _unreadCount;
  bool get loading => _loading;
  bool get loaded => _loaded;
  Map<String, bool> get settings => Map.unmodifiable(_settings);
  bool get notifyOnRequests => _settings['notifyOnRequests'] ?? true;
  bool get notifyOnMessages => _settings['notifyOnMessages'] ?? true;

  Future<void> refresh({bool quiet = false}) async {
    if (_loading) return;
    if (!quiet) {
      _loading = true;
      notifyListeners();
    }
    try {
      final result = await _repo.fetchInbox();
      _items = result.items;
      _unreadCount = result.unreadCount;
      _loaded = true;
    } catch (_) {
      // شبکه قطع — لیست قبلی می‌ماند
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> ensureLoaded() async {
    if (_loaded || _loading) return;
    await refresh();
  }

  Future<void> markRead(String id) async {
    final idx = _items.indexWhere((n) => n.id == id);
    if (idx >= 0 && !_items[idx].read) {
      _items = [
        for (var i = 0; i < _items.length; i++)
          if (i == idx) _items[i].copyWith(read: true) else _items[i],
      ];
      _unreadCount = (_unreadCount - 1).clamp(0, 9999);
      notifyListeners();
    }
    try {
      final remote = await _repo.markRead(id);
      if (remote != null) {
        final i = _items.indexWhere((n) => n.id == id);
        if (i >= 0) {
          _items = [
            for (var j = 0; j < _items.length; j++)
              if (j == i) remote else _items[j],
          ];
          _unreadCount = _items.where((n) => !n.read).length;
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  Future<void> markAllRead() async {
    _items = [for (final n in _items) n.copyWith(read: true)];
    _unreadCount = 0;
    notifyListeners();
    try {
      final remote = await _repo.markAllRead();
      _items = remote;
      _unreadCount = 0;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> loadSettings() async {
    try {
      _settings = await _repo.fetchSettings();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setSetting(String key, bool value) async {
    _settings = {..._settings, key: value};
    notifyListeners();
    try {
      _settings = await _repo.updateSettings({key: value});
      notifyListeners();
    } catch (_) {}
  }
}
