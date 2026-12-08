import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:parlink_representatives_web/core/prefs/app_prefs.dart';
import 'package:parlink_representatives_web/domain/models/network_models.dart';

class RepNetworkException implements Exception {
  RepNetworkException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

/// گفتگوی استانی نمایندگان — همان قرارداد API شبکه افراد، با مسیر جدا.
class RepNetworkApi {
  static const String _override = String.fromEnvironment('API_BASE_URL');
  static const String _backendPath = '/parlink_backend';

  static String get _baseUrl {
    if (_override.isNotEmpty) return _override;
    return 'https://parlinkapp.ir$_backendPath';
  }

  static String? _resolveMedia(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final path = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    return 'https://parlinkapp.ir$_backendPath$path';
  }

  Future<String> _token() async {
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) {
      throw RepNetworkException('نشست منقضی شده؛ دوباره وارد شوید.');
    }
    return token;
  }

  Future<NetworkRoom> fetchRoom() async {
    final data = await _get('/api/rep-network/room');
    final room = data['room'];
    if (room is! Map) {
      throw RepNetworkException('اتاق گفتگو یافت نشد.');
    }
    return NetworkRoom.fromJson(Map<String, dynamic>.from(room));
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
    final data = await _get('/api/rep-network/messages?$query');
    final list = data['messages'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map>()
        .map((e) {
          final msg = NetworkMessage.fromJson(Map<String, dynamic>.from(e));
          final resolved = _resolveMedia(msg.imageUrl);
          if (resolved == null || resolved == msg.imageUrl) return msg;
          return NetworkMessage(
            id: msg.id,
            roomId: msg.roomId,
            type: msg.type,
            createdAt: msg.createdAt,
            isMine: msg.isMine,
            author: msg.author,
            likeCount: msg.likeCount,
            dislikeCount: msg.dislikeCount,
            body: msg.body,
            imageUrl: resolved,
            replyToId: msg.replyToId,
            myReaction: msg.myReaction,
            replyTo: msg.replyTo,
            poll: msg.poll,
            suggestion: msg.suggestion,
          );
        })
        .toList();
  }

  Future<NetworkMessage> sendText({
    required String body,
    int? replyToId,
  }) async {
    final data = await _postJson('/api/rep-network/messages', {
      'body': body,
      if (replyToId != null) 'replyToId': replyToId,
    });
    return _parseMessage(data);
  }

  Future<NetworkMessage> sendImage({
    required List<int> bytes,
    required String filename,
    int? replyToId,
    String? caption,
  }) async {
    final token = await _token();
    final uri = Uri.parse('$_baseUrl/api/rep-network/messages/image');
    final request = http.MultipartRequest('POST', uri);
    request.headers['Authorization'] = 'Bearer $token';
    request.headers['Accept'] = 'application/json; charset=utf-8';
    if (replyToId != null) request.fields['replyToId'] = '$replyToId';
    if (caption != null && caption.trim().isNotEmpty) {
      request.fields['caption'] = caption.trim();
    }
    request.files.add(
      http.MultipartFile.fromBytes('image', bytes, filename: filename),
    );
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    final data = _decode(response);
    return _parseMessage(data);
  }

  Future<NetworkMessage> sendPoll({
    required String question,
    required List<String> options,
    int? replyToId,
  }) async {
    final data = await _postJson('/api/rep-network/messages/poll', {
      'question': question,
      'options': options,
      if (replyToId != null) 'replyToId': replyToId,
    });
    return _parseMessage(data);
  }

  Future<NetworkMessage> react({
    required int messageId,
    String? value,
  }) async {
    final data = await _postJson('/api/rep-network/messages/$messageId/react', {
      'value': value,
    });
    return _parseMessage(data);
  }

  Future<NetworkMessage> votePoll({
    required int pollId,
    required int optionId,
  }) async {
    final data = await _postJson('/api/rep-network/polls/$pollId/vote', {
      'optionId': optionId,
    });
    return _parseMessage(data);
  }

  NetworkMessage _parseMessage(Map<String, dynamic> data) {
    final raw = data['message'];
    if (raw is! Map) throw RepNetworkException('پاسخ نامعتبر سرور.');
    final msg = NetworkMessage.fromJson(Map<String, dynamic>.from(raw));
    final resolved = _resolveMedia(msg.imageUrl);
    if (resolved == null || resolved == msg.imageUrl) return msg;
    return NetworkMessage(
      id: msg.id,
      roomId: msg.roomId,
      type: msg.type,
      createdAt: msg.createdAt,
      isMine: msg.isMine,
      author: msg.author,
      likeCount: msg.likeCount,
      dislikeCount: msg.dislikeCount,
      body: msg.body,
      imageUrl: resolved,
      replyToId: msg.replyToId,
      myReaction: msg.myReaction,
      replyTo: msg.replyTo,
      poll: msg.poll,
      suggestion: msg.suggestion,
    );
  }

  Future<Map<String, dynamic>> _get(String path) async {
    final token = await _token();
    final res = await http.get(
      Uri.parse('$_baseUrl$path'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> _postJson(
    String path,
    Map<String, dynamic> body,
  ) async {
    final token = await _token();
    final res = await http.post(
      Uri.parse('$_baseUrl$path'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        'Content-Type': 'application/json; charset=utf-8',
      },
      body: jsonEncode(body),
    );
    return _decode(res);
  }

  Map<String, dynamic> _decode(http.Response res) {
    final decoded = res.body.isEmpty ? null : jsonDecode(res.body);
    if (decoded is! Map<String, dynamic>) {
      throw RepNetworkException('پاسخ نامعتبر سرور.');
    }
    if (res.statusCode >= 400 || decoded['success'] == false) {
      throw RepNetworkException(
        (decoded['message'] ?? 'درخواست ناموفق بود.').toString(),
        code: decoded['code']?.toString(),
      );
    }
    final nested = decoded['data'];
    if (nested is Map<String, dynamic>) return nested;
    return decoded;
  }
}
