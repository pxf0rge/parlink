import 'dart:convert';
import 'dart:io';

import 'package:parlink_representatives/core/prefs/app_prefs.dart';

/// دریافت و مدیریت «پیشنهادهای مردمی» از بک‌اند پارلینک برای داشبورد نماینده.
abstract final class PopularSuggestionsApi {
  static const bool _inTest = bool.fromEnvironment('FLUTTER_TEST');
  static const String _override = String.fromEnvironment('API_BASE_URL');
  static const String _backendPath = '/parlink_backend';

  static String get _baseUrl {
    if (_override.isNotEmpty) return _override;
    return 'https://parlinkapp.ir$_backendPath';
  }

  /// فهرست پیشنهادها به‌همان ترتیب سرور (پرمخاطب‌ترین‌ها اول).
  static Future<List<Map<String, dynamic>>> fetchPopular() async {
    if (_inTest) return const [];

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 6);
    try {
      final uri = Uri.parse('$_baseUrl/api/suggestions/popular');
      final request = await client.getUrl(uri).timeout(
            const Duration(seconds: 6),
          );
      request.headers.set(
        HttpHeaders.acceptHeader,
        'application/json; charset=utf-8',
      );
      final token = await AppPrefs.accessToken();
      if (token != null && token.isNotEmpty) {
        request.headers.set(
          HttpHeaders.authorizationHeader,
          'Bearer $token',
        );
      }
      final response = await request.close().timeout(
            const Duration(seconds: 10),
          );
      if (response.statusCode != 200) return const [];

      final body = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return const [];
      final payload = decoded['data'] is Map
          ? Map<String, dynamic>.from(decoded['data'] as Map)
          : decoded;
      final list = payload['suggestions'];
      if (list is! List) return const [];
      return list
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(growable: false);
    } on Object {
      return const [];
    } finally {
      client.close(force: true);
    }
  }

  /// دریافت جزئیات پیشنهاد مشخص از سرور
  static Future<Map<String, dynamic>?> fetchById(int suggestionId) async {
    if (_inTest) return null;
    final prefsToken = await AppPrefs.accessToken();
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final uri = Uri.parse('$_baseUrl/api/suggestions/$suggestionId');
      final request = await client.getUrl(uri).timeout(const Duration(seconds: 6));
      request.headers.set(HttpHeaders.acceptHeader, 'application/json; charset=utf-8');
      if (prefsToken != null && prefsToken.isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $prefsToken');
      }
      final response = await request.close().timeout(const Duration(seconds: 10));
      if (response.statusCode >= 400) return null;
      final raw = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final data = decoded['data'] is Map
          ? Map<String, dynamic>.from(decoded['data'] as Map)
          : Map<String, dynamic>.from(decoded);
      final s = data['suggestion'];
      if (s is Map) return Map<String, dynamic>.from(s);
      return data;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// به‌روزرسانی وضعیت رسیدگی، ثبت پاسخ رسمی یا ثبت رویداد مسیر بررسی.
  static Future<Map<String, dynamic>?> reviewStatus({
    required int suggestionId,
    required String status,
    String? officialResponse,
    String? clarificationQuestion,
    Map<String, dynamic>? timelineEvent,
  }) async {
    if (_inTest) return null;
    final prefsToken = await AppPrefs.accessToken();
    if (prefsToken == null || prefsToken.isEmpty) return null;

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final uri = Uri.parse('$_baseUrl/api/suggestions/$suggestionId/review');
      final request = await client.postUrl(uri).timeout(
            const Duration(seconds: 8),
          );
      request.headers.set(
        HttpHeaders.acceptHeader,
        'application/json; charset=utf-8',
      );
      request.headers.set(
        HttpHeaders.contentTypeHeader,
        'application/json; charset=utf-8',
      );
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $prefsToken');

      final payload = <String, dynamic>{
        'status': status,
        if (officialResponse != null && officialResponse.isNotEmpty)
          'officialResponse': officialResponse,
        if (clarificationQuestion != null && clarificationQuestion.isNotEmpty)
          'clarificationQuestion': clarificationQuestion,
        if (timelineEvent != null)
          'timelineEvent': timelineEvent,
      };

      request.add(utf8.encode(jsonEncode(payload)));
      final response = await request.close().timeout(
            const Duration(seconds: 12),
          );
      final raw = await response.transform(utf8.decoder).join();
      if (response.statusCode >= 400) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final data = decoded['data'] is Map
          ? Map<String, dynamic>.from(decoded['data'] as Map)
          : Map<String, dynamic>.from(decoded);
      final suggestion = data['suggestion'];
      if (suggestion is Map) {
        return Map<String, dynamic>.from(suggestion);
      }
      return data;
    } on Object {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
