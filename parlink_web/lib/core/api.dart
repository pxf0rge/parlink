import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// آدرس بک‌اند — با `--dart-define=API_BASE_URL=...` قابل تغییر است.
class ApiConfig {
  static const String _override = String.fromEnvironment('API_BASE_URL');
  static const String _backendPath = '/parlink_backend';

  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    return 'https://parlinkapp.ir$_backendPath';
  }
}

class ApiException implements Exception {
  const ApiException({
    required this.code,
    required this.message,
    this.statusCode = 0,
  });

  final String code;
  final String message;
  final int statusCode;

  bool get isUnauthorized => statusCode == 401 || code == 'UNAUTHORIZED';

  @override
  String toString() => message;
}

/// ذخیره نشست کاربر در مرورگر (localStorage پشت shared_preferences).
class SessionStorage {
  static const _kAccess = 'parlink_web_access';
  static const _kRefresh = 'parlink_web_refresh';
  static const _kUser = 'parlink_web_user';

  Future<String?> readAccessToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kAccess);
  }

  Future<String?> readRefreshToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kRefresh);
  }

  Future<Map<String, dynamic>?> readUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kUser);
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    return decoded is Map<String, dynamic> ? decoded : null;
  }

  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required Map<String, dynamic> user,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kAccess, accessToken);
    await prefs.setString(_kRefresh, refreshToken);
    await prefs.setString(_kUser, jsonEncode(user));
  }

  Future<void> saveUser(Map<String, dynamic> user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kUser, jsonEncode(user));
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kAccess);
    await prefs.remove(_kRefresh);
    await prefs.remove(_kUser);
  }
}

/// کلاینت HTTP مخصوص وب — ارسال/دریافت JSON با توکن و رفرش خودکار.
class ApiClient {
  ApiClient({SessionStorage? storage}) : _storage = storage ?? SessionStorage();

  final SessionStorage _storage;
  static Future<bool>? _ongoingRefresh;

  Future<Map<String, dynamic>> get(String path, {bool skipAuth = false}) =>
      _request('GET', path, skipAuth: skipAuth);

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    bool skipAuth = false,
  }) =>
      _request('POST', path, body: body, skipAuth: skipAuth);

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
    bool skipAuth = false,
  }) =>
      _request('PUT', path, body: body, skipAuth: skipAuth);

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
    bool skipAuth = false,
  }) =>
      _request('PATCH', path, body: body, skipAuth: skipAuth);

  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? body,
    bool skipAuth = false,
  }) =>
      _request('DELETE', path, body: body, skipAuth: skipAuth);

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool skipAuth = false,
    bool retried = false,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    final headers = <String, String>{
      'Accept': 'application/json; charset=utf-8',
      'Content-Type': 'application/json; charset=utf-8',
    };
    if (!skipAuth) {
      final token = await _storage.readAccessToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    http.Response response;
    try {
      final request = http.Request(method, uri)..headers.addAll(headers);
      if (body != null) {
        request.body = jsonEncode(body);
      }
      final streamed = await request.send().timeout(
            const Duration(seconds: 15),
          );
      response = await http.Response.fromStream(streamed);
    } on Object {
      throw const ApiException(
        code: 'NETWORK_ERROR',
        message: 'ارتباط با سرور برقرار نشد.',
      );
    }

    Map<String, dynamic>? data;
    if (response.body.isNotEmpty) {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) data = decoded;
    }

    if (response.statusCode == 401 && !skipAuth && !retried) {
      final refreshed = await _tryRefresh();
      if (refreshed) {
        return _request(method, path, body: body, skipAuth: skipAuth, retried: true);
      }
      await _storage.clear();
      throw ApiException(
        code: 'UNAUTHORIZED',
        message: 'نشست شما منقضی شده است. دوباره وارد شوید.',
        statusCode: 401,
      );
    }

    if (data != null && data['success'] == false) {
      throw ApiException(
        code: data['code']?.toString() ?? 'REQUEST_FAILED',
        message: data['message']?.toString() ?? 'درخواست ناموفق بود.',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 400) {
      throw ApiException(
        code: data?['code']?.toString() ?? 'NETWORK_ERROR',
        message: data?['message']?.toString() ?? 'خطا (${response.statusCode})',
        statusCode: response.statusCode,
      );
    }

    return data ?? {};
  }

  Future<bool> _tryRefresh() async {
    if (_ongoingRefresh != null) return _ongoingRefresh!;
    final refreshFuture = _performRefresh();
    _ongoingRefresh = refreshFuture;
    try {
      return await refreshFuture;
    } finally {
      if (identical(_ongoingRefresh, refreshFuture)) _ongoingRefresh = null;
    }
  }

  Future<bool> _performRefresh() async {
    final refresh = await _storage.readRefreshToken();
    if (refresh == null || refresh.isEmpty) return false;
    try {
      final data = await post(
        '/api/auth/refresh',
        body: {'refreshToken': refresh},
        skipAuth: true,
      );
      await _storage.saveSession(
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String,
        user: await _storage.readUser() ?? const {},
      );
      return true;
    } on Object {
      return false;
    }
  }
}