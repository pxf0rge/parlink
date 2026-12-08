import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/config/api_config.dart';
import 'package:parlink/core/network/api_client.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/network/network_logger.dart';
import 'package:parlink/core/network/progress_multipart_request.dart';
import 'package:parlink/core/router/app_shell_nav.dart';
import 'package:parlink/features/auth/data/auth_session_storage.dart';
import 'package:parlink/features/profile/domain/models/profile_interests.dart';
import 'package:parlink/features/profile/domain/models/user_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileRepository {
  ProfileRepository({
    ApiClient? apiClient,
    AuthSessionStorage? storage,
  })  : _api = apiClient ?? AppServices.apiClient,
        _storage = storage ?? AppServices.sessionStorage;

  final ApiClient _api;
  final AuthSessionStorage _storage;

  Future<UserProfile> fetchProfile() async {
    final data = await _api.get('/api/profile');
    return UserProfile.fromJson(data['profile'] as Map<String, dynamic>? ?? {});
  }

  Future<UserProfile> updateProfile(UserProfileInput input) async {
    final data = await _api.put('/api/profile', body: input.toJson());
    final profile = UserProfile.fromJson(data['profile'] as Map<String, dynamic>? ?? {});
    await _syncCachedUser(profile);
    return profile;
  }

  Future<UserProfile> uploadAvatar({
    required List<int> bytes,
    required String filename,
    void Function(int sent, int total)? onProgress,
  }) async {
    final token = await _storage.readAccessToken();
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/profile/avatar');
    final request = ProgressMultipartRequest(
      'POST',
      uri,
      onProgress: onProgress,
    );
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.headers['Accept'] = 'application/json; charset=utf-8';
    request.files.add(
      http.MultipartFile.fromBytes(
        'avatar',
        bytes,
        filename: filename,
      ),
    );

    NetworkLogger.logRequest(
      method: 'POST',
      uri: uri,
      body: {'avatar': filename, 'size': bytes.length},
      headers: request.headers,
    );

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);

    NetworkLogger.logResponse(
      method: 'POST',
      uri: uri,
      statusCode: response.statusCode,
      body: response.body,
      requestBody: {'avatar': filename, 'size': bytes.length},
    );

    Map<String, dynamic>? decoded;
    if (response.body.isNotEmpty) {
      final raw = jsonDecode(response.body);
      if (raw is Map<String, dynamic>) decoded = raw;
    }

    if (response.statusCode == 401) {
      await _storage.clear();
      throw ApiException(
        code: 'UNAUTHORIZED',
        message: 'نشست شما منقضی شده است.',
        statusCode: 401,
      );
    }

    if (response.statusCode >= 400 || decoded == null || decoded['success'] == false) {
      throw ApiException(
        code: decoded?['code']?.toString() ?? 'UPLOAD_FAILED',
        message: decoded?['message']?.toString() ?? 'آپلود تصویر ناموفق بود.',
        statusCode: response.statusCode,
      );
    }

    final profile = UserProfile.fromJson(decoded['profile'] as Map<String, dynamic>? ?? {});
    await _syncCachedUser(profile);
    return profile;
  }

  Future<ProfileInterests> fetchInterests() async {
    final data = await _api.get('/api/profile/interests');
    return ProfileInterests.fromJson(data);
  }

  Future<ProfileInterests> updateInterests({
    int? cityId,
    List<String>? topics,
  }) async {
    final body = <String, dynamic>{
      if (cityId != null) 'cityId': cityId,
      if (topics != null) 'topics': topics,
    };
    final data = await _api.put('/api/profile/interests', body: body);
    return ProfileInterests.fromJson(data);
  }

  Future<void> _syncCachedUser(UserProfile profile) async {
    final cached = await _storage.readCachedUser();
    if (cached != null) {
      await _storage.saveUser(cached.copyWith(
        firstName: profile.firstName,
        lastName: profile.lastName,
        fullName: profile.fullName,
        email: profile.email,
        cityId: profile.cityId,
        cityName: profile.cityName,
        provinceId: profile.provinceId,
        province: profile.province,
        electoralDistrict: profile.electoralDistrict,
        profileCompleted: profile.profileCompleted,
        avatarUrl: profile.avatarUrl,
        gender: profile.gender,
        birthDate: profile.birthDate,
        bio: profile.bio,
        sharafRoleId: profile.sharafRoleId,
        sharafRoleTitle: profile.sharafRoleTitle,
      ));
    }

    // همگام‌سازی تصویر و نام در کش شرف تا در خانه شرف نیز فوراً به‌روز شود
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawSharaf = prefs.getString('sharaf_cached_user');
      if (rawSharaf != null && rawSharaf.isNotEmpty) {
        final decoded = jsonDecode(rawSharaf);
        if (decoded is Map<String, dynamic>) {
          if (profile.avatarUrl != null && profile.avatarUrl!.isNotEmpty) {
            decoded['avatar_url'] = profile.avatarUrl;
          }
          if (profile.fullName.trim().isNotEmpty) {
            decoded['full_name'] = profile.fullName.trim();
          }
          await prefs.setString('sharaf_cached_user', jsonEncode(decoded));
        }
      }
    } catch (_) {}

    AppShellNav.notifyProfileUpdated();
  }
}
