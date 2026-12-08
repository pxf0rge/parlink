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

  static Future<List<Map<String, dynamic>>?> fetchRepMeetingsOrNull() async {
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
      if (response.statusCode != 200) return null;

      final body = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return null;
      final list = (decoded['data'] ?? decoded['meetings']) as List<dynamic>? ?? const [];
      return list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList();
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  static Future<List<Map<String, dynamic>>> fetchRepMeetings() async {
    return (await fetchRepMeetingsOrNull()) ?? const [];
  }

  static Future<Map<String, dynamic>?> fetchMeetingDetail(int id) async {
    if (_inTest) return null;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final token = await AppPrefs.accessToken();
      final uri = Uri.parse('$_baseUrl/api/meetings/$id');
      final request = await client.getUrl(uri).timeout(const Duration(seconds: 5));
      request.headers.set(HttpHeaders.acceptHeader, 'application/json; charset=utf-8');
      if (token != null && token.isNotEmpty) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }
      final response = await request.close().timeout(const Duration(seconds: 8));
      if (response.statusCode != 200) return null;

      final body = await response.transform(utf8.decoder).join();
      final decoded = jsonDecode(body);
      if (decoded is! Map<String, dynamic>) return null;
      final data = decoded['data'];
      if (data is Map) return Map<String, dynamic>.from(data);
      return null;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  static Future<({bool ok, String? message})> offerSlot(
    int id,
    String day,
    String slot,
  ) async {
    if (_inTest) return (ok: true, message: null);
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
      final raw = await response.transform(utf8.decoder).join();
      if (response.statusCode == 200) return (ok: true, message: null);
      return (ok: false, message: _extractError(raw));
    } catch (_) {
      return (ok: false, message: 'ارتباط با سرور برقرار نشد.');
    } finally {
      client.close(force: true);
    }
  }

  static Future<({bool ok, String? message})> confirm(
    int id, {
    String? address,
    String? lobbyRoom,
  }) async {
    if (_inTest) return (ok: true, message: null);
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
        if (address != null && address.trim().isNotEmpty)
          'location_address': address.trim(),
        if (lobbyRoom != null && lobbyRoom.trim().isNotEmpty)
          'online_lobby_room': lobbyRoom.trim(),
      }));
      final response = await request.close().timeout(const Duration(seconds: 8));
      final raw = await response.transform(utf8.decoder).join();
      if (response.statusCode == 200) return (ok: true, message: null);
      return (ok: false, message: _extractError(raw));
    } catch (_) {
      return (ok: false, message: 'ارتباط با سرور برقرار نشد.');
    } finally {
      client.close(force: true);
    }
  }

  static String? _extractError(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return decoded['message']?.toString();
    } catch (_) {}
    return null;
  }
}
