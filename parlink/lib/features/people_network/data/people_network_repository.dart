import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/config/api_config.dart';
import 'package:parlink/core/network/api_client.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/network/network_logger.dart';
import 'package:parlink/core/network/progress_multipart_request.dart';
import 'package:parlink/features/auth/data/auth_session_storage.dart';
import 'package:parlink/features/people_network/domain/network_models.dart';

class PeopleNetworkRepository {
  PeopleNetworkRepository({
    ApiClient? apiClient,
    AuthSessionStorage? storage,
  })  : _api = apiClient ?? AppServices.apiClient,
        _storage = storage ?? AppServices.sessionStorage;

  final ApiClient _api;
  final AuthSessionStorage _storage;

  Future<NetworkRoom> fetchRoom() async {
    final data = await _api.get('/api/network/room');
    return NetworkRoom.fromJson(data['room'] as Map<String, dynamic>? ?? {});
  }

  Future<List<NetworkMessage>> fetchMessages({
    int? beforeId,
    int? afterId,
    int limit = 30,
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
        .map((e) => NetworkMessage.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<NetworkMessage> sendText({
    required String body,
    int? replyToId,
  }) async {
    final data = await _api.post(
      '/api/network/messages',
      body: {
        'body': body,
        if (replyToId != null) 'replyToId': replyToId,
      },
    );
    return NetworkMessage.fromJson(data['message'] as Map<String, dynamic>);
  }

  Future<NetworkMessage> sendImage({
    required List<int> bytes,
    required String filename,
    int? replyToId,
    String? caption,
  }) async {
    final token = await _storage.readAccessToken();
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/network/messages/image');
    final request = ProgressMultipartRequest('POST', uri);
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.headers['Accept'] = 'application/json; charset=utf-8';
    if (replyToId != null) {
      request.fields['replyToId'] = '$replyToId';
    }
    if (caption != null && caption.trim().isNotEmpty) {
      request.fields['caption'] = caption.trim();
    }
    request.files.add(
      http.MultipartFile.fromBytes('image', bytes, filename: filename),
    );

    NetworkLogger.logRequest(
      method: 'POST',
      uri: uri,
      body: {'image': filename, 'size': bytes.length},
      headers: request.headers,
    );

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    NetworkLogger.logResponse(
      method: 'POST',
      uri: uri,
      statusCode: response.statusCode,
      body: response.body,
      requestBody: {'image': filename},
    );

    final decoded = response.body.isEmpty
        ? null
        : jsonDecode(response.body) as Map<String, dynamic>?;
    if (decoded == null || decoded['success'] == false) {
      throw ApiException(
        code: decoded?['code']?.toString() ?? 'UPLOAD_FAILED',
        message: decoded?['message']?.toString() ?? 'آپلود تصویر ناموفق بود.',
        statusCode: response.statusCode,
      );
    }
    return NetworkMessage.fromJson(decoded['message'] as Map<String, dynamic>);
  }

  Future<NetworkMessage> sendPoll({
    required String question,
    required List<String> options,
    int? replyToId,
  }) async {
    final data = await _api.post(
      '/api/network/messages/poll',
      body: {
        'question': question,
        'options': options,
        if (replyToId != null) 'replyToId': replyToId,
      },
    );
    return NetworkMessage.fromJson(data['message'] as Map<String, dynamic>);
  }

  Future<NetworkMessage> react({
    required int messageId,
    String? value,
  }) async {
    final data = await _api.post(
      '/api/network/messages/$messageId/react',
      body: {'value': value},
    );
    return NetworkMessage.fromJson(data['message'] as Map<String, dynamic>);
  }

  Future<NetworkMessage> votePoll({
    required int pollId,
    required int optionId,
  }) async {
    final data = await _api.post(
      '/api/network/polls/$pollId/vote',
      body: {'optionId': optionId},
    );
    return NetworkMessage.fromJson(data['message'] as Map<String, dynamic>);
  }
}
