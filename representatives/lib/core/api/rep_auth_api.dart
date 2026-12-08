import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:parlink_representatives/core/api/api_config.dart';
import 'package:parlink_representatives/core/prefs/app_prefs.dart';

/// نتیجهٔ ورود با نام کاربری و رمز عبور.
enum PasswordLoginStatus {
  success,
  invalidCredentials,
  serverUnavailable,
}

/// دادهٔ موفق یا نوع خطا برای مرحلهٔ اول ورود.
typedef PasswordLoginResult = ({
  PasswordLoginStatus status,
  String? phone,
  String? phoneHint,
  String? username,
  String? message,
});

/// ورود نماینده / مسئول دفتر با نام کاربری + رمز عبور و سپس OTP.
abstract final class RepAuthApi {
  static String get _baseUrl => ApiConfig.baseUrl;

  static Future<void> _saveUserCache(RepSessionUser user) {
    return AppPrefs.saveSessionUser(user);
  }

  /// مرحله ۱: اعتبارسنجی یوزرنیم/رمز و درخواست OTP برای موبایل حساب.
  static Future<PasswordLoginResult> loginWithPassword({
    required String username,
    required String password,
  }) async {
    if (ApiConfig.inTest) {
      return (
        status: PasswordLoginStatus.serverUnavailable,
        phone: null,
        phoneHint: null,
        username: null,
        message: null,
      );
    }

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final data = await _postJson(client, '/api/auth/password/login', {
        'username': username.trim(),
        'password': password,
      });
      final phone = (data['phoneNumber'] ?? '').toString();
      if (phone.isEmpty) {
        return (
          status: PasswordLoginStatus.serverUnavailable,
          phone: null,
          phoneHint: null,
          username: null,
          message: null,
        );
      }
      return (
        status: PasswordLoginStatus.success,
        phone: phone,
        phoneHint: (data['phoneHint'] ?? phone).toString(),
        username: (data['username'] ?? username).toString(),
        message: data['message']?.toString(),
      );
    } on _AuthHttpException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403 || e.statusCode == 400) {
        return (
          status: PasswordLoginStatus.invalidCredentials,
          phone: null,
          phoneHint: null,
          username: null,
          message: e.message,
        );
      }
      return (
        status: PasswordLoginStatus.serverUnavailable,
        phone: null,
        phoneHint: null,
        username: null,
        message: null,
      );
    } on SocketException {
      return (
        status: PasswordLoginStatus.serverUnavailable,
        phone: null,
        phoneHint: null,
        username: null,
        message: null,
      );
    } on TimeoutException {
      return (
        status: PasswordLoginStatus.serverUnavailable,
        phone: null,
        phoneHint: null,
        username: null,
        message: null,
      );
    } on HttpException {
      return (
        status: PasswordLoginStatus.serverUnavailable,
        phone: null,
        phoneHint: null,
        username: null,
        message: null,
      );
    } on Object {
      return (
        status: PasswordLoginStatus.serverUnavailable,
        phone: null,
        phoneHint: null,
        username: null,
        message: null,
      );
    } finally {
      client.close(force: true);
    }
  }

  /// مرحله ۲: تأیید OTP پس از ورود با رمز.
  static Future<RepSessionUser?> verifyPasswordOtp({
    required String username,
    required String phone,
    required String code,
  }) async {
    if (ApiConfig.inTest) return null;

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final verified = await _postJson(client, '/api/auth/password/verify-otp', {
        'username': username.trim(),
        'phoneNumber': phone,
        'code': code,
      });
      final user = _parseUser(verified, fallbackPhone: phone);
      if (user != null) {
        await _persistSession(verified, user);
      }
      return user;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// مسیر قدیمی OTP مستقیم (برای دمو / سازگاری).
  static Future<RepSessionUser?> loginWithOtp({
    required String phone,
    String code = '12345',
  }) async {
    if (ApiConfig.inTest) return null;

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      await _postJson(client, '/api/auth/otp/send', {'phoneNumber': phone});
      final verified = await _postJson(client, '/api/auth/otp/verify', {
        'phoneNumber': phone,
        'code': code,
      });
      final user = _parseUser(verified, fallbackPhone: phone);
      if (user != null) {
        await _persistSession(verified, user);
      }
      return user;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  /// بازیابی نشست ذخیره‌شده؛ در صورت انقضای access، refresh می‌کند.
  /// اگر شبکه قطع باشد ولی کش معتبر باشد، همان را برمی‌گرداند.
  static Future<RepSessionUser?> tryRestoreSession() async {
    if (ApiConfig.inTest) return null;

    final hasToken = await AppPrefs.hasAccessToken();
    final cached = await AppPrefs.sessionUser();
    if (!hasToken && cached == null) return null;

    // اگر فقط کش داریم (توکن خالی) قابل اعتماد نیست.
    if (!hasToken) return null;

    try {
      final me = await _fetchMe();
      if (me != null) {
        await _saveUserCache(me);
        return me;
      }
      // پاسخ نامعتبر ولی کش داریم — از کش استفاده کن.
      if (cached != null) return cached;
    } on _AuthHttpException catch (e) {
      if (e.statusCode == 401 || e.statusCode == 403) {
        final refreshed = await _refreshTokens();
        if (refreshed) {
          try {
            final me = await _fetchMe();
            if (me != null) {
              await _saveUserCache(me);
              return me;
            }
          } catch (_) {}
        }
        await AppPrefs.clearSession();
        return null;
      }
      if (cached != null) return cached;
    } on Object {
      if (cached != null) return cached;
    }

    return cached;
  }

  static Future<void> clearSession() => AppPrefs.clearSession();

  /// تغییر رمز عبور حساب.
  static Future<({bool ok, String? message})> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (ApiConfig.inTest) {
      return (ok: false, message: 'در حالت تست در دسترس نیست.');
    }
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) {
      return (ok: false, message: 'نشست منقضی شده است. دوباره وارد شوید.');
    }
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      await _postJsonAuthed(
        client,
        '/api/auth/password/change',
        token: token,
        body: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        },
      );
      return (ok: true, message: 'رمز عبور با موفقیت تغییر کرد.');
    } on _AuthHttpException catch (e) {
      return (ok: false, message: e.message ?? 'تغییر رمز ناموفق بود.');
    } catch (_) {
      return (ok: false, message: 'ارتباط با سرور برقرار نشد.');
    } finally {
      client.close(force: true);
    }
  }

  /// به‌روزرسانی پروفایل (نام، ایمیل، بیو، شهر).
  static Future<({bool ok, String? message, RepSessionUser? user})> updateProfile({
    required String firstName,
    required String lastName,
    String? email,
    String? bio,
    int? cityId,
  }) async {
    if (ApiConfig.inTest) {
      return (ok: false, message: 'در حالت تست در دسترس نیست.', user: null);
    }
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) {
      return (ok: false, message: 'نشست منقضی شده است.', user: null);
    }
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final body = <String, dynamic>{
        'firstName': firstName,
        'lastName': lastName,
      };
      if (email != null) body['email'] = email;
      if (bio != null) body['bio'] = bio;
      if (cityId != null && cityId > 0) body['cityId'] = cityId;

      final data = await _putJsonAuthed(
        client,
        '/api/profile',
        token: token,
        body: body,
      );
      // پاسخ profile معمولاً فیلدهای کاربر را مستقیم یا زیر profile می‌دهد
      final profile = data['profile'] is Map
          ? Map<String, dynamic>.from(data['profile'] as Map)
          : data;
      final asUser = <String, dynamic>{
        'user': {
          'role': (await AppPrefs.sessionUser())?.role ?? 'representative',
          'firstName': profile['firstName'] ?? firstName,
          'lastName': profile['lastName'] ?? lastName,
          'phoneNumber':
              profile['phoneNumber'] ?? (await AppPrefs.sessionUser())?.phone,
          'email': profile['email'] ?? email,
          'bio': profile['bio'] ?? bio,
          'cityId': profile['cityId'] ?? cityId,
          'cityName': profile['cityName'],
          'province': profile['province'],
          'electoralDistrict': profile['electoralDistrict'] ??
              (await AppPrefs.sessionUser())?.electoralDistrict,
          'representationPeriod': profile['representationPeriod'] ??
              (await AppPrefs.sessionUser())?.representationPeriod,
          'avatarUrl': profile['avatarUrl'] ??
              (await AppPrefs.sessionUser())?.avatarUrl,
          'supervisorFullName':
              (await AppPrefs.sessionUser())?.supervisorFullName,
        },
      };
      final parsed = _parseUser(asUser, fallbackPhone: '');
      if (parsed != null) {
        await _saveUserCache(parsed);
      }
      return (ok: true, message: 'اطلاعات ذخیره شد.', user: parsed);
    } on _AuthHttpException catch (e) {
      return (ok: false, message: e.message ?? 'ذخیره ناموفق بود.', user: null);
    } catch (_) {
      return (ok: false, message: 'ارتباط با سرور برقرار نشد.', user: null);
    } finally {
      client.close(force: true);
    }
  }

  /// ارسال OTP برای تغییر شماره تماس.
  static Future<bool> sendChangePhoneOtp(String phone) async {
    if (ApiConfig.inTest) return false;
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return false;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      await _postJsonAuthed(
        client,
        '/api/auth/phone/change/send',
        token: token,
        body: {'phoneNumber': phone},
      );
      return true;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  static Future<bool> verifyChangePhone({
    required String phone,
    required String code,
  }) async {
    if (ApiConfig.inTest) return false;
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return false;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final data = await _postJsonAuthed(
        client,
        '/api/auth/phone/change/verify',
        token: token,
        body: {'phoneNumber': phone, 'code': code},
      );
      final user = _parseUser(data, fallbackPhone: phone);
      if (user != null) {
        await _saveUserCache(user);
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  static Future<RepSessionUser?> _fetchMe() async {
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return null;

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final data = await _getJson(client, '/api/auth/me', token: token);
      return _parseUser(data, fallbackPhone: '');
    } finally {
      client.close(force: true);
    }
  }

  static Future<bool> _refreshTokens() async {
    final refresh = await AppPrefs.refreshToken();
    if (refresh == null || refresh.isEmpty) return false;

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final data = await _postJson(client, '/api/auth/refresh', {
        'refreshToken': refresh,
      });
      final access = (data['accessToken'] ?? '').toString();
      final nextRefresh = (data['refreshToken'] ?? '').toString();
      if (access.isEmpty) return false;
      await AppPrefs.setAccessToken(access);
      if (nextRefresh.isNotEmpty) {
        await AppPrefs.setRefreshToken(nextRefresh);
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      client.close(force: true);
    }
  }

  static Future<void> _persistSession(
    Map<String, dynamic> verified,
    RepSessionUser user,
  ) async {
    final access = (verified['accessToken'] ?? '').toString();
    final refresh = (verified['refreshToken'] ?? '').toString();
    if (access.isNotEmpty) await AppPrefs.setAccessToken(access);
    if (refresh.isNotEmpty) await AppPrefs.setRefreshToken(refresh);
    await _saveUserCache(user);
  }

  static RepSessionUser? _parseUser(
    Map<String, dynamic> verified, {
    required String fallbackPhone,
  }) {
    final user = verified['user'];
    if (user is! Map) return null;
    final map = Map<String, dynamic>.from(user);
    final role = (map['role'] ?? '').toString();
    if (role != 'representative' && role != 'office_chief' && role != 'council_member') return null;
    final first = (map['firstName'] ?? '').toString();
    final last = (map['lastName'] ?? '').toString();
    final fullNameFromParts = '$first $last'.trim();
    final fullNameField = (map['fullName'] ?? '').toString().trim();
    final name = fullNameFromParts.isNotEmpty
        ? fullNameFromParts
        : (fullNameField.isNotEmpty ? fullNameField : 'کاربر پارلینک');
    final phone = (map['phoneNumber'] ?? fallbackPhone).toString();
    if (phone.isEmpty) return null;
    final avatarRaw = (map['avatarUrl'] ?? map['photoUrl'] ?? '').toString();
    final district = (map['electoralDistrict'] ?? '').toString().trim();
    final period = (map['representationPeriod'] ?? '').toString().trim();
    final province = (map['province'] ?? '').toString().trim();
    final cityName = (map['cityName'] ?? map['city'] ?? '').toString().trim();
    final supervisor = (map['supervisorFullName'] ?? '').toString().trim();
    final email = (map['email'] ?? '').toString().trim();
    final bio = (map['bio'] ?? '').toString().trim();
    final cityIdRaw = map['cityId'];
    final cityId = cityIdRaw is num
        ? cityIdRaw.toInt()
        : int.tryParse('${cityIdRaw ?? ''}');
    return (
      role: role,
      fullName: name,
      phone: phone,
      avatarUrl: ApiConfig.resolveMediaUrl(avatarRaw),
      electoralDistrict: district.isEmpty ? null : district,
      representationPeriod: period.isEmpty ? null : period,
      province: province.isEmpty ? null : province,
      cityName: cityName.isEmpty ? null : cityName,
      supervisorFullName: supervisor.isEmpty ? null : supervisor,
      email: email.isEmpty ? null : email,
      bio: bio.isEmpty ? null : bio,
      cityId: (cityId != null && cityId > 0) ? cityId : null,
    );
  }

  static Future<Map<String, dynamic>> _getJson(
    HttpClient client,
    String path, {
    required String token,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    final request = await client.getUrl(uri).timeout(const Duration(seconds: 5));
    request.headers.set(HttpHeaders.acceptHeader, 'application/json; charset=utf-8');
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    final response = await request.close().timeout(const Duration(seconds: 8));
    final raw = await response.transform(utf8.decoder).join();
    if (response.statusCode >= 400) {
      throw _AuthHttpException(response.statusCode);
    }
    return _unwrapPayload(raw);
  }

  /// آپلود آواتار پروفایل (`POST /api/profile/avatar`).
  static Future<({bool ok, String? message, String? avatarUrl})> uploadAvatar(
    File file,
  ) async {
    if (ApiConfig.inTest) {
      return (ok: false, message: 'در حالت تست در دسترس نیست.', avatarUrl: null);
    }
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) {
      return (ok: false, message: 'نشست منقضی شده است.', avatarUrl: null);
    }
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$_baseUrl/api/profile/avatar'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';
      request.files.add(
        await http.MultipartFile.fromPath('avatar', file.path),
      );
      final streamed = await request.send().timeout(const Duration(seconds: 30));
      final raw = await streamed.stream.bytesToString();
      if (streamed.statusCode >= 400) {
        String? message;
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map) {
            message = (decoded['message'] ?? decoded['error'])?.toString();
          }
        } catch (_) {}
        return (
          ok: false,
          message: message ?? 'آپلود تصویر ناموفق بود.',
          avatarUrl: null,
        );
      }
      final data = _unwrapPayload(raw);
      final profile = data['profile'] is Map
          ? Map<String, dynamic>.from(data['profile'] as Map)
          : data;
      final avatarRaw = (profile['avatarUrl'] ?? '').toString();
      final avatarUrl = ApiConfig.resolveMediaUrl(avatarRaw);
      final cached = await AppPrefs.sessionUser();
      if (cached != null && avatarUrl != null) {
        await _saveUserCache((
          role: cached.role,
          fullName: cached.fullName,
          phone: cached.phone,
          avatarUrl: avatarUrl,
          electoralDistrict: cached.electoralDistrict,
          representationPeriod: cached.representationPeriod,
          province: cached.province,
          cityName: cached.cityName,
          supervisorFullName: cached.supervisorFullName,
          email: cached.email,
          bio: cached.bio,
          cityId: cached.cityId,
        ));
      }
      return (ok: true, message: null, avatarUrl: avatarUrl);
    } on Object {
      return (ok: false, message: 'آپلود تصویر ناموفق بود.', avatarUrl: null);
    }
  }

  static Future<Map<String, dynamic>> _postJson(
    HttpClient client,
    String path,
    Map<String, dynamic> body,
  ) async {
    final uri = Uri.parse('$_baseUrl$path');
    final request = await client.postUrl(uri).timeout(const Duration(seconds: 5));
    request.headers.set(HttpHeaders.contentTypeHeader, 'application/json; charset=utf-8');
    request.headers.set(HttpHeaders.acceptHeader, 'application/json; charset=utf-8');
    request.add(utf8.encode(jsonEncode(body)));
    final response = await request.close().timeout(const Duration(seconds: 8));
    final raw = await response.transform(utf8.decoder).join();
    if (response.statusCode >= 400) {
      String? message;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          message = (decoded['message'] ?? decoded['error'])?.toString();
        }
      } catch (_) {}
      throw _AuthHttpException(response.statusCode, message);
    }
    return _unwrapPayload(raw);
  }

  static Future<Map<String, dynamic>> _postJsonAuthed(
    HttpClient client,
    String path, {
    required String token,
    required Map<String, dynamic> body,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    final request = await client.postUrl(uri).timeout(const Duration(seconds: 5));
    request.headers.set(HttpHeaders.contentTypeHeader, 'application/json; charset=utf-8');
    request.headers.set(HttpHeaders.acceptHeader, 'application/json; charset=utf-8');
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    request.add(utf8.encode(jsonEncode(body)));
    final response = await request.close().timeout(const Duration(seconds: 8));
    final raw = await response.transform(utf8.decoder).join();
    if (response.statusCode >= 400) {
      String? message;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          message = (decoded['message'] ?? decoded['error'])?.toString();
        }
      } catch (_) {}
      throw _AuthHttpException(response.statusCode, message);
    }
    return _unwrapPayload(raw);
  }

  static Future<Map<String, dynamic>> _putJsonAuthed(
    HttpClient client,
    String path, {
    required String token,
    required Map<String, dynamic> body,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    final request = await client.putUrl(uri).timeout(const Duration(seconds: 5));
    request.headers.set(HttpHeaders.contentTypeHeader, 'application/json; charset=utf-8');
    request.headers.set(HttpHeaders.acceptHeader, 'application/json; charset=utf-8');
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    request.add(utf8.encode(jsonEncode(body)));
    final response = await request.close().timeout(const Duration(seconds: 8));
    final raw = await response.transform(utf8.decoder).join();
    if (response.statusCode >= 400) {
      String? message;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          message = (decoded['message'] ?? decoded['error'])?.toString();
          final errors = decoded['errors'];
          if (errors is Map && errors.isNotEmpty) {
            final first = errors.values.first;
            if (first is List && first.isNotEmpty) {
              message = first.first.toString();
            }
          }
        }
      } catch (_) {}
      throw _AuthHttpException(response.statusCode, message);
    }
    return _unwrapPayload(raw);
  }

  static Map<String, dynamic> _unwrapPayload(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) throw StateError('bad json');
    final map = Map<String, dynamic>.from(decoded);
    final nested = map['data'];
    if (nested is Map) return Map<String, dynamic>.from(nested);
    return map;
  }
}

class _AuthHttpException implements Exception {
  const _AuthHttpException(this.statusCode, [this.message]);

  final int statusCode;
  final String? message;
}
