import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/features/people_network/domain/network_models.dart';

class PeopleNetworkRepository {
  PeopleNetworkRepository({ApiClient? apiClient})
      : _api = apiClient ?? ApiClient();

  final ApiClient _api;

  Future<NetworkRoom> fetchRoom() async {
    final data = await _api.get('/api/network/room');
    return NetworkRoom.fromJson(data['room'] as Map<String, dynamic>? ?? {});
  }

  Future<List<NetworkMessage>> fetchMessages({
    int? beforeId,
    int? afterId,
    int limit = 40,
  }) async {
    final params = <String, String>{
      'limit': '$limit',
      if (beforeId != null) 'beforeId': '$beforeId',
      if (afterId != null) 'afterId': '$afterId',
    };
    final query = params.entries.map((e) => '${e.key}=${e.value}').join('&');
    final data = await _api.get('/api/network/messages?$query');
    final list = data['messages'] as List<dynamic>? ?? [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(NetworkMessage.fromJson)
        .toList();
  }

  Future<NetworkMessage> sendText({
    required String body,
    int? replyToId,
  }) async {
    final data = await _api.post(
      '/api/network/messages',
      body: {
        'type': 'text',
        'body': body,
        if (replyToId != null) 'replyToId': replyToId,
      },
    );
    return NetworkMessage.fromJson(data['message'] as Map<String, dynamic>? ?? {});
  }

  Future<void> react({
    required int messageId,
    required String reaction, // 'like' | 'dislike'
  }) async {
    await _api.post('/api/network/messages/$messageId/reactions', body: {
      'reaction': reaction,
    });
  }

  Future<void> votePoll({
    required int messageId,
    required int optionId,
  }) async {
    await _api.post('/api/network/messages/$messageId/vote', body: {
      'optionId': optionId,
    });
  }
}
