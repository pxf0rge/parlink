import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/network/api_client.dart';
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

  OfficeChatMessage _fromJson(Map<String, dynamic> j) {
    final raw = (j['createdAt'] ?? '').toString();
    final seenRaw = (j['seenAt'] ?? '').toString();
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
    );
  }
}
