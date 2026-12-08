import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:parlink_representatives_web/core/api/api_config.dart';
import 'package:parlink_representatives_web/core/prefs/app_prefs.dart';

/// مدیریت آرا و مواضع صفحه عمومی.
abstract final class RepVotesApi {
  static String get _baseUrl => ApiConfig.baseUrl;

  static Future<_Client?> _client() async {
    if (ApiConfig.inTest) return null;
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return null;
    return _Client(token);
  }

  static Future<List<RepVoteItem>> list({String? type, String? query}) async {
    final c = await _client();
    if (c == null) return const [];
    try {
      final params = <String, String>{
        if (type != null && type.isNotEmpty) 'type': type,
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      };
      final qs = params.entries
          .map(
            (e) =>
                '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}',
          )
          .join('&');
      final data = await c.get(
        '/api/rep-space/votes-stances${qs.isEmpty ? '' : '?$qs'}',
      );
      final items = data['items'];
      if (items is! List) return const [];
      return items
          .whereType<Map>()
          .map((e) => RepVoteItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return const [];
    } finally {
      c.close();
    }
  }

  static Future<RepVoteItem?> create({
    required String title,
    required String entryType,
    String? body,
    String? voteResult,
    String? stageLabel,
    String? sourceLabel,
    String? actionLabel,
  }) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.post('/api/rep-space/votes-stances', {
        'title': title,
        'entryType': entryType,
        if (body != null && body.trim().isNotEmpty) 'body': body.trim(),
        if (voteResult != null) 'voteResult': voteResult,
        if (stageLabel != null && stageLabel.trim().isNotEmpty)
          'stageLabel': stageLabel.trim(),
        if (sourceLabel != null && sourceLabel.trim().isNotEmpty)
          'sourceLabel': sourceLabel.trim(),
        if (actionLabel != null && actionLabel.trim().isNotEmpty)
          'actionLabel': actionLabel.trim(),
      });
      final item = data['item'];
      if (item is! Map) return null;
      return RepVoteItem.fromJson(Map<String, dynamic>.from(item));
    } on RepVotesApiException {
      rethrow;
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  static Future<bool> delete(int id) async {
    final c = await _client();
    if (c == null) return false;
    try {
      await c.delete('/api/rep-space/votes-stances/$id');
      return true;
    } catch (_) {
      return false;
    } finally {
      c.close();
    }
  }

  static Future<bool> updatePublicProfile({
    String? publicIntro,
    String? officeHours,
    String? commissionLabel,
    List<String>? interestTags,
  }) async {
    final c = await _client();
    if (c == null) return false;
    try {
      final body = <String, dynamic>{};
      if (publicIntro != null) body['publicIntro'] = publicIntro;
      if (officeHours != null) body['officeHours'] = officeHours;
      if (commissionLabel != null) body['commissionLabel'] = commissionLabel;
      if (interestTags != null) body['interestTags'] = interestTags;
      if (body.isEmpty) return false;
      await c.put('/api/rep-space/field', body);
      return true;
    } catch (_) {
      return false;
    } finally {
      c.close();
    }
  }
}

class RepVoteItem {
  const RepVoteItem({
    required this.id,
    required this.entryType,
    required this.title,
    this.body,
    this.voteResult,
    this.sourceLabel,
  });

  final int id;
  final String entryType;
  final String title;
  final String? body;
  final String? voteResult;
  final String? sourceLabel;

  factory RepVoteItem.fromJson(Map<String, dynamic> j) => RepVoteItem(
    id: (j['id'] as num?)?.toInt() ?? 0,
    entryType: (j['entryType'] ?? 'vote').toString(),
    title: (j['title'] ?? '').toString(),
    body: j['body']?.toString(),
    voteResult: j['voteResult']?.toString(),
    sourceLabel: j['sourceLabel']?.toString(),
  );
}

class RepVotesApiException implements Exception {
  RepVotesApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class _Client {
  _Client(this.token) : _http = http.Client();
  final String token;
  final http.Client _http;

  Map<String, String> get _headers => {
    'Authorization': 'Bearer $token',
    'Accept': 'application/json; charset=utf-8',
    'Content-Type': 'application/json; charset=utf-8',
  };

  Future<Map<String, dynamic>> get(String path) async {
    final res = await _http
        .get(Uri.parse('${RepVotesApi._baseUrl}$path'), headers: _headers)
        .timeout(const Duration(seconds: 30));
    return _decode(res);
  }

  Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final res = await _http
        .post(
          Uri.parse('${RepVotesApi._baseUrl}$path'),
          headers: _headers,
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 30));
    return _decode(res);
  }

  Future<Map<String, dynamic>> put(
    String path,
    Map<String, dynamic> body,
  ) async {
    final res = await _http
        .put(
          Uri.parse('${RepVotesApi._baseUrl}$path'),
          headers: _headers,
          body: jsonEncode(body),
        )
        .timeout(const Duration(seconds: 30));
    return _decode(res);
  }

  Future<Map<String, dynamic>> delete(String path) async {
    final res = await _http
        .delete(Uri.parse('${RepVotesApi._baseUrl}$path'), headers: _headers)
        .timeout(const Duration(seconds: 30));
    return _decode(res);
  }

  Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> decoded = {};
    try {
      final d = jsonDecode(response.body);
      if (d is Map<String, dynamic>) decoded = d;
    } catch (_) {}
    if (response.statusCode >= 400 || decoded['success'] == false) {
      final err = decoded['error'];
      final msg = err is Map
          ? (err['message'] ?? err['code'] ?? 'خطا').toString()
          : (decoded['message'] ?? 'خطا').toString();
      throw RepVotesApiException(msg);
    }
    final data = decoded['data'];
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return decoded;
  }

  void close() => _http.close();
}
