import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:parlink_representatives/core/api/api_config.dart';
import 'package:parlink_representatives/core/prefs/app_prefs.dart';
import 'package:parlink_representatives/domain/models/citizens.dart';
import 'package:parlink_representatives/domain/models/message.dart';
import 'package:parlink_representatives/domain/models/rep_contact_request.dart';

/// API درخواست ارتباط شهروندان + گفتگو با دفتر.
abstract final class OfficeCitizenApi {
  static String get _baseUrl => ApiConfig.baseUrl;

  static Future<_AuthClient?> _client() async {
    if (ApiConfig.inTest) return null;
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return null;
    return _AuthClient(token);
  }

  static Future<List<RepContactRequest>> fetchContactInbox() async {
    final c = await _client();
    if (c == null) return const [];
    try {
      final data = await c.get('/api/contact-requests/inbox');
      final list = data['requests'] as List<dynamic>? ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(_contactFromJson)
          .toList();
    } catch (_) {
      return const [];
    } finally {
      c.close();
    }
  }

  static Future<RepContactRequest?> reviewContact({
    required String id,
    required String status,
    String? note,
    String? scheduledLabel,
  }) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final body = <String, dynamic>{'status': status};
      if (note != null && note.isNotEmpty) body['note'] = note;
      if (scheduledLabel != null && scheduledLabel.isNotEmpty) {
        body['scheduledLabel'] = scheduledLabel;
      }
      final data = await c.post('/api/contact-requests/$id/review', body);
      final raw = data['request'] as Map<String, dynamic>?;
      return raw == null ? null : _contactFromJson(raw);
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  static Future<List<Conversation>> fetchChatInbox() async {
    final c = await _client();
    if (c == null) return const [];
    try {
      final data = await c.get('/api/office-chats/inbox');
      final list = data['conversations'] as List<dynamic>? ?? const [];
      return list.whereType<Map<String, dynamic>>().map((j) {
        final citizenId = (j['citizenUserId'] ?? '').toString();
        final rawCity = (j['citizenCity'] ?? j['city'] ?? j['citizenDistrict'] ?? '').toString().trim();
        final citizenCity = rawCity.isNotEmpty ? rawCity : 'حوزه انتخابیه';
        return Conversation(
          id: 'oc-$citizenId',
          citizen: Citizen(
            id: citizenId,
            fullName: (j['citizenName'] ?? 'شهروند').toString(),
            city: citizenCity,
            phoneMasked: (j['citizenPhone'] ?? '').toString(),
          ),
          lastMessage: (j['lastMessage'] ?? '').toString(),
          lastMessageFromRep: j['lastMessageFromRep'] == true,
          lastMessageSeen: j['lastMessageSeen'] == true,
          timeLabel: _shortTime((j['createdAt'] ?? '').toString()),
          unread: (j['unread'] as num?)?.toInt() ?? 0,
          messages: const [],
        );
      }).toList();
    } catch (_) {
      return const [];
    } finally {
      c.close();
    }
  }

  static Future<List<ChatMessage>> fetchMessages(int citizenUserId) async {
    final c = await _client();
    if (c == null) return const [];
    try {
      final data =
          await c.get('/api/office-chats/$citizenUserId/messages');
      final list = data['messages'] as List<dynamic>? ?? const [];
      return list.whereType<Map<String, dynamic>>().map((j) {
        final seenAtStr = (j['seenAt'] ?? '').toString();
        final rawSize = j['attachmentSize'] ?? j['attachment_size'];
        return ChatMessage(
          id: (j['id'] ?? '').toString(),
          text: (j['body'] ?? '').toString(),
          timeLabel: _shortTime((j['createdAt'] ?? '').toString()),
          fromRep: j['fromMe'] == true,
          isSeen: j['isSeen'] == true || seenAtStr.isNotEmpty,
          seenAt: seenAtStr.isNotEmpty ? DateTime.tryParse(seenAtStr) : null,
          attachmentUrl: (j['attachmentUrl'] ?? j['attachment_url'])?.toString(),
          attachmentName:
              (j['attachmentName'] ?? j['attachment_name'])?.toString(),
          attachmentMime:
              (j['attachmentMime'] ?? j['attachment_mime'])?.toString(),
          attachmentSize:
              rawSize is num ? rawSize.toInt() : int.tryParse('$rawSize'),
        );
      }).toList();
    } catch (_) {
      return const [];
    } finally {
      c.close();
    }
  }

  static Future<ChatMessage?> sendMessage({
    required int citizenUserId,
    required String body,
  }) async {
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.post(
        '/api/office-chats/$citizenUserId/messages',
        {'body': body},
      );
      final j = data['message'] as Map<String, dynamic>? ?? {};
      return ChatMessage(
        id: (j['id'] ?? '').toString(),
        text: (j['body'] ?? body).toString(),
        timeLabel: _shortTime((j['createdAt'] ?? '').toString()),
        fromRep: true,
        isSeen: false,
      );
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  static Future<bool> markChatRead(int citizenUserId) async {
    final c = await _client();
    if (c == null) return false;
    try {
      await c.post('/api/office-chats/$citizenUserId/read', {});
      return true;
    } catch (_) {
      return false;
    } finally {
      c.close();
    }
  }

  static RepContactRequest _contactFromJson(Map<String, dynamic> j) {
    final notes = <String>[];
    final response = j['representativeResponse']?.toString();
    if (response != null && response.isNotEmpty) notes.add(response);
    final citizenName = (j['citizenName'] ?? 'شهروند').toString();
    return RepContactRequest(
      id: (j['id'] ?? '').toString(),
      trackingNumber:
          (j['trackingNumber'] ?? j['trackingCode'] ?? '').toString(),
      citizen: Citizen(
        id: (j['userId'] ?? '').toString(),
        fullName: citizenName,
        city: (j['city'] ?? '').toString(),
        phoneMasked: (j['citizenPhone'] ?? '').toString(),
      ),
      subject: (j['subjectLabel'] ?? j['subject'] ?? '').toString(),
      description: (j['description'] ?? '').toString(),
      priority: _priority((j['priority'] ?? 'normal').toString()),
      dateLabel: (j['createdAtLabel'] ?? '').toString(),
      status: _status((j['status'] ?? 'pending_review').toString()),
      scheduledTimeLabel: j['scheduledLabel']?.toString(),
      notes: notes,
    );
  }

  static ContactPriority _priority(String key) => switch (key) {
        'urgent' => ContactPriority.urgent,
        'important' => ContactPriority.important,
        _ => ContactPriority.normal,
      };

  static ContactActionStatus _status(String key) => switch (key) {
        'accepted' => ContactActionStatus.accepted,
        'needs_info' => ContactActionStatus.needsInfo,
        'rejected' => ContactActionStatus.rejected,
        'done' || 'scheduled' => ContactActionStatus.scheduled,
        'under_review' => ContactActionStatus.pending,
        _ => ContactActionStatus.pending,
      };

  static String statusToApi(ContactActionStatus status) => switch (status) {
        ContactActionStatus.accepted => 'accepted',
        ContactActionStatus.needsInfo => 'needs_info',
        ContactActionStatus.rejected => 'rejected',
        ContactActionStatus.scheduled => 'accepted',
        ContactActionStatus.pending => 'under_review',
      };

  static String _shortTime(String raw) {
    if (raw.isEmpty) return '';
    final dt = DateTime.tryParse(raw.replaceFirst(' ', 'T'));
    if (dt == null) return raw;
    final local = dt.toLocal();
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

class _AuthClient {
  _AuthClient(this.token) : _http = http.Client();

  final String token;
  final http.Client _http;

  Future<Map<String, dynamic>> get(String path) async {
    final res = await _http.get(
      Uri.parse('${OfficeCitizenApi._baseUrl}$path'),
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
      Uri.parse('${OfficeCitizenApi._baseUrl}$path'),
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
