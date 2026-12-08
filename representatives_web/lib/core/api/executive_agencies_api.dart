import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:parlink_representatives_web/core/api/api_config.dart';
import 'package:parlink_representatives_web/core/prefs/app_prefs.dart';
import 'package:parlink_representatives_web/core/utils/jalali.dart';
import 'package:parlink_representatives_web/domain/models/executive_agency.dart';

/// API دستگاه‌های اجرایی + مکاتبه.
abstract final class ExecutiveAgenciesApi {
  static String get _baseUrl => ApiConfig.baseUrl;

  static Future<_Client?> _client() async {
    if (ApiConfig.inTest) return null;
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return null;
    return _Client(token);
  }

  static Future<List<ExecutiveAgency>> fetchAll({String query = ''}) async {
    final c = await _client();
    if (c == null) return const [];
    try {
      final q = query.trim().isEmpty
          ? ''
          : '?q=${Uri.encodeQueryComponent(query.trim())}';
      final data = await c.get('/api/executive-agencies$q');
      final list = data['agencies'];
      if (list is! List) return const [];
      return list
          .whereType<Map>()
          .map((e) => agencyFromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false);
    } catch (_) {
      return const [];
    } finally {
      c.close();
    }
  }

  static Future<ExecutiveAgency?> fetchOne(String id) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.get('/api/executive-agencies/$id');
      final raw = data['agency'];
      if (raw is! Map) return null;
      return agencyFromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  static Future<ExecutiveAgency?> postMessage({
    required String agencyId,
    required String body,
  }) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.post('/api/executive-agencies/$agencyId/messages', {
        'body': body,
      });
      final agency = data['agency'];
      if (agency is Map) {
        return agencyFromJson(Map<String, dynamic>.from(agency));
      }
      return null;
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  static ExecutiveAgency agencyFromJson(Map<String, dynamic> j) {
    final messagesRaw = j['messages'];
    final messages = <AgencyChatMessage>[];
    if (messagesRaw is List) {
      for (final item in messagesRaw.whereType<Map>()) {
        final m = Map<String, dynamic>.from(item);
        messages.add(messageFromJson(m));
      }
    }
    return ExecutiveAgency(
      id: (j['id'] ?? '').toString(),
      name: (j['name'] ?? '').toString(),
      shortName: (j['shortName'] ?? '').toString(),
      category: (j['category'] ?? 'ministry').toString(),
      description: (j['description'] ?? '').toString(),
      phone: (j['phone'] ?? '').toString(),
      email: (j['email'] ?? '').toString(),
      website: (j['website'] ?? '').toString(),
      address: (j['address'] ?? '').toString(),
      province: (j['province'] ?? '').toString(),
      contactPerson: (j['contactPerson'] ?? '').toString(),
      messages: messages,
    );
  }

  static AgencyChatMessage messageFromJson(Map<String, dynamic> j) {
    final created = (j['createdAt'] ?? '').toString();
    return AgencyChatMessage(
      id: (j['id'] ?? '').toString(),
      body: (j['body'] ?? '').toString(),
      createdAtLabel: _formatCreated(created),
      fromMe: j['fromMe'] == true,
      senderName: (j['senderName'] ?? '').toString(),
    );
  }

  static String _formatCreated(String raw) {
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
      Uri.parse('${ExecutiveAgenciesApi._baseUrl}$path'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final res = await _http.post(
      Uri.parse('${ExecutiveAgenciesApi._baseUrl}$path'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );
    return _decode(res);
  }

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
