import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// دادهٔ کش‌شدهٔ نشست ورود نماینده / مسئول دفتر.
typedef RepSessionUser = ({
  String role,
  String fullName,
  String phone,
  String? avatarUrl,
  String? electoralDistrict,
  String? representationPeriod,
  String? province,
  String? cityName,
  String? supervisorFullName,
  String? email,
  String? bio,
  int? cityId,
});

/// پرچم‌های راه‌اندازی اپ نمایندگان (اسپلش / آنبوردینگ) و نشست API.
abstract final class AppPrefs {
  static const _splashSeenKey = 'rep_splash_seen';
  static const _onboardingCompletedKey = 'rep_onboarding_completed';
  static const _accessTokenKey = 'rep_access_token';
  static const _refreshTokenKey = 'rep_refresh_token';
  static const _sessionUserKey = 'rep_session_user';

  static Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  static Future<bool> hasSeenSplash() async {
    final prefs = await _prefs;
    return prefs.getBool(_splashSeenKey) ?? false;
  }

  static Future<void> markSplashSeen() async {
    final prefs = await _prefs;
    await prefs.setBool(_splashSeenKey, true);
  }

  static Future<bool> hasCompletedOnboarding() async {
    final prefs = await _prefs;
    return prefs.getBool(_onboardingCompletedKey) ?? false;
  }

  static Future<void> markOnboardingCompleted() async {
    final prefs = await _prefs;
    await prefs.setBool(_onboardingCompletedKey, true);
  }

  static Future<String?> accessToken() async {
    final prefs = await _prefs;
    return prefs.getString(_accessTokenKey);
  }

  static Future<void> setAccessToken(String? token) async {
    final prefs = await _prefs;
    if (token == null || token.isEmpty) {
      await prefs.remove(_accessTokenKey);
    } else {
      await prefs.setString(_accessTokenKey, token);
    }
  }

  static Future<String?> refreshToken() async {
    final prefs = await _prefs;
    return prefs.getString(_refreshTokenKey);
  }

  static Future<void> setRefreshToken(String? token) async {
    final prefs = await _prefs;
    if (token == null || token.isEmpty) {
      await prefs.remove(_refreshTokenKey);
    } else {
      await prefs.setString(_refreshTokenKey, token);
    }
  }

  static Future<void> saveSessionUser(RepSessionUser user) async {
    final prefs = await _prefs;
    await prefs.setString(
      _sessionUserKey,
      jsonEncode({
        'role': user.role,
        'fullName': user.fullName,
        'phone': user.phone,
        'avatarUrl': user.avatarUrl,
        'electoralDistrict': user.electoralDistrict,
        'representationPeriod': user.representationPeriod,
        'province': user.province,
        'cityName': user.cityName,
        'supervisorFullName': user.supervisorFullName,
        'email': user.email,
        'bio': user.bio,
        'cityId': user.cityId,
      }),
    );
  }

  static Future<RepSessionUser?> sessionUser() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_sessionUserKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw);
      if (map is! Map) return null;
      final role = (map['role'] ?? '').toString();
      final fullName = (map['fullName'] ?? '').toString();
      final phone = (map['phone'] ?? '').toString();
      if (role.isEmpty || phone.isEmpty) return null;
      final avatar = map['avatarUrl']?.toString();
      final district = map['electoralDistrict']?.toString();
      final period = map['representationPeriod']?.toString();
      final province = map['province']?.toString();
      final cityName = map['cityName']?.toString();
      final supervisor = map['supervisorFullName']?.toString();
      final email = map['email']?.toString();
      final bio = map['bio']?.toString();
      final cityIdRaw = map['cityId'];
      final cityId = cityIdRaw is num
          ? cityIdRaw.toInt()
          : int.tryParse('${cityIdRaw ?? ''}');
      return (
        role: role,
        fullName: fullName,
        phone: phone,
        avatarUrl: (avatar == null || avatar.isEmpty) ? null : avatar,
        electoralDistrict:
            (district == null || district.isEmpty) ? null : district,
        representationPeriod:
            (period == null || period.isEmpty) ? null : period,
        province: (province == null || province.isEmpty) ? null : province,
        cityName: (cityName == null || cityName.isEmpty) ? null : cityName,
        supervisorFullName:
            (supervisor == null || supervisor.isEmpty) ? null : supervisor,
        email: (email == null || email.isEmpty) ? null : email,
        bio: (bio == null || bio.isEmpty) ? null : bio,
        cityId: (cityId != null && cityId > 0) ? cityId : null,
      );
    } catch (_) {
      return null;
    }
  }

  static Future<bool> hasAccessToken() async {
    final token = await accessToken();
    return token != null && token.isNotEmpty;
  }

  static Future<void> clearSession() async {
    final prefs = await _prefs;
    await prefs.remove(_accessTokenKey);
    await prefs.remove(_refreshTokenKey);
    await prefs.remove(_sessionUserKey);
  }
}
