import 'package:flutter/foundation.dart';

/// آدرس بک‌اند — پروداکشن پیش‌فرض؛ لوکال فقط به‌عنوان نامزد پشتیبان.
///
/// اولویت:
///  1. `--dart-define=API_BASE_URL=...`
///  2. https://parlinkapp.ir/parlink_backend
///  3. آخرین آدرس موفق ذخیره‌شده (اگر لوکال نباشد)
///  4. نامزدهای LAN / شبیه‌ساز برای توسعه
abstract final class ApiConfig {
  static const String _override = String.fromEnvironment('API_BASE_URL');
  static const String _lanHost = String.fromEnvironment(
    'API_LAN_HOST',
    defaultValue: '192.168.1.104',
  );
  static const String _backendPath = '/parlink_backend';

  /// آدرس رسمی سرور پارلینک.
  static const String productionBaseUrl =
      'https://parlinkapp.ir$_backendPath';

  static String? _resolved;

  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    if (_resolved != null && _resolved!.isNotEmpty) return _resolved!;
    return productionBaseUrl;
  }

  static bool isLocalDevUrl(String url) {
    final u = url.toLowerCase();
    return u.contains('127.0.0.1') ||
        u.contains('localhost') ||
        u.contains('10.0.2.2') ||
        u.contains('192.168.') ||
        u.contains('10.77.');
  }

  /// نامزدهای اتصال برای کشف خودکار روی گوشی/شبیه‌ساز/وب.
  static List<String> connectionCandidates({String? preferred}) {
    final list = <String>[];
    void add(String url) {
      final trimmed = url.trim().replaceAll(RegExp(r'/+$'), '');
      if (trimmed.isEmpty || list.contains(trimmed)) return;
      list.add(trimmed);
    }

    if (_override.isNotEmpty) add(_override);
    add(productionBaseUrl);
    if (preferred != null &&
        preferred.isNotEmpty &&
        !isLocalDevUrl(preferred)) {
      add(preferred);
    }
    if (_resolved != null && !isLocalDevUrl(_resolved!)) {
      add(_resolved!);
    }

    if (kIsWeb) {
      add('http://127.0.0.1$_backendPath');
      add('http://$_lanHost$_backendPath');
    } else if (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS) {
      add('http://$_lanHost$_backendPath');
      add('http://10.0.2.2$_backendPath');
      add('http://127.0.0.1:8080$_backendPath');
    } else {
      add('http://127.0.0.1$_backendPath');
      add('http://$_lanHost$_backendPath');
    }
    return list;
  }

  static void setResolvedBaseUrl(String url) {
    _resolved = url.trim().replaceAll(RegExp(r'/+$'), '');
  }

  static void clearResolvedBaseUrl() {
    _resolved = null;
  }

  static const Duration connectTimeout = Duration(seconds: 8);
  static const Duration receiveTimeout = Duration(seconds: 30);
}
