import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:parlink_representatives_web/core/api/api_config.dart';
import 'package:parlink_representatives_web/core/prefs/app_prefs.dart';
import 'package:parlink_representatives_web/core/utils/jalali.dart';
import 'package:parlink_representatives_web/domain/enums.dart';
import 'package:parlink_representatives_web/domain/models/citizen_request.dart';
import 'package:parlink_representatives_web/domain/models/citizens.dart';

/// API پرونده‌های درخواست مردمی دفتر (`/api/office-cases`).
abstract final class OfficeCasesApi {
  static String get _baseUrl => ApiConfig.baseUrl;

  static Future<_Client?> _client() async {
    if (ApiConfig.inTest) return null;
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return null;
    return _Client(token);
  }

  static Future<List<CitizenRequest>> fetchInbox() async {
    final c = await _client();
    if (c == null) return const [];
    try {
      final data = await c.get('/api/office-cases/inbox');
      final list = data['cases'];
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

  static Future<CitizenRequest?> setStatus({
    required String id,
    required RequestStatus status,
  }) async {
    return _mutate('/api/office-cases/$id/status', {
      'status': status.name,
    });
  }

  static Future<CitizenRequest?> respond({
    required String id,
    required String text,
  }) async {
    return _mutate('/api/office-cases/$id/respond', {'text': text});
  }

  static Future<CitizenRequest?> addNote({
    required String id,
    required String text,
  }) async {
    return _mutate('/api/office-cases/$id/note', {'text': text});
  }

  static Future<CitizenRequest?> refer({
    required String id,
    required String organization,
  }) async {
    return _mutate('/api/office-cases/$id/refer', {
      'organization': organization,
    });
  }

  static Future<CitizenRequest?> _mutate(
    String path,
    Map<String, dynamic> body,
  ) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.post(path, body);
      final raw = data['case'];
      if (raw is! Map) return null;
      return fromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  static CitizenRequest fromJson(Map<String, dynamic> j) {
    final createdRaw = (j['createdAt'] ?? '').toString();
    final createdLabel = (j['createdAtLabel'] ?? '').toString();
    final dateLabel = createdLabel.isNotEmpty
        ? createdLabel
        : _formatCreated(createdRaw);
    final phone = (j['citizenPhone'] ?? '').toString();
    return CitizenRequest(
      id: (j['id'] ?? '').toString(),
      citizen: Citizen(
        id: (j['citizenUserId'] ?? j['id'] ?? '').toString(),
        fullName: (j['citizenName'] ?? 'شهروند').toString(),
        city: (j['citizenCity'] ?? '').toString(),
        phoneMasked: phone.isEmpty ? '' : phone,
      ),
      title: (j['title'] ?? '').toString(),
      description: (j['description'] ?? '').toString(),
      category: (j['category'] ?? 'عمومی').toString(),
      dateLabel: dateLabel,
      timeAgo: dateLabel,
      status: _status((j['status'] ?? 'pending').toString()),
      location: (j['location'] ?? '').toString(),
      referredTo: (j['referredTo'] ?? '').toString(),
      responses: _responses(j['responses']),
      notes: _notes(j['notes']),
      timeline: _timeline(j['timeline']),
    );
  }

  static RequestStatus _status(String key) => switch (key) {
        'reviewing' => RequestStatus.reviewing,
        'following' => RequestStatus.following,
        'responded' => RequestStatus.responded,
        'closed' => RequestStatus.closed,
        _ => RequestStatus.pending,
      };

  static List<ResponseEntry> _responses(Object? raw) {
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) {
      final m = Map<String, dynamic>.from(e);
      final at = (m['dateLabel'] ?? m['at'] ?? '').toString();
      return ResponseEntry(
        text: (m['text'] ?? '').toString(),
        dateLabel: at.isEmpty ? _formatCreated((m['at'] ?? '').toString()) : at,
        author: (m['author'] ?? 'دفتر نماینده').toString(),
      );
    }).toList(growable: false);
  }

  static List<NoteEntry> _notes(Object? raw) {
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) {
      final m = Map<String, dynamic>.from(e);
      final at = (m['dateLabel'] ?? m['at'] ?? '').toString();
      return NoteEntry(
        text: (m['text'] ?? '').toString(),
        dateLabel: at.isEmpty ? _formatCreated((m['at'] ?? '').toString()) : at,
      );
    }).toList(growable: false);
  }

  static List<TimelineEvent> _timeline(Object? raw) {
    if (raw is! List) return const [];
    return raw.whereType<Map>().map((e) {
      final m = Map<String, dynamic>.from(e);
      final at = (m['dateLabel'] ?? m['at'] ?? '').toString();
      return TimelineEvent(
        title: (m['title'] ?? '').toString(),
        dateLabel: at.isEmpty ? _formatCreated((m['at'] ?? '').toString()) : at,
        description: (m['description'] ?? '').toString(),
        kind: _timelineKind((m['kind'] ?? 'status').toString()),
      );
    }).toList(growable: false);
  }

  static TimelineKind _timelineKind(String key) => switch (key) {
        'note' => TimelineKind.note,
        'response' => TimelineKind.response,
        'referral' => TimelineKind.referral,
        'created' => TimelineKind.created,
        _ => TimelineKind.status,
      };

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
      Uri.parse('${OfficeCasesApi._baseUrl}$path'),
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
      Uri.parse('${OfficeCasesApi._baseUrl}$path'),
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
