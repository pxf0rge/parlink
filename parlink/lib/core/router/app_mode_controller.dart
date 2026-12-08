import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// حالت‌های نمایش اپلیکیشن یکپارچه پارلینک:
/// - [citizen]: نمای پیش‌فرض شهروندان
/// - [representative]: میز کار و پنل نمایندگی
enum AppViewMode {
  citizen,
  representative,
}

/// کنترل‌کننده مرکزی برای جابجایی بین نمای شهروندی و پنل نمایندگان
/// در یک اپلیکیشن واحد.
class AppModeController extends ChangeNotifier {
  AppModeController._();

  static final AppModeController instance = AppModeController._();

  static const String _prefKey = 'parlink_app_view_mode';
  AppViewMode _mode = AppViewMode.citizen;
  bool _initialized = false;

  AppViewMode get mode => _mode;
  bool get isCitizen => _mode == AppViewMode.citizen;
  bool get isRepresentative => _mode == AppViewMode.representative;

  Future<void> initialize({AppViewMode? defaultMode}) async {
    if (_initialized) return;
    _initialized = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_prefKey);
      if (saved == 'representative') {
        _mode = AppViewMode.representative;
      } else if (saved == 'citizen') {
        _mode = AppViewMode.citizen;
      } else if (defaultMode != null) {
        _mode = defaultMode;
      }
    } catch (_) {
      if (defaultMode != null) _mode = defaultMode;
    }
    notifyListeners();
  }

  Future<void> switchToCitizen() async {
    if (_mode == AppViewMode.citizen) return;
    _mode = AppViewMode.citizen;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, 'citizen');
    } catch (_) {}
  }

  Future<void> switchToRepresentative() async {
    if (_mode == AppViewMode.representative) return;
    _mode = AppViewMode.representative;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, 'representative');
    } catch (_) {}
  }

  void toggleMode() {
    if (_mode == AppViewMode.citizen) {
      switchToRepresentative();
    } else {
      switchToCitizen();
    }
  }
}
