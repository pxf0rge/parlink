import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:parlink_representatives_web/core/api/api_config.dart';
import 'package:parlink_representatives_web/core/prefs/app_prefs.dart';
import 'package:parlink_representatives_web/domain/models/virtual_session.dart';
import 'package:parlink_representatives_web/domain/models/virtual_session_message.dart';
import 'package:parlink_representatives_web/domain/models/virtual_session_question.dart';

/// API جلسات مجازی یک‌به‌چند نماینده.
abstract final class VirtualSessionsApi {
  static String get _baseUrl => ApiConfig.baseUrl;

  static Future<_Client?> _client() async {
    if (ApiConfig.inTest) return null;
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return null;
    return _Client(token);
  }

  /// دریافت لیست جلسات متعلق به نماینده جاری.
  static Future<List<VirtualSession>> fetchRepSessions() async {
    final c = await _client();
    if (c == null) return const [];
    try {
      final data = await c.get('/api/virtual-sessions/rep');
      final list = data['sessions'];
      if (list is! List) return const [];
      return list
          .whereType<Map>()
          .map((e) => VirtualSession.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false);
    } catch (_) {
      return const [];
    } finally {
      c.close();
    }
  }

  /// دریافت جزئیات یک جلسه مشخص.
  static Future<VirtualSession?> fetchSession(int id) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.get('/api/virtual-sessions/$id');
      final raw = data['session'];
      if (raw is! Map) return null;
      return VirtualSession.fromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  /// زمان‌بندی و ثبت جلسه جدید.
  static Future<VirtualSession?> schedule({
    required String title,
    String? description,
    String? scheduledAt,
    int? maxParticipants,
  }) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final body = <String, dynamic>{
        'title': title,
        if (description != null && description.isNotEmpty) 'description': description,
        if (scheduledAt != null && scheduledAt.isNotEmpty) 'scheduledAt': scheduledAt,
        if (maxParticipants != null) 'maxParticipants': maxParticipants,
      };
      final data = await c.post('/api/virtual-sessions', body);
      final raw = data['session'];
      if (raw is! Map) return null;
      return VirtualSession.fromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  /// ویرایش اطلاعات جلسه زمان‌بندی‌شده.
  static Future<VirtualSession?> update(
    int id, {
    String? title,
    String? description,
    String? scheduledAt,
    int? maxParticipants,
  }) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final body = <String, dynamic>{
        if (title != null) 'title': title,
        if (description != null) 'description': description,
        if (scheduledAt != null) 'scheduledAt': scheduledAt,
        if (maxParticipants != null) 'maxParticipants': maxParticipants,
      };
      final data = await c.patch('/api/virtual-sessions/$id', body);
      final raw = data['session'];
      if (raw is! Map) return null;
      return VirtualSession.fromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  /// شروع پخش مستقیم جلسه.
  static Future<VirtualSession?> start(int id) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.post('/api/virtual-sessions/$id/start');
      final raw = data['session'];
      if (raw is! Map) return null;
      return VirtualSession.fromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  /// پایان دادن به جلسه در حال پخش.
  static Future<VirtualSession?> end(
    int id, {
    String? recordingUrl,
  }) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final body = <String, dynamic>{
        if (recordingUrl != null && recordingUrl.isNotEmpty) 'recordingUrl': recordingUrl,
      };
      final data = await c.post(
        '/api/virtual-sessions/$id/end',
        body.isNotEmpty ? body : null,
      );
      final raw = data['session'];
      if (raw is! Map) return null;
      return VirtualSession.fromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  /// لغو جلسه زمان‌بندی‌شده.
  static Future<VirtualSession?> cancel(int id) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.post('/api/virtual-sessions/$id/cancel');
      final raw = data['session'];
      if (raw is! Map) return null;
      return VirtualSession.fromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  /// عضویت در جلسه زنده و صدور توکن LiveKit (برای پخش نماینده).
  static Future<Map<String, dynamic>?> join(int id) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.post('/api/virtual-sessions/$id/join');
      return data;
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  /// خروج از جلسه.
  static Future<void> leave(int id) async {
    final c = await _client();
    if (c == null) return;
    try {
      await c.post('/api/virtual-sessions/$id/leave');
    } catch (_) {
    } finally {
      c.close();
    }
  }

  /// دریافت پیام‌های گفتگوی زنده جلسه.
  static Future<List<VirtualSessionMessage>> fetchMessages(
    int sessionId, {
    int limit = 50,
    int afterId = 0,
  }) async {
    final c = await _client();
    if (c == null) return const [];
    try {
      final data = await c.get('/api/virtual-sessions/$sessionId/messages?limit=$limit&afterId=$afterId');
      final raw = data['messages'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((m) => VirtualSessionMessage.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    } catch (_) {
      return const [];
    } finally {
      c.close();
    }
  }

  /// ارسال پیام جدید در گفتگوی زنده.
  static Future<VirtualSessionMessage?> sendMessage(int sessionId, String text) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.post('/api/virtual-sessions/$sessionId/messages', {'message': text});
      final raw = data['message'];
      if (raw is! Map) return null;
      return VirtualSessionMessage.fromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  /// دریافت پرسش‌های ثبت‌شده جلسه.
  static Future<List<VirtualSessionQuestion>> fetchQuestions(int sessionId) async {
    final c = await _client();
    if (c == null) return const [];
    try {
      final data = await c.get('/api/virtual-sessions/$sessionId/questions');
      final raw = data['questions'];
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((q) => VirtualSessionQuestion.fromJson(Map<String, dynamic>.from(q)))
          .toList();
    } catch (_) {
      return const [];
    } finally {
      c.close();
    }
  }

  /// ثبت پاسخ نماینده برای یک پرسش.
  static Future<bool> answerQuestion(int questionId, String answerText) async {
    final c = await _client();
    if (c == null) return false;
    try {
      final data = await c.post('/api/virtual-sessions/questions/$questionId/answer', {'answer': answerText});
      return data['answered'] == true;
    } catch (_) {
      return false;
    } finally {
      c.close();
    }
  }
}

class _Client {
  _Client(this.token) : _http = http.Client();

  final String token;
  final http.Client _http;

  Future<Map<String, dynamic>> get(String path) async {
    final res = await _http.get(
      Uri.parse('${VirtualSessionsApi._baseUrl}$path'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> post(
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    final res = await _http.post(
      Uri.parse('${VirtualSessionsApi._baseUrl}$path'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        if (body != null) 'Content-Type': 'application/json',
      },
      body: body != null ? jsonEncode(body) : null,
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> patch(
    String path,
    Map<String, dynamic> body,
  ) async {
    final res = await _http.patch(
      Uri.parse('${VirtualSessionsApi._baseUrl}$path'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> delete(String path) async {
    final res = await _http.delete(
      Uri.parse('${VirtualSessionsApi._baseUrl}$path'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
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
