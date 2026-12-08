import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:parlink_representatives/core/api/api_config.dart';

class AiAssistantApi {
  static Future<List<Map<String, dynamic>>> getAiReports({
    int repId = 1,
    int limit = 20,
  }) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/representatives/$repId/ai-reports')
          .replace(queryParameters: {'limit': limit.toString()});
      final res = await http.get(uri, headers: {'Accept': 'application/json'});
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data['success'] == true && data['data'] is List) {
          return (data['data'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        }
      }
    } catch (_) {}
    return [];
  }

  static Future<Map<String, dynamic>?> generateAiReport({
    int repId = 1,
    String periodType = 'last_30_days',
    String? startDate,
    String? endDate,
  }) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/representatives/$repId/ai-reports/generate');
      final body = <String, dynamic>{
        'period_type': periodType,
      };
      if (startDate != null) body['start_date'] = startDate;
      if (endDate != null) body['end_date'] = endDate;

      final res = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'Accept': 'application/json',
        },
        body: jsonEncode(body),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data['success'] == true && data['data'] is Map) {
          return Map<String, dynamic>.from(data['data'] as Map);
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<List<Map<String, dynamic>>> getSpecializedNews({
    int repId = 1,
    String? domain,
    String? search,
    bool onlyPinned = false,
  }) async {
    try {
      final params = <String, String>{};
      if (domain != null && domain.isNotEmpty && domain != 'all') {
        params['domain'] = domain;
      }
      if (search != null && search.isNotEmpty) {
        params['search'] = search;
      }
      if (onlyPinned) {
        params['only_pinned'] = '1';
      }

      final uri = Uri.parse('${ApiConfig.baseUrl}/api/representatives/$repId/news')
          .replace(queryParameters: params);
      final res = await http.get(uri, headers: {'Accept': 'application/json'});
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data['success'] == true && data['data'] is List) {
          return (data['data'] as List)
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();
        }
      }
    } catch (_) {}
    return [];
  }

  static Future<bool?> togglePinNews({
    int repId = 1,
    required int newsId,
  }) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/representatives/$repId/news/$newsId/pin');
      final res = await http.post(uri, headers: {'Accept': 'application/json'});
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data['success'] == true && data['data'] is Map) {
          return data['data']['is_pinned'] as bool?;
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<Map<String, dynamic>?> getNewsPreferences({int repId = 1}) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/representatives/$repId/news/preferences');
      final res = await http.get(uri, headers: {'Accept': 'application/json'});
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data['success'] == true && data['data'] is Map) {
          return Map<String, dynamic>.from(data['data'] as Map);
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<bool> saveNewsPreferences({
    int repId = 1,
    String? commission,
    List<String>? keywords,
  }) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/representatives/$repId/news/preferences');
      final res = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'commission': commission,
          'keywords': keywords,
        }),
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        return data['success'] == true;
      }
    } catch (_) {}
    return false;
  }

  static Future<Map<String, dynamic>?> getExecutiveDigest({int repId = 1}) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/representatives/$repId/news/ai-digest');
      final res = await http.post(uri, headers: {'Accept': 'application/json'});
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        if (data['success'] == true && data['data'] is Map) {
          return Map<String, dynamic>.from(data['data'] as Map);
        }
      }
    } catch (_) {}
    return null;
  }
}
