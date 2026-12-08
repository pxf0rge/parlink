import 'dart:convert';
import 'dart:io';

import 'package:parlink_representatives_web/core/prefs/app_prefs.dart';
import 'package:parlink_representatives_web/domain/models/rep_field.dart';

/// API «ارتباط با مرکز پژوهش‌ها».
abstract final class ResearchFeedbackApi {
  static const bool _inTest = bool.fromEnvironment('FLUTTER_TEST');
  static const String _override = String.fromEnvironment('API_BASE_URL');
  static const String _backendPath = '/parlink_backend';

  static String get _baseUrl {
    if (_override.isNotEmpty) return _override;
    return 'https://parlinkapp.ir$_backendPath';
  }

  static Future<ResearchCenterFeedback?> create({
    required String kind,
    required String domainKey,
    required String subject,
    required String body,
  }) async {
    if (_inTest) return null;
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return null;

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final data = await _request(
        client,
        'POST',
        '/api/research-feedback',
        token: token,
        body: {
          'kind': kind,
          'domainKey': domainKey,
          'subject': subject,
          'body': body,
        },
      );
      final item = data['item'];
      if (item is! Map) return null;
      return _fromJson(Map<String, dynamic>.from(item));
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  static Future<List<ResearchCenterFeedback>> fetchMine() async {
    if (_inTest) return const [];
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return const [];

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final data = await _request(
        client,
        'GET',
        '/api/research-feedback/mine',
        token: token,
      );
      final items = data['items'];
      if (items is! List) return const [];
      return items
          .whereType<Map>()
          .map((e) => _fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false);
    } catch (_) {
      return const [];
    } finally {
      client.close(force: true);
    }
  }

  static ResearchCenterFeedback _fromJson(Map<String, dynamic> j) {
    return ResearchCenterFeedback(
      id: 'rcf-remote-${j['id']}',
      remoteId: j['id'] is int ? j['id'] as int : int.tryParse('${j['id']}'),
      kind: ResearchFeedbackKind.fromKey((j['kind'] ?? 'suggestion').toString()),
      domainKey: (j['domainKey'] ?? 'general').toString(),
      subject: (j['subject'] ?? '').toString(),
      body: (j['body'] ?? '').toString(),
      createdAtLabel: _shortDate((j['createdAt'] ?? '').toString()),
      statusLabel: (j['statusLabel'] ?? 'ثبت‌شده').toString(),
    );
  }

  static String _shortDate(String raw) {
    if (raw.isEmpty) return 'اکنون';
    // 2026-09-21 12:00:00 → keep readable
    return raw.length >= 16 ? raw.substring(0, 16) : raw;
  }

  static Future<Map<String, dynamic>> _request(
    HttpClient client,
    String method,
    String path, {
    required String token,
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    final request = method == 'POST'
        ? await client.postUrl(uri).timeout(const Duration(seconds: 6))
        : await client.getUrl(uri).timeout(const Duration(seconds: 6));
    request.headers.set(HttpHeaders.acceptHeader, 'application/json; charset=utf-8');
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    if (body != null) {
      request.headers.set(
        HttpHeaders.contentTypeHeader,
        'application/json; charset=utf-8',
      );
      request.add(utf8.encode(jsonEncode(body)));
    }
    final response = await request.close().timeout(const Duration(seconds: 12));
    final raw = await response.transform(utf8.decoder).join();
    if (response.statusCode >= 400) {
      throw StateError('HTTP ${response.statusCode}');
    }
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) throw StateError('bad json');
    final nested = decoded['data'];
    if (nested is Map<String, dynamic>) return nested;
    return decoded;
  }
}
