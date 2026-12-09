import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:parlink_representatives/core/api/api_config.dart';

class RepScoreboardApi {
  static Future<Map<String, dynamic>?> getScoreboard({
    int page = 1,
    int perPage = 20,
    int? provinceId,
  }) async {
    try {
      final queryParams = <String, String>{
        'page': page.toString(),
        'perPage': perPage.toString(),
      };
      if (provinceId != null && provinceId > 0) {
        queryParams['provinceId'] = provinceId.toString();
      }

      final uri = Uri.parse('${ApiConfig.baseUrl}/api/representatives/scoreboard')
          .replace(queryParameters: queryParams);
      final res = await http.get(uri, headers: {'Accept': 'application/json'});
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data is Map<String, dynamic> && data['success'] == true) {
          if (data['data'] is Map<String, dynamic>) {
            return data['data'] as Map<String, dynamic>;
          }
          return data;
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<Map<String, dynamic>?> getRepGamification(int repId) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/representatives/$repId/gamification');
      final res = await http.get(uri, headers: {'Accept': 'application/json'});
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data is Map<String, dynamic> && data['success'] == true) {
          if (data['data'] is Map<String, dynamic>) {
            return data['data'] as Map<String, dynamic>;
          }
          return data;
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<bool> submitFeedback({
    required int repId,
    required int rating,
    List<String>? tags,
    String? comment,
    String interactionType = 'chat',
    String? interactionId,
    String? token,
  }) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/representatives/$repId/feedback');
      final headers = <String, String>{
        'Content-Type': 'application/json; charset=utf-8',
        'Accept': 'application/json',
      };
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final res = await http.post(
        uri,
        headers: headers,
        body: jsonEncode({
          'rating': rating,
          'tags': tags ?? [],
          'comment': comment,
          'interactionType': interactionType,
          'interactionId': interactionId,
        }),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        return data['success'] == true;
      }
    } catch (_) {}
    return false;
  }

  static Future<bool> recalculateScoreboard() async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/admin/representatives/scoreboard/recalculate');
      final res = await http.post(uri, headers: {'Accept': 'application/json'});
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        return data['success'] == true;
      }
    } catch (_) {}
    return false;
  }
}
