import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:parlink/core/auth/auth_redirect.dart';
import 'package:parlink/core/config/api_config.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/network/network_logger.dart';
import 'package:parlink/features/auth/data/auth_session_storage.dart';

class ApiClient {
  ApiClient({AuthSessionStorage? storage, http.Client? httpClient})
      : _storage = storage ?? AuthSessionStorage(),
        _http = httpClient ?? http.Client();

  final AuthSessionStorage _storage;
  final http.Client _http;

  /// Prevents parallel refresh calls from invalidating a rotated refresh token.
  static Future<bool>? _ongoingRefresh;

  Future<Map<String, dynamic>> get(
    String path, {
    bool skipAuth = false,
  }) async {
    return _request('GET', path, skipAuth: skipAuth);
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
    bool skipAuth = false,
  }) async {
    return _request('POST', path, body: body, skipAuth: skipAuth);
  }

  Future<Map<String, dynamic>> delete(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    return _request('DELETE', path, body: body);
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    return _request('PATCH', path, body: body);
  }

  Future<Map<String, dynamic>> put(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    return _request('PUT', path, body: body);
  }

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

    NetworkLogger.logRequest(
      method: method,
      uri: uri,
      body: body,
      headers: headers,
    );

    final encoded = body == null ? null : utf8.encode(jsonEncode(body));
    late final http.Response response;
    switch (method) {
      case 'GET':
        response = await _http.get(uri, headers: headers);
      case 'POST':
        response = await _http.post(uri, headers: headers, body: encoded);
      case 'PUT':
        response = await _http.put(uri, headers: headers, body: encoded);
      case 'PATCH':
        response = await _http.patch(uri, headers: headers, body: encoded);
      case 'DELETE':
        response = await _http.delete(uri, headers: headers, body: encoded);
      default:
        throw ApiException(
          code: 'UNSUPPORTED_METHOD',
          message: 'متد پشتیبانی نمی‌شود.',
          statusCode: 0,
        );
    }

    final responseBody = response.body;

    NetworkLogger.logResponse(
      method: method,
      uri: uri,
      statusCode: response.statusCode,
      body: responseBody,
      requestBody: body,
    );

    Map<String, dynamic>? data;
    if (responseBody.isNotEmpty) {
      final decoded = jsonDecode(responseBody);
      if (decoded is Map<String, dynamic>) {
        data = decoded;
      }
    }

    if (response.statusCode == 401 && !skipAuth && !retried) {
      final refreshed = await _tryRefresh();
      if (refreshed) {
        return _request(
          method,
          path,
          body: body,
          skipAuth: skipAuth,
          retried: true,
        );
      }
      await _handleUnauthorized();
    }

    if (data != null && data['success'] == false) {
      final code = data['code']?.toString() ?? 'REQUEST_FAILED';
      if (code == 'UNAUTHORIZED' && !skipAuth) {
        await _handleUnauthorized();
      }
      throw ApiException(
        code: code,
        message: data['message']?.toString() ?? 'درخواست ناموفق بود.',
        statusCode: response.statusCode,
        errors: _parseErrors(data['errors']),
      );
    }

    if (response.statusCode >= 400) {
      if (response.statusCode == 401 && !skipAuth) {
        await _handleUnauthorized();
      }
      throw ApiException(
        code: data?['code']?.toString() ?? 'NETWORK_ERROR',
        message:
            data?['message']?.toString() ?? 'خطای شبکه (${response.statusCode})',
        statusCode: response.statusCode,
      );
    }

    return data ?? {};
  }

  Future<void> _handleUnauthorized() async {
    await _storage.clear();
    await AuthRedirect.handleSessionExpired();
    throw ApiException(
      code: 'UNAUTHORIZED',
      message: 'نشست شما منقضی شده است. لطفاً دوباره وارد شوید.',
      statusCode: 401,
    );
  }

  static Map<String, dynamic> _parseErrors(Object? raw) {
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    return const {};
  }

  Future<bool> _tryRefresh() async {
    if (_ongoingRefresh != null) {
      return _ongoingRefresh!;
    }

    final refreshFuture = _performRefresh();
    _ongoingRefresh = refreshFuture;
    try {
      return await refreshFuture;
    } finally {
      if (identical(_ongoingRefresh, refreshFuture)) {
        _ongoingRefresh = null;
      }
    }
  }

  Future<bool> _performRefresh() async {
    final refresh = await _storage.readRefreshToken();
    if (refresh == null || refresh.isEmpty) {
      return false;
    }
    try {
      final data = await post(
        '/api/auth/refresh',
        body: {'refreshToken': refresh},
        skipAuth: true,
      );
      await _storage.saveTokens(
        accessToken: data['accessToken'] as String,
        refreshToken: data['refreshToken'] as String,
      );
      return true;
    } on ApiException catch (error) {
      if (error.statusCode == 401 ||
          error.code == 'INVALID_REFRESH_TOKEN' ||
          error.code == 'UNAUTHORIZED') {
        await _storage.clear();
      }
      return false;
    } on Object catch (_) {
      return false;
    }
  }
}
