import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/config/api_config.dart';
import 'package:parlink/core/network/api_client.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ServerConnectionException implements Exception {
  ServerConnectionException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ServerConnectivity {
  ServerConnectivity({ApiClient? apiClient})
      : _api = apiClient ?? AppServices.apiClient;

  final ApiClient _api;
  static const _prefsKey = 'parlink_api_base_url';

  Future<void> ensureConnected() async {
    final prefs = await SharedPreferences.getInstance();
    final cached = prefs.getString(_prefsKey);
    // کش قدیمی لوکال را دور بینداز تا به پروداکشن وصل شویم.
    if (cached != null && ApiConfig.isLocalDevUrl(cached)) {
      await prefs.remove(_prefsKey);
    }
    final candidates = ApiConfig.connectionCandidates(
      preferred: (cached != null && !ApiConfig.isLocalDevUrl(cached))
          ? cached
          : null,
    );

    Object? lastError;
    for (final base in candidates) {
      try {
        final ok = await _pingHealth(base);
        if (!ok) continue;
        ApiConfig.setResolvedBaseUrl(base);
        await prefs.setString(_prefsKey, base);
        await _api
            .get('/api/health', skipAuth: true)
            .timeout(ApiConfig.connectTimeout);
        return;
      } on Object catch (error) {
        lastError = error;
      }
    }

    if (lastError is ApiException) {
      throw ServerConnectionException(
        lastError.message.isNotEmpty
            ? lastError.message
            : 'اتصال به سرور برقرار نشد.',
      );
    }
    if (lastError is TimeoutException) {
      throw ServerConnectionException(
        'اتصال به سرور برقرار نشد. لطفاً دوباره تلاش کنید.',
      );
    }
    throw ServerConnectionException(
      'اتصال به سرور برقرار نشد. اینترنت یا تنظیمات شبکه را بررسی کنید.',
    );
  }

  Future<bool> _pingHealth(String baseUrl) async {
    try {
      final uri = Uri.parse('$baseUrl/api/health');
      final response = await http
          .get(uri, headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 4));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return false;
      }
      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['success'] == true) {
        return true;
      }
      return true;
    } on Object {
      return false;
    }
  }
}
