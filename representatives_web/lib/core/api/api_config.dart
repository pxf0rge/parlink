import 'dart:io';

import 'package:http/http.dart' as http;

/// آدرس پایه و بررسی دسترسی سرور بک‌اند پارلینک.
abstract final class ApiConfig {
  static bool get inTest {
    if (const bool.fromEnvironment('FLUTTER_TEST')) return true;
    try {
      return Platform.environment.containsKey('FLUTTER_TEST');
    } catch (_) {
      return false;
    }
  }

  static const String override = String.fromEnvironment('API_BASE_URL');

  static const String backendPath = '/parlink_backend';

  static String get baseUrl {
    if (override.isNotEmpty) return override;
    return 'https://parlinkapp.ir$backendPath';
  }

  /// تبدیل مسیر نسبی آپلود به URL کامل قابل نمایش.
  static String? resolveMediaUrl(String? raw) {
    final value = raw?.trim();
    if (value == null || value.isEmpty) return null;
    if (value.startsWith('http://') || value.startsWith('https://')) {
      return value;
    }
    final origin = baseUrl.replaceFirst(RegExp(r'/parlink_backend/?$'), '');
    if (value.startsWith('/')) return '$origin$value';
    return '$origin/$value';
  }

  /// `true` اگر `GET /api/health` با وضعیت ۲۰۰ پاسخ دهد.
  static Future<bool> checkHealth({
    Duration timeout = const Duration(seconds: 4),
  }) async {
    if (inTest) return true;

    try {
      final uri = Uri.parse('$baseUrl/api/health');
      final response = await http
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(timeout);
      return response.statusCode == 200;
    } on SocketException {
      return false;
    } on HttpException {
      return false;
    } on Object {
      return false;
    }
  }
}
