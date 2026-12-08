import 'dart:convert';
import 'dart:io';
import 'package:parlink_representatives/core/prefs/app_prefs.dart';

abstract final class MeetingsApi {
  static const bool _inTest = bool.fromEnvironment('FLUTTER_TEST');
  static const String _override = String.fromEnvironment('API_BASE_URL');
  static const String _backendPath = '/parlink_backend';

  static String get _baseUrl {
    if (_override.isNotEmpty) return _override;
    return 'https://parlinkapp.ir$_backendPath';
  }

  static Future<List<Map<String, dynamic>>> fetchRepMeetings() async {
    if (_inTest) return const [];
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final token = await AppPrefs.accessToken();
      final uri = Uri.parse('$_baseUrl/api/rep/meetings');
      final request = await client.getUrl(uri).timeout(const Duration(seconds: 5));
      request.headers.set(HttpHeaders.acceptHeader, 'application/json; charset=utf-8');
      if (token != null && token.isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      final response = await request.close().timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return const [];

      final body = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return const [];
      final list = (decoded['data'] ?? decoded['meetings']) as List<dynamic>? ?? const [];
      return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) {
      return const [];
    } finally {
      client.close(force: true);
    }
  }

  static Future<bool> offerSlot(int id, String day, String slot) async {
    if (_inTest) return true;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final token = await AppPrefs.accessToken();
      final uri = Uri.parse('$_baseUrl/api/rep/meetings/$id/offer');
      final request = await client.postUrl(uri).timeout(const Duration(seconds: 5));
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json; charset=utf-8');
      if (token != null && token.isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      request.write(jsonEncode({'offered_day': day, 'offered_slot': slot}));
      final response = await request.close().timeout(const Duration(seconds: 8));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  static Future<bool> confirm(int id, {String? address, String? lobbyRoom}) async {
    if (_inTest) return true;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final token = await AppPrefs.accessToken();
      final uri = Uri.parse('$_baseUrl/api/rep/meetings/$id/confirm');
      final request = await client.postUrl(uri).timeout(const Duration(seconds: 5));
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json; charset=utf-8');
      if (token != null && token.isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      request.write(jsonEncode({
        if (address != null) 'location_address': address,
        if (lobbyRoom != null) 'online_lobby_room': lobbyRoom,
      }));
      final response = await request.close().timeout(const Duration(seconds: 8));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }
}
