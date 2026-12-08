import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:parlink/features/community/data/community_mock_data.dart';
import 'package:parlink/features/community/data/community_repository.dart';
import 'package:parlink/features/community/domain/community_models.dart';

/// مخزن «پیشنهادهای مردمی».
///
/// در اجرای واقعی (`remoteEnabled = true`) فقط پیشنهادهای منتشرشده‌ی واقعی سرور
/// همراه با کش محلی آفلاین نمایش داده می‌شوند. در نبود شبکه، آخرین نسخه کش‌شده سرور
/// بارگذاری شده و هرگز داده‌های ساختگی/ماک نمایش داده نمی‌شوند.
class CommunityStore extends ChangeNotifier {
  CommunityStore._();

  static final CommunityStore instance = CommunityStore._();

  static const String _cacheKey = 'parlink_cached_community_suggestions';

  /// همگام‌سازی با بک‌اند در اجرای واقعی فعال می‌شود (از main() برنامه).
  static bool remoteEnabled = false;

  List<CommunitySuggestion> _suggestions = [];
  bool _seeded = false;
  bool _loading = false;
  bool _loadedOnce = false;
  String? _error;

  bool get isLoading => _loading;
  bool get hasLoadedOnce => _loadedOnce;
  String? get error => _error;

  void ensureSeeded() {
    if (_seeded) return;
    _seeded = true;
    if (remoteEnabled) {
      _suggestions = [];
      // ۱. بارگذاری فوری از کش آفلاین دیسک (در صورت وجود داده قبلی سرور)
      _loadFromCache().then((_) {
        // ۲. همگام‌سازی بی‌درنگ با سرور در پس‌زمینه
        unawaited(syncFromServer());
      });
    } else {
      _suggestions = List.of(CommunityMockData.suggestions());
      _loadedOnce = true;
    }
  }

  Future<void> _loadFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(_cacheKey);
      if (jsonStr != null && jsonStr.isNotEmpty && _suggestions.isEmpty) {
        final decoded = jsonDecode(jsonStr);
        if (decoded is List) {
          _suggestions = decoded
              .whereType<Map<String, dynamic>>()
              .map(CommunitySuggestion.fromJson)
              .toList();
          _loadedOnce = true;
          notifyListeners();
        }
      }
    } catch (_) {
      // کش در دسترس نیست
    }
  }

  Future<void> _saveToCache(List<CommunitySuggestion> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = items.map((e) => e.toJson()).toList();
      await prefs.setString(_cacheKey, jsonEncode(list));
    } catch (_) {
      // خطا در ذخیره کش
    }
  }

  void resetDemo() {
    _seeded = false;
    _loading = false;
    _loadedOnce = false;
    _error = null;
    _suggestions = [];
    ensureSeeded();
    notifyListeners();
  }

  /// پیشنهادها — پرمخاطب‌ترین‌ها در بالا.
  List<CommunitySuggestion> get suggestions {
    ensureSeeded();
    final list = List<CommunitySuggestion>.of(_suggestions)
      ..sort((a, b) => b.supportCount.compareTo(a.supportCount));
    return list;
  }

  int get totalSupportCount {
    ensureSeeded();
    return _suggestions.fold(0, (sum, s) => sum + s.supportCount);
  }

  CommunitySuggestion? byId(String id) {
    ensureSeeded();
    for (final s in _suggestions) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// بارگذاری/تازه‌سازی از سرور — در صورت موفقیت، کش محلی ذخیره می‌شود.
  Future<void> syncFromServer() async {
    if (!remoteEnabled) return;
    if (_loading) return;

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final remote = await CommunityRepository().fetchSuggestions();
      _suggestions = List.of(remote);
      _loadedOnce = true;
      _error = null;
      unawaited(_saveToCache(_suggestions));
    } catch (_) {
      _error = 'بارگذاری پیشنهادها ناموفق بود (حالت آفلاین).';
      // اگر هنوز از کش لود نشده، تلاش مجدد برای خواندن کش
      if (_suggestions.isEmpty) {
        await _loadFromCache();
      }
      _loadedOnce = true;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// حمایت/لغو حمایت — هر شهروند یک‌بار؛ لمس دوباره حمایت را برمی‌دارد.
  void toggleSupport(String id) {
    ensureSeeded();
    final index = _suggestions.indexWhere((s) => s.id == id);
    if (index == -1) return;
    final current = _suggestions[index];
    final supported = !current.supportedByMe;
    _suggestions[index] = current.copyWith(
      supportCount: current.supportCount + (supported ? 1 : -1),
      supportedByMe: supported,
    );
    notifyListeners();
    unawaited(_saveToCache(_suggestions));
    final remoteId = _suggestions[index].remoteId;
    if (remoteId != null) {
      unawaited(_pushSupport(remoteId, supported));
    }
  }

  void support(String id) {
    ensureSeeded();
    final index = _suggestions.indexWhere((s) => s.id == id);
    if (index == -1) return;
    final current = _suggestions[index];
    if (current.supportedByMe) return;
    _suggestions[index] = current.copyWith(
      supportCount: current.supportCount + 1,
      supportedByMe: true,
    );
    notifyListeners();
    unawaited(_saveToCache(_suggestions));
    final remoteId = _suggestions[index].remoteId;
    if (remoteId != null) {
      unawaited(_pushSupport(remoteId, true));
    }
  }

  void removeSupport(String id) {
    ensureSeeded();
    final index = _suggestions.indexWhere((s) => s.id == id);
    if (index == -1) return;
    final current = _suggestions[index];
    if (!current.supportedByMe) return;
    _suggestions[index] = current.copyWith(
      supportCount: current.supportCount - 1,
      supportedByMe: false,
    );
    notifyListeners();
    unawaited(_saveToCache(_suggestions));
    final remoteId = _suggestions[index].remoteId;
    if (remoteId != null) {
      unawaited(_pushSupport(remoteId, false));
    }
  }

  Future<void> _pushSupport(int remoteId, bool supported) async {
    try {
      final repo = CommunityRepository();
      final result = supported
          ? await repo.support(remoteId)
          : await repo.unsupport(remoteId);
      _applyServerCount(remoteId, result.supportCount, result.supportedByMe);
    } catch (_) {
      // آفلاین — تغییر محلی باقی می‌ماند.
    }
  }

  void _applyServerCount(int remoteId, int count, bool supported) {
    final index = _suggestions.indexWhere((s) => s.remoteId == remoteId);
    if (index == -1) return;
    _suggestions[index] = _suggestions[index].copyWith(
      supportCount: count,
      supportedByMe: supported,
    );
    notifyListeners();
    unawaited(_saveToCache(_suggestions));
  }

  /// جزئیات کامل یک پیشنهاد (از جمله حامیان) از سرور.
  Future<void> refreshDetail(String id) async {
    if (!remoteEnabled) return;
    final current = byId(id);
    final remoteId = current?.remoteId;
    if (remoteId == null) return;
    try {
      final detail = await CommunityRepository().fetchSuggestion(remoteId);
      final index = _suggestions.indexWhere((s) => s.id == id);
      if (index == -1) {
        _suggestions.insert(0, detail);
      } else {
        _suggestions[index] = detail.copyWith(
          supportedByMe: detail.supportedByMe || current!.supportedByMe,
        );
      }
      notifyListeners();
      unawaited(_saveToCache(_suggestions));
    } on Object {
      // جزئیات اختیاری است؛ فهرست کافی است.
    }
  }
}
