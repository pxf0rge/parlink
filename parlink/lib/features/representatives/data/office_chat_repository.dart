import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/config/api_config.dart';
import 'package:parlink/core/network/api_client.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/features/representatives/domain/models/office_chat_message.dart';

class OfficeChatRepository {
  OfficeChatRepository({ApiClient? apiClient})
      : _api = apiClient ?? AppServices.apiClient;

  final ApiClient _api;
  static const Duration _timeout = Duration(seconds: 12);

  Future<List<OfficeChatMessage>> fetchMessages(int representativeId) async {
    final data = await _api
        .get('/api/office-chats/$representativeId/messages')
        .timeout(_timeout);
    final list = data['messages'] as List<dynamic>? ?? const [];
    return list.whereType<Map<String, dynamic>>().map(_fromJson).toList();
  }

  Future<void> markAsRead(int representativeId) async {
    try {
      await _api
          .post('/api/office-chats/$representativeId/read', body: {})
          .timeout(_timeout);
    } catch (_) {}
  }

  Future<OfficeChatMessage> sendMessage(
    int representativeId,
    String body,
  ) async {
    final data = await _api
        .post(
          '/api/office-chats/$representativeId/messages',
          body: {'body': body},
        )
        .timeout(_timeout);
    return _fromJson(data['message'] as Map<String, dynamic>? ?? {});
  }

  Future<OfficeChatMessage> uploadAttachment(
    int representativeId,
    File file, {
    String? note,
  }) async {
    final token = await AppServices.sessionStorage.readAccessToken();
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/office-chats/$representativeId/attachment',
    );
    final request = http.MultipartRequest('POST', uri);
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.headers['Accept'] = 'application/json; charset=utf-8';
    if (note != null && note.trim().isNotEmpty) {
      request.fields['body'] = note.trim();
    }
    final filename = file.path.split(RegExp(r'[\\/]')).last;
    request.files.add(
      await http.MultipartFile.fromPath('file', file.path, filename: filename),
    );

    final streamed = await request.send().timeout(const Duration(seconds: 60));
    final response = await http.Response.fromStream(streamed);
    Map<String, dynamic> decoded = {};
    try {
      final raw = jsonDecode(utf8.decode(response.bodyBytes));
      if (raw is Map<String, dynamic>) decoded = raw;
    } catch (_) {}

    if (response.statusCode >= 400 || decoded['success'] == false) {
      throw ApiException(
        code: decoded['code']?.toString() ?? 'ATTACHMENT_UPLOAD_FAILED',
        message: decoded['message']?.toString() ?? 'ارسال پیوست ناموفق بود.',
        statusCode: response.statusCode,
      );
    }

    final data = decoded['data'] is Map<String, dynamic>
        ? decoded['data'] as Map<String, dynamic>
        : decoded;
    return _fromJson(data['message'] as Map<String, dynamic>? ?? {});
  }

  OfficeChatMessage _fromJson(Map<String, dynamic> j) {
    final raw = (j['createdAt'] ?? '').toString();
    final seenRaw = (j['seenAt'] ?? '').toString();
    final rawSize = j['attachmentSize'] ?? j['attachment_size'];
    return OfficeChatMessage(
      id: (j['id'] ?? '').toString(),
      body: (j['body'] ?? '').toString(),
      fromMe: j['fromMe'] == true,
      senderName: (j['senderName'] ?? '').toString(),
      createdAt: raw.isEmpty
          ? null
          : DateTime.tryParse(raw.replaceFirst(' ', 'T'))?.toLocal(),
      isSeen: j['isSeen'] == true || seenRaw.isNotEmpty,
      seenAt: seenRaw.isEmpty
          ? null
          : DateTime.tryParse(seenRaw.replaceFirst(' ', 'T'))?.toLocal(),
      attachmentUrl: (j['attachmentUrl'] ?? j['attachment_url'])?.toString(),
      attachmentName:
          (j['attachmentName'] ?? j['attachment_name'])?.toString(),
      attachmentMime:
          (j['attachmentMime'] ?? j['attachment_mime'])?.toString(),
      attachmentSize: rawSize is num ? rawSize.toInt() : int.tryParse('$rawSize'),
    );
  }
}
