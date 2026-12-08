import 'dart:convert';

import 'package:parlink/features/auth/domain/models/auth_models.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AuthSessionStorage {
  AuthSessionStorage({SharedPreferences? prefs}) : _prefs = prefs;

  static const _accessKey = 'parlink_access_token';
  static const _refreshKey = 'parlink_refresh_token';
  static const _userKey = 'parlink_user_json';
  static const _sharafTokenKey = 'sharaf_auth_token';
  static const _sharafUserKey = 'sharaf_cached_user';
  static const _sharafLoggedOutKey = 'sharaf_logged_out';

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _storage async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
    required AuthUser user,
  }) async {
    await _clearSharafSession();
    await saveTokens(accessToken: accessToken, refreshToken: refreshToken);
    await saveUser(user);
  }

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    final prefs = await _storage;
    await prefs.setString(_accessKey, accessToken);
    await prefs.setString(_refreshKey, refreshToken);
  }

  Future<void> saveUser(AuthUser user) async {
    final prefs = await _storage;
    await prefs.setString(_userKey, jsonEncode(_userToMap(user)));
  }

  Future<String?> readAccessToken() async {
    final prefs = await _storage;
    return prefs.getString(_accessKey);
  }

  Future<String?> readRefreshToken() async {
    final prefs = await _storage;
    return prefs.getString(_refreshKey);
  }

  Future<AuthUser?> readCachedUser() async {
    final prefs = await _storage;
    final raw = prefs.getString(_userKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    return AuthUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<bool> hasSession() async {
    final token = await readAccessToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> _clearSharafSession() async {
    final prefs = await _storage;
    await prefs.remove(_sharafTokenKey);
    await prefs.remove(_sharafUserKey);
    await prefs.remove(_sharafLoggedOutKey);
  }

  Future<void> clear() async {
    final prefs = await _storage;
    await prefs.remove(_accessKey);
    await prefs.remove(_refreshKey);
    await prefs.remove(_userKey);
    await _clearSharafSession();
  }

  Map<String, dynamic> _userToMap(AuthUser user) {
    return {
      'id': user.id,
      'firstName': user.firstName,
      'lastName': user.lastName,
      'fullName': user.fullName,
      'phoneNumber': user.phoneNumber,
      'email': user.email,
      'cityId': user.cityId,
      'cityName': user.cityName,
      'provinceId': user.provinceId,
      'province': user.province,
      'electoralDistrict': user.electoralDistrict,
      'profileCompleted': user.profileCompleted,
      'avatarUrl': user.avatarUrl,
      'gender': user.gender,
      'birthDate': user.birthDate,
      'bio': user.bio,
      'role': user.role,
      'representationPeriod': user.representationPeriod,
      'supervisorFullName': user.supervisorFullName,
      'councilRole': user.councilRole,
      'commission': user.commission,
      'councilId': user.councilId,
      'councilMemberId': user.councilMemberId,
      'sharafRoleId': user.sharafRoleId,
      'sharafRoleTitle': user.sharafRoleTitle,
    };
  }
}
