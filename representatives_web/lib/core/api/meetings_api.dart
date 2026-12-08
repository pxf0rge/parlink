import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:parlink_representatives_web/core/api/api_config.dart';
import 'package:parlink_representatives_web/core/prefs/app_prefs.dart';

abstract final class MeetingsApi {
  static String get _baseUrl => ApiConfig.baseUrl;

  static Future<Map<String, String>> _headers() async {
    final token = await AppPrefs.accessToken();
    return {
      'Accept': 'application/json; charset=utf-8',
      'Content-Type': 'application/json; charset=utf-8',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static Future<List<Map<String, dynamic>>> fetchRepMeetings() async {
    if (ApiConfig.inTest) return const [];
    final client = http.Client();
    try {
      final uri = Uri.parse('$_baseUrl/api/rep/meetings');
      final headers = await _headers();
      final response = await client
          .get(uri, headers: headers)
          .timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) return const [];

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return const [];
      final list = (decoded['data'] ?? decoded['meetings']) as List<dynamic>? ?? const [];
      return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) {
      return const [];
    } finally {
      client.close();
    }
  }

  static Future<bool> offerSlot(int id, String day, String slot) async {
    if (ApiConfig.inTest) return true;
    final client = http.Client();
    try {
      final uri = Uri.parse('$_baseUrl/api/rep/meetings/$id/offer');
      final headers = await _headers();
      final response = await client
          .post(
            uri,
            headers: headers,
            body: jsonEncode({'offered_day': day, 'offered_slot': slot}),
          )
          .timeout(const Duration(seconds: 8));

      return response.statusCode == 200;
    } catch (_) {
      return false;
    } finally {
      client.close();
    }
  }

  static Future<bool> confirm(int id, {String? address, String? lobbyRoom}) async {
    if (ApiConfig.inTest) return true;
    final client = http.Client();
    try {
      final uri = Uri.parse('$_baseUrl/api/rep/meetings/$id/confirm');
      final headers = await _headers();
      final response = await client
          .post(
            uri,
            headers: headers,
            body: jsonEncode({
              if (address != null) 'location_address': address,
              if (lobbyRoom != null) 'online_lobby_room': lobbyRoom,
            }),
          )
          .timeout(const Duration(seconds: 8));

      return response.statusCode == 200;
    } catch (_) {
      return false;
    } finally {
      client.close();
    }
  }
}
