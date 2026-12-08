import 'package:google_sign_in/google_sign_in.dart';
import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/network/api_client.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/features/auth/data/auth_session_storage.dart';
import 'package:parlink/features/auth/domain/models/auth_models.dart';

/// Web OAuth client ID from Firebase (serverClientId / ID token audience).
const String kGoogleServerClientId =
    '161391832275-qqmnbcs450fa1989ahc45khfnd3sngtb.apps.googleusercontent.com';

class AuthRepository {
  AuthRepository({
    ApiClient? apiClient,
    AuthSessionStorage? storage,
  })  : _api = apiClient ?? AppServices.apiClient,
        _storage = storage ?? AppServices.sessionStorage;

  final ApiClient _api;
  final AuthSessionStorage _storage;
  static bool _googleInitialized = false;

  Future<void> _ensureGoogleInitialized() async {
    if (_googleInitialized) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: kGoogleServerClientId,
    );
    _googleInitialized = true;
  }

  Future<bool> hasValidSession() async {
    if (!await _storage.hasSession()) {
      return false;
    }
    try {
      await _api.get('/api/auth/me');
      return true;
    } on ApiException catch (error) {
      if (error.code == 'UNAUTHORIZED' || error.statusCode == 401) {
        await _storage.clear();
        return false;
      }
      return true;
    } on Object catch (_) {
      return true;
    }
  }

  Future<AuthUser?> cachedUser() => _storage.readCachedUser();

  Future<AuthUser?> fetchCurrentUser() async {
    final data = await _api.get('/api/auth/me');
    final userJson = data['user'] as Map<String, dynamic>?;
    if (userJson == null) {
      return null;
    }
    final user = AuthUser.fromJson(userJson);
    await _storage.saveUser(user);
    return user;
  }

  Future<void> sendOtp({
    required String phoneNumber,
    String purpose = 'login',
  }) async {
    await _api.post(
      '/api/auth/otp/send',
      body: {'phoneNumber': phoneNumber, 'purpose': purpose},
      skipAuth: true,
    );
  }

  Future<OtpVerifyResult> verifyOtp({
    required String phoneNumber,
    required String code,
    String purpose = 'login',
  }) async {
    final data = await _api.post(
      '/api/auth/otp/verify',
      body: {
        'phoneNumber': phoneNumber,
        'code': code,
        'purpose': purpose,
      },
      skipAuth: true,
    );
    if (data['needsRegistration'] == true) {
      return OtpVerifyResult(
        needsRegistration: true,
        registrationToken: data['registrationToken'] as String,
        phoneNumber: phoneNumber,
      );
    }
    final user = AuthUser.fromJson(data['user'] as Map<String, dynamic>);
    await _storage.saveSession(
      accessToken: data['accessToken'] as String,
      refreshToken: data['refreshToken'] as String,
      user: user,
    );
    return OtpVerifyResult(user: user);
  }

  Future<AuthUser> completeRegistration({
    required String registrationToken,
    required String firstName,
    required String lastName,
    required int cityId,
    String? role,
    String? organization,
    String? jobTitle,
    String? focusArea,
  }) async {
    final data = await _api.post(
      '/api/auth/register/complete',
      body: {
        'registrationToken': registrationToken,
        'firstName': firstName,
        'lastName': lastName,
        'cityId': cityId,
        if (role != null) 'role': role,
        if (role != null) 'sharafRole': role,
        if (organization != null && organization.isNotEmpty) 'organization': organization,
        if (jobTitle != null && jobTitle.isNotEmpty) 'jobTitle': jobTitle,
        if (focusArea != null && focusArea.isNotEmpty) 'focusArea': focusArea,
      },
      skipAuth: true,
    );
    final user = AuthUser.fromJson(data['user'] as Map<String, dynamic>);
    await _storage.saveSession(
      accessToken: data['accessToken'] as String,
      refreshToken: data['refreshToken'] as String,
      user: user,
    );
    return user;
  }

  Future<GoogleSignInResult> signInWithGoogle() async {
    await _ensureGoogleInitialized();

    final account = await GoogleSignIn.instance.authenticate();
    final idToken = account.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw ApiException(
        code: 'GOOGLE_TOKEN_MISSING',
        message: 'توکن گوگل دریافت نشد. دوباره تلاش کنید.',
      );
    }

    final data = await _api.post(
      '/api/auth/google',
      body: {'idToken': idToken},
      skipAuth: true,
    );

    if (data['needsRegistration'] == true) {
      final prefillJson = data['prefill'] as Map<String, dynamic>? ?? {};
      return GoogleSignInResult(
        needsRegistration: true,
        registrationToken: data['registrationToken'] as String?,
        prefill: RegistrationPrefill(
          firstName: prefillJson['firstName'] as String? ?? '',
          lastName: prefillJson['lastName'] as String? ?? '',
          email: prefillJson['email'] as String?,
        ),
      );
    }

    final user = AuthUser.fromJson(data['user'] as Map<String, dynamic>);
    await _storage.saveSession(
      accessToken: data['accessToken'] as String,
      refreshToken: data['refreshToken'] as String,
      user: user,
    );
    return GoogleSignInResult(user: user);
  }

  Future<AuthUser> completeGoogleRegistration({
    required String registrationToken,
    required String firstName,
    required String lastName,
    required int cityId,
  }) async {
    final data = await _api.post(
      '/api/auth/google/complete',
      body: {
        'registrationToken': registrationToken,
        'firstName': firstName,
        'lastName': lastName,
        'cityId': cityId,
      },
      skipAuth: true,
    );
    final user = AuthUser.fromJson(data['user'] as Map<String, dynamic>);
    await _storage.saveSession(
      accessToken: data['accessToken'] as String,
      refreshToken: data['refreshToken'] as String,
      user: user,
    );
    return user;
  }

  /// Send OTP to attach a phone number to the authenticated account.
  Future<void> sendLinkPhoneOtp({required String phoneNumber}) async {
    await _api.post(
      '/api/auth/phone/send',
      body: {'phoneNumber': phoneNumber},
    );
  }

  /// Verify OTP and attach phone to the authenticated account.
  Future<AuthUser> verifyLinkPhone({
    required String phoneNumber,
    required String code,
  }) async {
    final data = await _api.post(
      '/api/auth/phone/verify',
      body: {
        'phoneNumber': phoneNumber,
        'code': code,
      },
    );
    final user = AuthUser.fromJson(data['user'] as Map<String, dynamic>);
    await _storage.saveUser(user);
    return user;
  }

  /// Send OTP to change an already-linked phone number.
  Future<void> sendChangePhoneOtp({required String phoneNumber}) async {
    await _api.post(
      '/api/auth/phone/change/send',
      body: {'phoneNumber': phoneNumber},
    );
  }

  /// Verify OTP and replace the phone number on the authenticated account.
  Future<AuthUser> verifyChangePhone({
    required String phoneNumber,
    required String code,
  }) async {
    final data = await _api.post(
      '/api/auth/phone/change/verify',
      body: {
        'phoneNumber': phoneNumber,
        'code': code,
      },
    );
    final user = AuthUser.fromJson(data['user'] as Map<String, dynamic>);
    await _storage.saveUser(user);
    return user;
  }

  Future<List<ProvinceOption>> fetchProvinces() async {
    final data = await _api.get('/api/provinces', skipAuth: true);
    final list = data['provinces'] as List<dynamic>? ?? [];
    return list
        .map((e) => ProvinceOption.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<CityOption>> fetchCities({required int provinceId}) async {
    final data = await _api.get(
      '/api/cities?provinceId=$provinceId',
      skipAuth: true,
    );
    final list = data['cities'] as List<dynamic>? ?? [];
    return list
        .map((e) => CityOption.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> logout() async {
    final refresh = await _storage.readRefreshToken();
    try {
      if (refresh != null) {
        await _api.post('/api/auth/logout', body: {'refreshToken': refresh});
      }
    } on Object catch (_) {}
    try {
      await GoogleSignIn.instance.signOut();
    } on Object catch (_) {}
    await _storage.clear();
  }
}

class OtpVerifyResult {
  OtpVerifyResult({
    this.user,
    this.needsRegistration = false,
    this.registrationToken,
    this.phoneNumber,
  });

  final AuthUser? user;
  final bool needsRegistration;
  final String? registrationToken;
  final String? phoneNumber;
}

class GoogleSignInResult {
  GoogleSignInResult({
    this.user,
    this.needsRegistration = false,
    this.registrationToken,
    this.prefill = const RegistrationPrefill(),
  });

  final AuthUser? user;
  final bool needsRegistration;
  final String? registrationToken;
  final RegistrationPrefill prefill;
}
