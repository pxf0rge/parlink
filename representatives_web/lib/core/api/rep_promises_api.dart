import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:parlink_representatives_web/core/api/api_config.dart';
import 'package:parlink_representatives_web/core/prefs/app_prefs.dart';
import 'package:parlink_representatives_web/domain/enums.dart';
import 'package:parlink_representatives_web/domain/models/promise.dart';

/// API وعده‌ها و تعهدات نماینده.
abstract final class RepPromisesApi {
  static String get _baseUrl => ApiConfig.baseUrl;

  static Future<_Client?> _client() async {
    if (ApiConfig.inTest) return null;
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return null;
    return _Client(token);
  }

  static Future<List<Promise>> fetchAll() async {
    final c = await _client();
    if (c == null) return const [];
    try {
      final data = await c.get('/api/rep-promises');
      final list = data['promises'];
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

  static Future<Promise?> create({
    required String title,
    required String description,
    String category = 'عمومی',
    String madeDateLabel = '',
    String dueDateLabel = '',
    int progress = 0,
  }) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.post('/api/rep-promises', {
        'title': title,
        'description': description,
        'category': category,
        if (madeDateLabel.isNotEmpty) 'madeDateLabel': madeDateLabel,
        if (dueDateLabel.isNotEmpty) 'dueDateLabel': dueDateLabel,
        'progress': progress,
      });
      final raw = data['promise'];
      if (raw is! Map) return null;
      return fromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  static Future<Promise?> addProgress({
    required String id,
    required String title,
    required String description,
    required int progress,
  }) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.post('/api/rep-promises/$id/progress', {
        'title': title,
        'description': description,
        'progress': progress,
      });
      final raw = data['promise'];
      if (raw is! Map) return null;
      return fromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  static Promise fromJson(Map<String, dynamic> j) {
    final updatesRaw = j['updates'];
    final updates = <ProgressUpdate>[];
    if (updatesRaw is List) {
      for (final item in updatesRaw.whereType<Map>()) {
        final m = Map<String, dynamic>.from(item);
        updates.add(
          ProgressUpdate(
            title: (m['title'] ?? '').toString(),
            description: (m['description'] ?? '').toString(),
            dateLabel: (m['dateLabel'] ?? m['at'] ?? '').toString(),
            progressAfter: (m['progressAfter'] as num?)?.toInt() ?? 0,
          ),
        );
      }
    }
    final relatedRaw = j['related'];
    final related = relatedRaw is List
        ? relatedRaw.map((e) => e.toString()).toList(growable: false)
        : const <String>[];

    return Promise(
      id: (j['id'] ?? '').toString(),
      title: (j['title'] ?? '').toString(),
      description: (j['description'] ?? '').toString(),
      category: (j['category'] ?? 'عمومی').toString(),
      madeDateLabel: (j['madeDateLabel'] ?? '').toString(),
      dueDateLabel: (j['dueDateLabel'] ?? '').toString(),
      progress: (j['progress'] as num?)?.toInt() ?? 0,
      status: _status((j['status'] ?? 'planned').toString()),
      updates: updates,
      related: related,
    );
  }

  static PromiseStatus _status(String key) => switch (key) {
        'inProgress' => PromiseStatus.inProgress,
        'delayed' => PromiseStatus.delayed,
        'done' => PromiseStatus.done,
        _ => PromiseStatus.planned,
      };
}

class _Client {
  _Client(this.token) : _http = http.Client();

  final String token;
  final http.Client _http;

  Future<Map<String, dynamic>> get(String path) async {
    final res = await _http.get(
      Uri.parse('${RepPromisesApi._baseUrl}$path'),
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
      Uri.parse('${RepPromisesApi._baseUrl}$path'),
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
