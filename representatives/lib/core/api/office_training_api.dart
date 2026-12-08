import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:parlink_representatives/core/api/api_config.dart';
import 'package:parlink_representatives/core/prefs/app_prefs.dart';
import 'package:parlink_representatives/domain/models/office_training.dart';

/// API آموزش مسئولان دفتر.
abstract final class OfficeTrainingApi {
  static String get _baseUrl => ApiConfig.baseUrl;

  static Future<_Client?> _client() async {
    if (ApiConfig.inTest) return null;
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return null;
    return _Client(token);
  }

  static Future<List<OfficeTrainingModule>> fetchAll({String? targetAudience}) async {
    final c = await _client();
    if (c == null) return const [];
    try {
      final query = targetAudience != null && targetAudience.isNotEmpty && targetAudience != 'all'
          ? '?target_audience=$targetAudience'
          : '';
      final data = await c.get('/api/office-trainings$query');
      final list = data['trainings'];
      if (list is! List) return const [];
      return list
          .whereType<Map>()
          .map((e) => fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false);
    } catch (_) {
      return const [];
    } finally {
      c.close();
    }
  }

  static Future<OfficeTrainingModule?> create({
    required String title,
    required String category,
    required String summary,
    required List<String> steps,
    required int durationMin,
    String targetAudience = 'both',
  }) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.post('/api/office-trainings', {
        'title': title,
        'category': category,
        'summary': summary,
        'steps': steps,
        'content': steps.where((s) => s.trim().isNotEmpty).join('\n'),
        'durationMin': durationMin < 1 ? 10 : durationMin,
        'target_audience': targetAudience,
      });
      final raw = data['training'];
      if (raw is! Map) return null;
      return fromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  static Future<OfficeTrainingModule?> complete(String id) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.post('/api/office-trainings/$id/complete', {});
      final raw = data['training'];
      if (raw is! Map) return null;
      return fromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  static OfficeTrainingModule fromJson(Map<String, dynamic> j) {
    final stepsRaw = j['steps'];
    List<String> steps;
    if (stepsRaw is List) {
      steps = stepsRaw.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList();
    } else {
      final content = (j['content'] ?? '').toString();
      steps = content
          .split(RegExp(r'\r\n|\r|\n'))
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList();
    }
    return OfficeTrainingModule(
      id: (j['id'] ?? '').toString(),
      title: (j['title'] ?? '').toString(),
      category: (j['category'] ?? 'عمومی').toString(),
      summary: (j['summary'] ?? '').toString(),
      steps: steps,
      durationMin: (j['durationMin'] as num?)?.toInt() ?? 15,
      authorLabel: (j['authorLabel'] ?? 'تیم پارلینک').toString(),
      completed: j['completed'] == true,
      targetAudience: (j['targetAudience'] ?? j['target_audience'] ?? 'both').toString(),
    );
  }
}

class _Client {
  _Client(this.token) : _http = http.Client();

  final String token;
  final http.Client _http;

  Future<Map<String, dynamic>> get(String path) async {
    final res = await _http.get(
      Uri.parse('${OfficeTrainingApi._baseUrl}$path'),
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
      Uri.parse('${OfficeTrainingApi._baseUrl}$path'),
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
