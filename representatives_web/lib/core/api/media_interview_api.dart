import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:parlink_representatives_web/core/api/api_config.dart';
import 'package:parlink_representatives_web/core/prefs/app_prefs.dart';
import 'package:parlink_representatives_web/core/utils/jalali.dart';
import 'package:parlink_representatives_web/domain/models/media_interview.dart';

/// API صندوق مصاحبه رسانه‌ها با نماینده.
abstract final class MediaInterviewApi {
  static String get _baseUrl => ApiConfig.baseUrl;

  static Future<_Client?> _client() async {
    if (ApiConfig.inTest) return null;
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return null;
    return _Client(token);
  }

  static Future<List<MediaInterviewIncoming>> fetchInbox() async {
    final c = await _client();
    if (c == null) return const [];
    try {
      final data = await c.get('/api/media-interviews/inbox');
      final list = data['requests'];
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

  static Future<MediaInterviewIncoming?> review({
    required String id,
    required String status,
    String? note,
    String? appointmentLabel,
  }) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final body = <String, dynamic>{'status': status};
      if (note != null && note.isNotEmpty) body['note'] = note;
      if (appointmentLabel != null && appointmentLabel.isNotEmpty) {
        body['appointmentLabel'] = appointmentLabel;
      }
      final data = await c.post('/api/media-interviews/$id/review', body);
      final raw = data['request'];
      if (raw is! Map) return null;
      return fromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  static MediaInterviewIncoming fromJson(Map<String, dynamic> j) {
    final createdRaw = (j['createdAt'] ?? '').toString();
    final createdLabel = (j['createdAtLabel'] ?? '').toString();
    return MediaInterviewIncoming(
      id: (j['id'] ?? '').toString(),
      mediaName: (j['mediaName'] ?? 'رسانه').toString(),
      mediaTypeLabel: (j['mediaTypeLabel'] ?? j['mediaType'] ?? 'رسانه').toString(),
      kind: _kind((j['interviewType'] ?? 'in_person').toString()),
      subject: (j['subject'] ?? '').toString(),
      status: _status((j['status'] ?? 'pending').toString()),
      createdAtLabel: createdLabel.isNotEmpty
          ? createdLabel
          : _formatCreated(createdRaw),
      questions: (j['questions'] ?? '').toString(),
      preferredLabel: (j['preferredLabel'] ?? '').toString(),
      appointmentLabel: (j['appointmentLabel'] ?? '').toString(),
      note: (j['note'] ?? j['repNote'] ?? '').toString(),
    );
  }

  static MediaInterviewKind _kind(String key) => switch (key) {
        'phone' => MediaInterviewKind.phone,
        'online' => MediaInterviewKind.online,
        'written' => MediaInterviewKind.written,
        _ => MediaInterviewKind.inPerson,
      };

  static MediaInterviewState _status(String key) => switch (key) {
        'approved' => MediaInterviewState.approved,
        'scheduled' => MediaInterviewState.scheduled,
        'rejected' => MediaInterviewState.rejected,
        'published' => MediaInterviewState.published,
        _ => MediaInterviewState.pending,
      };

  static String _formatCreated(String raw) {
    if (raw.isEmpty) return '';
    final dt = DateTime.tryParse(raw.replaceFirst(' ', 'T'));
    if (dt == null) return raw;
    return JalaliDates.formatDate(dt.toLocal());
  }
}

class _Client {
  _Client(this.token) : _http = http.Client();

  final String token;
  final http.Client _http;

  Future<Map<String, dynamic>> get(String path) async {
    final res = await _http.get(
      Uri.parse('${MediaInterviewApi._baseUrl}$path'),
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
      Uri.parse('${MediaInterviewApi._baseUrl}$path'),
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
