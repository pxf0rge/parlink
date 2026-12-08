import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/config/api_config.dart';
import 'package:parlink/core/datetime/jalali_dates.dart';
import 'package:parlink/core/network/api_client.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/features/auth/data/auth_session_storage.dart';
import 'package:parlink/features/media/domain/media_models.dart';

/// دسترسی بخش «رسانه» به بک‌اند پارلینک.
///
/// فهرست رسانه‌های تأییدشده و پروفایل هر رسانه عمومی است؛ ثبت‌نام، «وضعیت من»
/// و تغییر وضعیت (تأیید دمو) نیازمند نشست کاربر است. همه‌ی خطاها به فراخواننده
/// برمی‌گردد تا استور با داده‌ی محلی به کار ادامه دهد.
class MediaRepository {
  MediaRepository({ApiClient? apiClient})
      : _api = apiClient ?? AppServices.apiClient;

  final ApiClient _api;

  static const Duration _timeout = Duration(seconds: 6);

  Future<List<MediaOrganization>> fetchVerified() async {
    final data = await _api.get('/api/media', skipAuth: true).timeout(_timeout);
    final list = data['media'] as List<dynamic>? ?? const [];
    return list.whereType<Map<String, dynamic>>().map(_orgFromJson).toList();
  }

  /// پروفایل کامل یک رسانه همراه با محتوای اخیر آن.
  Future<({MediaOrganization organization, List<MediaPost> posts})> fetchDetail(
    int remoteId,
  ) async {
    // با توکن (در صورت وجود) تا likedByMe برگردد.
    final data = await _api.get('/api/media/$remoteId').timeout(_timeout);
    final orgJson = data['media'] as Map<String, dynamic>? ?? const {};
    final postsRaw = orgJson['posts'] as List<dynamic>? ?? const [];
    final org = _orgFromJson(orgJson);
    final posts = postsRaw
        .whereType<Map<String, dynamic>>()
        .map((p) => _postFromJson(p, org))
        .toList();
    return (organization: org, posts: posts);
  }

  /// «وضعیت حساب رسانه من» — در صورت نداشتن حساب ثبت‌نامی، null برمی‌گردد.
  Future<MediaRegistration?> fetchMyRegistration() async {
    final data = await _api.get('/api/media/me').timeout(_timeout);
    final reg = data['registration'];
    if (reg is! Map<String, dynamic> || reg.isEmpty) return null;
    return _registrationFromJson(reg);
  }

  Future<MediaRegistration> register({
    required String name,
    required MediaType type,
    required String managerName,
    required String province,
    required String city,
    required String licenseNumber,
    required String licenseIssuer,
    required String licenseExpiry,
    String description = '',
    File? logoFile,
    File? licenseFile,
  }) async {
    Map<String, dynamic> data;
    final hasLogo = logoFile != null && await logoFile.exists();
    final hasLicense = licenseFile != null && await licenseFile.exists();

    if (hasLogo || hasLicense) {
      final token = await AuthSessionStorage().readAccessToken();
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/media/register');
      final request = http.MultipartRequest('POST', uri);
      if (token != null && token.isNotEmpty) {
        request.headers['Authorization'] = 'Bearer $token';
      }
      request.headers['Accept'] = 'application/json; charset=utf-8';
      request.fields.addAll({
        'name': name,
        'mediaType': _mediaTypeKey(type),
        'responsibleName': managerName,
        'province': province,
        'city': city,
        'licenseNumber': licenseNumber,
        'licenseIssuer': licenseIssuer,
        'licenseExpiry': licenseExpiry,
        'description': description,
      });
      if (hasLogo) {
        request.files.add(
          await http.MultipartFile.fromPath('logo', logoFile.path),
        );
      }
      if (hasLicense) {
        request.files.add(
          await http.MultipartFile.fromPath('license', licenseFile.path),
        );
      }
      final streamed = await request.send().timeout(_timeout);
      final response = await http.Response.fromStream(streamed);
      final responseBody = utf8.decode(response.bodyBytes);
      Map<String, dynamic>? raw;
      if (responseBody.isNotEmpty) {
        final decoded = jsonDecode(responseBody);
        if (decoded is Map<String, dynamic>) raw = decoded;
      }
      if (response.statusCode >= 400 || raw == null || raw['success'] == false) {
        throw ApiException(
          code: raw?['code']?.toString() ?? 'REGISTRATION_FAILED',
          message: raw?['message']?.toString() ?? 'خطا در ثبت‌نام رسانه.',
          statusCode: response.statusCode,
          errors: raw?['errors'] is Map<String, dynamic>
              ? raw!['errors'] as Map<String, dynamic>
              : const {},
        );
      }
      data = raw;
    } else {
      data = await _api.post(
        '/api/media/register',
        body: {
          'name': name,
          'mediaType': _mediaTypeKey(type),
          'responsibleName': managerName,
          'province': province,
          'city': city,
          'licenseNumber': licenseNumber,
          'licenseIssuer': licenseIssuer,
          'licenseExpiry': licenseExpiry,
          'description': description,
        },
      ).timeout(_timeout);
    }
    final reg = data['registration'] as Map<String, dynamic>? ?? const {};
    return _registrationFromJson(reg);
  }

  /// تغییر وضعیت توسط مالک (فاز دمو: تأیید رسانه).
  Future<MediaRegistration> review(int remoteId, MediaVerificationStatus status) async {
    final data = await _api.post(
      '/api/media/$remoteId/review',
      body: {'status': _statusKey(status)},
    ).timeout(_timeout);
    final reg = data['registration'] as Map<String, dynamic>? ?? const {};
    return _registrationFromJson(reg);
  }

  /// انتشار گزارش توسط رسانه تأییدشده.
  Future<MediaPost> createPost({
    required int mediaRemoteId,
    required String body,
  }) async {
    final data = await _api
        .post(
          '/api/media/$mediaRemoteId/posts',
          body: {'body': body},
        )
        .timeout(_timeout);
    final j = data['post'] as Map<String, dynamic>? ?? {};
    final createdAt = DateTime.tryParse(
          (j['createdAt'] ?? '').toString().replaceFirst(' ', 'T'),
        ) ??
        DateTime.now();
    return MediaPost(
      id: 'post-${j['id']}',
      mediaId: 'media-$mediaRemoteId',
      mediaName: (j['mediaName'] ?? '').toString(),
      body: (j['body'] ?? body).toString(),
      dateLabel: JalaliDates.format(createdAt),
      city: (j['city'] ?? '').toString(),
      likes: (j['likes'] as num?)?.toInt() ?? 0,
      likedByMe: j['likedByMe'] == true,
      verified: j['verified'] != false,
    );
  }

  Future<({bool liked, int likes})> toggleLike(int postRemoteId) async {
    final data = await _api
        .post('/api/media/posts/$postRemoteId/like')
        .timeout(_timeout);
    return (
      liked: data['liked'] == true,
      likes: (data['likes'] as num?)?.toInt() ?? 0,
    );
  }

  MediaOrganization _orgFromJson(Map<String, dynamic> j) {
    final remoteId = (j['id'] as num?)?.toInt();
    final status = (j['verificationStatus'] ?? 'pending').toString();
    final verifiedFlag = j['verified'];
    final rawLogo = (j['logoPath'] ?? j['logoUrl'])?.toString();
    String? logoUrl;
    if (rawLogo != null && rawLogo.isNotEmpty) {
      if (rawLogo.startsWith('http://') || rawLogo.startsWith('https://')) {
        logoUrl = rawLogo;
      } else {
        final base = ApiConfig.baseUrl.replaceAll(RegExp(r'/+$'), '');
        final path = rawLogo.startsWith('/') ? rawLogo : '/$rawLogo';
        logoUrl = '$base$path';
      }
    }

    final rawLicense = (j['licensePath'] ?? j['licenseUrl'])?.toString();
    String? licenseUrl;
    if (rawLicense != null && rawLicense.isNotEmpty) {
      if (rawLicense.startsWith('http://') || rawLicense.startsWith('https://')) {
        licenseUrl = rawLicense;
      } else {
        final base = ApiConfig.baseUrl.replaceAll(RegExp(r'/+$'), '');
        final path = rawLicense.startsWith('/') ? rawLicense : '/$rawLicense';
        licenseUrl = '$base$path';
      }
    }

    return MediaOrganization(
      id: 'media-$remoteId',
      name: (j['name'] ?? '').toString(),
      type: _mediaTypeFromKey((j['mediaType'] ?? 'other').toString()),
      province: (j['province'] ?? '').toString(),
      city: (j['city'] ?? '').toString(),
      managerName: (j['responsibleName'] ?? '').toString(),
      licenseNumber: (j['licenseNumber'] ?? '').toString(),
      licenseIssuer: (j['licenseIssuer'] ?? '').toString(),
      licenseExpiryLabel: (j['licenseExpiry'] ?? '').toString(),
      licensePath: licenseUrl,
      description: (j['description'] ?? '').toString(),
      logoUrl: logoUrl,
      verified: verifiedFlag is bool ? verifiedFlag : status == 'approved',
      postsCount: (j['postsCount'] as num?)?.toInt() ?? 0,
      remoteId: remoteId,
    );
  }

  MediaPost _postFromJson(Map<String, dynamic> j, MediaOrganization org) {
    final createdAt = DateTime.tryParse(
          (j['createdAt'] ?? '').toString().replaceFirst(' ', 'T'),
        ) ??
        DateTime.now();
    return MediaPost(
      id: 'post-${j['id']}',
      mediaId: org.id,
      mediaName: (j['mediaName'] ?? org.name).toString(),
      mediaLogoUrl: org.logoUrl,
      body: (j['body'] ?? '').toString(),
      dateLabel: JalaliDates.format(createdAt),
      city: (j['city'] ?? org.city).toString(),
      likes: (j['likes'] as num?)?.toInt() ?? 0,
      likedByMe: j['likedByMe'] == true,
      verified: org.verified || j['verified'] == true,
    );
  }

  MediaRegistration _registrationFromJson(Map<String, dynamic> j) {
    final orgMap = j['organization'] as Map<String, dynamic>?;
    final org = _orgFromJson(
      orgMap ?? j,
    );
    final submittedRaw = (j['submittedDate'] ?? j['createdAt'] ?? orgMap?['createdAt'] ?? '').toString();
    final submitted = DateTime.tryParse(submittedRaw.replaceFirst(' ', 'T'));
    final licenseDoc = (j['licenseDocumentLabel'] ?? j['licensePath'] ?? orgMap?['licensePath'] ?? '').toString();
    final statusStr = (j['status'] ?? j['verificationStatus'] ?? orgMap?['verificationStatus'] ?? 'pending').toString();
    final note = (j['statusNote'] ?? j['note'] ?? orgMap?['statusNote'] ?? orgMap?['note'] ?? '').toString().trim();
    return MediaRegistration(
      organization: org,
      status: _statusFromKey(statusStr),
      submittedDateLabel:
          submitted != null ? JalaliDates.format(submitted) : '—',
      licenseDocumentLabel: licenseDoc.isNotEmpty ? licenseDoc : (org.licensePath != null ? 'پروانه-فعالیت' : '—'),
      licenseDocumentUrl: org.licensePath,
      statusNote: note,
    );
  }

  // ------------------------------------------------------------------------
  // مصاحبه/دیدار رسانه با نماینده
  // ------------------------------------------------------------------------

  /// فهرست صفحات عمومی نمایندگان — برای انتخاب در فرم مصاحبه.
  Future<List<RepPageSummary>> fetchRepPages() async {
    final data = await _api
        .get('/api/rep-pages', skipAuth: true)
        .timeout(_timeout);
    final list = data['pages'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(RepPageSummary.fromJson)
        .toList();
  }

  Future<List<MediaInterviewRequest>> fetchMyInterviews() async {
    final data = await _api.get('/api/media-interviews/mine').timeout(_timeout);
    final list = data['requests'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(_interviewFromJson)
        .toList();
  }

  Future<MediaInterviewRequest> requestInterview({
    required String repUserId,
    required InterviewType type,
    required String subject,
    String questions = '',
    String preferredLabel = '',
  }) async {
    final data = await _api
        .post(
          '/api/media-interviews',
          body: {
            'repUserId': repUserId,
            'interviewType': type.key,
            'subject': subject,
            'questions': questions,
            'preferredLabel': preferredLabel,
          },
        )
        .timeout(_timeout);
    return _interviewFromJson(data['request'] as Map<String, dynamic>? ?? {});
  }

  /// انتشار مصاحبه — فقط پس از تأیید نماینده مجاز است (سمت سرور کنترل می‌شود).
  Future<MediaInterviewRequest> publishInterview({
    required String requestId,
    required String body,
  }) async {
    final id = requestId.replaceAll(RegExp(r'[^0-9]'), '');
    final data = await _api
        .post('/api/media-interviews/$id/publish', body: {'body': body})
        .timeout(_timeout);
    return _interviewFromJson(data['request'] as Map<String, dynamic>? ?? {});
  }

  MediaInterviewRequest _interviewFromJson(Map<String, dynamic> j) {
    final repFirst = (j['rep_first_name'] ?? '').toString();
    final repLast = (j['rep_last_name'] ?? '').toString();
    final createdAt = DateTime.tryParse(
      (j['created_at'] ?? '').toString().replaceFirst(' ', 'T'),
    );
    return MediaInterviewRequest(
      id: 'interview-${j['id']}',
      type: InterviewType.fromKey((j['interview_type'] ?? '').toString()),
      subject: (j['subject'] ?? '').toString(),
      status: MediaInterviewStatus.fromKey((j['status'] ?? 'pending').toString()),
      createdAtLabel: createdAt != null ? JalaliDates.format(createdAt) : '—',
      repUserId: '${j['rep_user_id'] ?? ''}',
      representativeName: '$repFirst $repLast'.trim(),
      questions: (j['questions'] ?? '').toString(),
      preferredLabel: (j['preferred_label'] ?? '').toString(),
      appointmentLabel: (j['appointment_label'] ?? '').toString(),
      repNote: (j['rep_note'] ?? '').toString(),
    );
  }

  static MediaType _mediaTypeFromKey(String key) => switch (key) {
        'news_agency' => MediaType.newsAgency,
        'newspaper' => MediaType.newspaper,
        'web_news' => MediaType.webNews,
        'publication' => MediaType.publication,
        'magazine' => MediaType.magazine,
        'radio' => MediaType.radio,
        'tv' => MediaType.tv,
        'local' => MediaType.local,
        _ => MediaType.other,
      };

  static String _mediaTypeKey(MediaType type) => switch (type) {
        MediaType.newsAgency => 'news_agency',
        MediaType.newspaper => 'newspaper',
        MediaType.webNews => 'web_news',
        MediaType.publication => 'publication',
        MediaType.magazine => 'magazine',
        MediaType.radio => 'radio',
        MediaType.tv => 'tv',
        MediaType.local => 'local',
        MediaType.other => 'other',
      };

  static MediaVerificationStatus _statusFromKey(String key) => switch (key) {
        'verified' || 'approved' => MediaVerificationStatus.verified,
        'needs_changes' => MediaVerificationStatus.needsChanges,
        'rejected' => MediaVerificationStatus.rejected,
        'expired' => MediaVerificationStatus.expired,
        _ => MediaVerificationStatus.pending,
      };

  static String _statusKey(MediaVerificationStatus status) => switch (status) {
        MediaVerificationStatus.verified => 'approved',
        MediaVerificationStatus.needsChanges => 'needs_changes',
        MediaVerificationStatus.rejected => 'rejected',
        MediaVerificationStatus.expired => 'expired',
        MediaVerificationStatus.pending => 'pending',
      };
}
