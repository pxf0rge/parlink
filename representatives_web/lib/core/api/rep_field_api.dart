import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:parlink_representatives_web/core/api/api_config.dart';
import 'package:parlink_representatives_web/core/prefs/app_prefs.dart';
import 'package:parlink_representatives_web/domain/models/rep_field.dart';

/// API حوزه تخصصی نماینده + گزارش/خبر همان حوزه.
abstract final class RepFieldApi {
  static Future<_Client?> _client() async {
    if (ApiConfig.inTest) return null;
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return null;
    return _Client(token);
  }

  static Future<RepFieldSnapshot?> fetchMyField() async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.get('/api/rep-space/field');
      final field = data['field'];
      if (field is! Map) return null;
      return RepFieldSnapshot.fromJson(Map<String, dynamic>.from(field));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  static Future<RepFieldSnapshot?> setField({required String domainKey}) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.put('/api/rep-space/field', {'domainKey': domainKey});
      final field = data['field'];
      if (field is! Map) return null;
      return RepFieldSnapshot.fromJson(Map<String, dynamic>.from(field));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }
}

class RepFieldSnapshot {
  const RepFieldSnapshot({
    required this.domainKey,
    required this.reports,
    required this.news,
    this.domainId,
    this.domainLabel,
  });

  final int? domainId;
  final String? domainKey;
  final String? domainLabel;
  final List<ResearchReport> reports;
  final List<FieldNewsItem> news;

  factory RepFieldSnapshot.fromJson(Map<String, dynamic> j) {
    final reportsRaw = j['reports'];
    final newsRaw = j['news'];
    return RepFieldSnapshot(
      domainId: j['domainId'] is num ? (j['domainId'] as num).toInt() : null,
      domainKey: (j['domainKey'] ?? '').toString().trim().isEmpty
          ? null
          : (j['domainKey'] ?? '').toString().trim(),
      domainLabel: (j['domainLabel'] ?? '').toString().trim().isEmpty
          ? null
          : (j['domainLabel'] ?? '').toString().trim(),
      reports: reportsRaw is List
          ? reportsRaw
              .whereType<Map>()
              .map((e) => ResearchReport(
                    id: 'rr-${e['id']}',
                    title: (e['title'] ?? '').toString(),
                    summary: (e['summary'] ?? '').toString(),
                    documentLabel:
                        (e['documentLabel'] ?? e['document_label'] ?? 'گزارش')
                            .toString(),
                    dateLabel: (e['dateLabel'] ?? e['published_at'] ?? '')
                        .toString(),
                  ))
              .toList()
          : const [],
      news: newsRaw is List
          ? newsRaw
              .whereType<Map>()
              .map((e) => FieldNewsItem(
                    id: 'fn-${e['id']}',
                    title: (e['title'] ?? '').toString(),
                    summary: (e['summary'] ?? '').toString(),
                    sourceName:
                        (e['sourceName'] ?? e['source_name'] ?? 'خبر').toString(),
                    timeLabel:
                        (e['timeLabel'] ?? e['published_at'] ?? '').toString(),
                  ))
              .toList()
          : const [],
    );
  }
}

class _Client {
  _Client(this.token)
      : _http = http.Client();

  final String token;
  final http.Client _http;

  void close() => _http.close();

  Future<Map<String, dynamic>> get(String path) => _request('GET', path);

  Future<Map<String, dynamic>> put(String path, Map<String, dynamic> body) =>
      _request('PUT', path, body: body);

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    final headers = {
      'Accept': 'application/json; charset=utf-8',
      'Authorization': 'Bearer $token',
      if (body != null) 'Content-Type': 'application/json; charset=utf-8',
    };
    final response = switch (method) {
      'PUT' => await _http
          .put(uri, headers: headers, body: jsonEncode(body))
          .timeout(const Duration(seconds: 10)),
      _ => await _http
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 10)),
    };
    if (response.statusCode >= 400) {
      throw StateError('HTTP ${response.statusCode}');
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map) throw StateError('bad json');
    final map = Map<String, dynamic>.from(decoded);
    final nested = map['data'];
    if (nested is Map) return Map<String, dynamic>.from(nested);
    return map;
  }
}
