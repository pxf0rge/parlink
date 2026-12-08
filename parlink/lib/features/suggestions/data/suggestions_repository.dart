import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/config/api_config.dart';
import 'package:parlink/core/network/api_client.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/network/network_logger.dart';
import 'package:parlink/core/network/progress_multipart_request.dart';
import 'package:parlink/features/auth/data/auth_session_storage.dart';
import 'package:parlink/features/suggestions/domain/models/suggestion_models.dart';

class SuggestionsRepository {
  SuggestionsRepository({ApiClient? apiClient})
      : _api = apiClient ?? AppServices.apiClient;

  final ApiClient _api;

  Future<Suggestion> create(SuggestionCreateRequest request) async {
    final cityId = int.tryParse(request.location.cityId ?? '');
    final provinceId = int.tryParse(request.location.provinceId ?? '');
    final data = await _api.post(
      '/api/suggestions',
      body: {
        'suggestionType': _typeKey(request.suggestionType),
        'locationScope': _scopeKey(request.locationScope),
        'title': request.title,
        'description': request.description,
        'publishToPeopleNetwork': request.publishToPeopleNetwork,
        'relatedDomains': request.relatedDomains,
        if (provinceId != null && provinceId > 0) 'provinceId': provinceId,
        if (request.location.provinceName != null)
          'provinceName': request.location.provinceName,
        if (cityId != null && cityId > 0) 'cityId': cityId,
        if (request.location.cityName != null)
          'cityName': request.location.cityName,
        if (request.location.neighborhoodName != null)
          'neighborhoodName': request.location.neighborhoodName,
        if (request.attachmentUrl != null)
          'attachmentUrl': request.attachmentUrl,
        if (request.attachmentName != null)
          'attachmentName': request.attachmentName,
        if (request.attachmentSize != null)
          'attachmentSize': request.attachmentSize,
        if (request.attachmentMime != null)
          'attachmentMime': request.attachmentMime,
        if (request.targetRepresentativeId != null)
          'targetRepresentativeId': request.targetRepresentativeId,
        if (request.targetOfficeName != null)
          'targetOfficeName': request.targetOfficeName,
      },
    );

    final json = data['suggestion'] as Map<String, dynamic>? ?? {};
    return _fromJson(json, fallback: request);
  }

  /// بارگذاری فایل پیوست پیشنهاد یا رفع نقص
  Future<Map<String, dynamic>> uploadAttachment({
    required List<int> bytes,
    required String filename,
  }) async {
    final token = await AuthSessionStorage().readAccessToken();
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/suggestions/upload');
    final request = ProgressMultipartRequest('POST', uri);
    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    request.headers['Accept'] = 'application/json; charset=utf-8';
    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: filename),
    );

    NetworkLogger.logRequest(
      method: 'POST',
      uri: uri,
      body: {'file': filename, 'size': bytes.length},
      headers: request.headers,
    );

    final streamed = await request.send().timeout(const Duration(seconds: 45));
    final response = await http.Response.fromStream(streamed);

    NetworkLogger.logResponse(
      method: 'POST',
      uri: uri,
      statusCode: response.statusCode,
      body: response.body,
      requestBody: {'file': filename, 'size': bytes.length},
    );

    Map<String, dynamic>? decoded;
    if (response.body.isNotEmpty) {
      final raw = jsonDecode(response.body);
      if (raw is Map<String, dynamic>) decoded = raw;
    }

    if (response.statusCode >= 400 ||
        decoded == null ||
        decoded['success'] == false) {
      throw ApiException(
        code: decoded?['code']?.toString() ?? 'UPLOAD_FAILED',
        message: decoded?['message']?.toString() ?? 'خطا در بارگذاری فایل.',
      );
    }

    return decoded['attachment'] as Map<String, dynamic>? ?? {};
  }

  /// ثبت پاسخ رفع نقص توسط کاربر
  Future<Suggestion> clarify({
    required String suggestionId,
    required String answer,
    String? attachmentUrl,
    String? attachmentName,
    int? attachmentSize,
    String? attachmentMime,
  }) async {
    final data = await _api.post(
      '/api/suggestions/$suggestionId/clarify',
      body: {
        'answer': answer,
        if (attachmentUrl != null) 'attachmentUrl': attachmentUrl,
        if (attachmentName != null) 'attachmentName': attachmentName,
        if (attachmentSize != null) 'attachmentSize': attachmentSize,
        if (attachmentMime != null) 'attachmentMime': attachmentMime,
      },
    );
    final json = data['suggestion'] as Map<String, dynamic>? ?? {};
    return _fromJson(json);
  }

  /// پیشنهادهای خود کاربر برای «پیگیری پیشنهاد».
  Future<List<Suggestion>> fetchMine() async {
    final data = await _api.get('/api/suggestions/mine');
    final list = data['suggestions'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map((j) => _fromJson(j))
        .toList();
  }

  /// پیشنهادهای حمایت‌شده توسط کاربر
  Future<List<Suggestion>> fetchSupported() async {
    final data = await _api.get('/api/suggestions/supported');
    final list = data['suggestions'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map((j) => _fromJson(j))
        .toList();
  }

  /// پیشنهادهای ذخیره‌شده توسط کاربر
  Future<List<Suggestion>> fetchSaved() async {
    final data = await _api.get('/api/suggestions/saved');
    final list = data['suggestions'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map((j) => _fromJson(j))
        .toList();
  }

  /// نشان / ذخیره کردن پیشنهاد
  Future<void> save(String id) async {
    await _api.post('/api/suggestions/$id/save');
  }

  /// لغو نشان / ذخیره پیشنهاد
  Future<void> unsave(String id) async {
    await _api.delete('/api/suggestions/$id/save');
  }

  Future<Suggestion> fetchById(String id) async {
    final data = await _api.get('/api/suggestions/$id');
    final json = data['suggestion'] as Map<String, dynamic>? ?? {};
    return _fromJson(json);
  }

  /// دریافت نظرات و پیام‌های گفت‌وگوی پیشنهاد
  Future<List<SuggestionCommentItem>> fetchComments(String suggestionId) async {
    final data = await _api.get('/api/suggestions/$suggestionId/comments');
    final list = data['comments'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map((j) => SuggestionCommentItem.fromJson(j))
        .toList();
  }

  /// ارسال نظر جدید در گفت‌وگوی پیشنهاد
  Future<SuggestionCommentItem> postComment({
    required String suggestionId,
    required String body,
    int? parentCommentId,
  }) async {
    final data = await _api.post(
      '/api/suggestions/$suggestionId/comments',
      body: {
        'body': body,
        if (parentCommentId != null) 'parentCommentId': parentCommentId,
      },
    );
    final json = data['comment'] as Map<String, dynamic>? ?? {};
    return SuggestionCommentItem.fromJson(json);
  }

  /// ثبت حمایت — شمارندهٔ قطعی سرور را برمی‌گرداند.
  Future<({int supportCount, bool supportedByMe})> support(String id) async {
    final data = await _api.post('/api/suggestions/$id/support');
    final s = data['suggestion'] as Map<String, dynamic>? ?? const {};
    return (
      supportCount: (s['supportCount'] as num?)?.toInt() ?? 0,
      supportedByMe: s['supportedByMe'] == true,
    );
  }

  Future<({int supportCount, bool supportedByMe})> unsupport(String id) async {
    final data = await _api.delete('/api/suggestions/$id/support');
    final s = data['suggestion'] as Map<String, dynamic>? ?? const {};
    return (
      supportCount: (s['supportCount'] as num?)?.toInt() ?? 0,
      supportedByMe: s['supportedByMe'] == true,
    );
  }

  Suggestion _fromJson(
    Map<String, dynamic> json, {
    SuggestionCreateRequest? fallback,
  }) {
    final supported = json['supportedByMe'] == true;
    final domainsRaw = json['relatedDomains'] as List<dynamic>? ?? const [];
    final cityId = json['cityId']?.toString() ?? fallback?.location.cityId;
    final cityName =
        (json['cityName'] ?? json['authorCity'] ?? fallback?.location.cityName)
            ?.toString();
    final provinceId =
        json['provinceId']?.toString() ?? fallback?.location.provinceId;
    final provinceName =
        (json['provinceName'] ?? fallback?.location.provinceName)?.toString();
    final neighborhoodName =
        (json['neighborhoodName'] ?? fallback?.location.neighborhoodName)
            ?.toString();

    final timelineRaw = json['timeline'] as List<dynamic>? ?? const [];
    final timeline = timelineRaw
        .whereType<Map<String, dynamic>>()
        .map((t) => SuggestionTimelineStep.fromJson(t))
        .toList();

    return Suggestion(
      id: json['id']?.toString() ?? '',
      authorId: json['authorId']?.toString() ?? '',
      authorName: json['authorName'] as String? ?? '',
      authorAvatar: json['authorAvatar'] as String?,
      suggestionType: _parseType(
            json['suggestionType'] as String?,
          ) ??
          fallback?.suggestionType ??
          SuggestionType.newLaw,
      locationScope: _parseScope(
            json['locationScope'] as String?,
          ) ??
          fallback?.locationScope ??
          LocationScope.city,
      location: SuggestionLocation(
        countryId: fallback?.location.countryId ?? 'ir',
        countryName: fallback?.location.countryName ?? 'ایران',
        provinceId: provinceId,
        provinceName: provinceName,
        cityId: cityId,
        cityName: cityName,
        regionId: fallback?.location.regionId,
        regionName: fallback?.location.regionName,
        neighborhoodId: fallback?.location.neighborhoodId,
        neighborhoodName: neighborhoodName,
      ),
      title: json['title'] as String? ?? fallback?.title ?? '',
      description:
          json['description'] as String? ?? fallback?.description ?? '',
      publishToPeopleNetwork: json['publishToPeopleNetwork'] as bool? ??
          fallback?.publishToPeopleNetwork ??
          false,
      createdAt: DateTime.tryParse(
            (json['createdAt'] as String? ?? '').replaceFirst(' ', 'T'),
          ) ??
          DateTime.now(),
      status: _parseStatus(json['status'] as String?),
      supportCount: (json['supportCount'] as num?)?.toInt() ?? 0,
      notUsefulCount: (json['notUsefulCount'] as num?)?.toInt() ?? 0,
      relatedDomains: domainsRaw.isNotEmpty
          ? domainsRaw.map((e) => e.toString()).toList()
          : (fallback?.relatedDomains ?? const []),
      userFeedback:
          supported ? SuggestionFeedback.support : SuggestionFeedback.none,
      attachmentUrl:
          json['attachmentUrl'] as String? ?? fallback?.attachmentUrl,
      attachmentName:
          json['attachmentName'] as String? ?? fallback?.attachmentName,
      attachmentSize: json['attachmentSize'] is num
          ? (json['attachmentSize'] as num).toInt()
          : fallback?.attachmentSize,
      attachmentMime:
          json['attachmentMime'] as String? ?? fallback?.attachmentMime,
      targetRepresentativeId: json['targetRepresentativeId'] is num
          ? (json['targetRepresentativeId'] as num).toInt()
          : fallback?.targetRepresentativeId,
      targetOfficeName:
          json['targetOfficeName'] as String? ?? fallback?.targetOfficeName,
      repStatus: json['repStatus']?.toString() ?? 'fresh',
      timeline: timeline,
      officialResponse: json['officialResponse'] as String?,
      officialResponseAt: json['officialResponseAt'] as String?,
      officialResponderName: json['officialResponderName'] as String?,
      clarificationRequested: json['clarificationRequested'] == true,
      clarificationQuestion: json['clarificationQuestion'] as String?,
      clarificationAnswer: json['clarificationAnswer'] as String?,
      clarificationAttachmentUrl:
          json['clarificationAttachmentUrl'] as String?,
      clarificationAnsweredAt: json['clarificationAnsweredAt'] as String?,
    );
  }

  static SuggestionStatus _parseStatus(String? raw) {
    return switch (raw) {
      'pending' => SuggestionStatus.pending,
      'under_review' => SuggestionStatus.underReview,
      'approved' => SuggestionStatus.approved,
      'rejected' => SuggestionStatus.rejected,
      'published' => SuggestionStatus.published,
      'archived' => SuggestionStatus.archived,
      'closed' => SuggestionStatus.archived,
      _ => SuggestionStatus.pending,
    };
  }

  static SuggestionType? _parseType(String? raw) => switch (raw) {
        'newLaw' => SuggestionType.newLaw,
        'amendLaw' => SuggestionType.amendLaw,
        'repealLaw' => SuggestionType.repealLaw,
        'publicServiceImprovement' => SuggestionType.publicServiceImprovement,
        'problemAndSolution' => SuggestionType.problemAndSolution,
        _ => null,
      };

  static LocationScope? _parseScope(String? raw) => switch (raw) {
        'country' => LocationScope.country,
        'city' => LocationScope.city,
        'region' => LocationScope.region,
        'neighborhood' => LocationScope.neighborhood,
        _ => null,
      };

  static String _typeKey(SuggestionType type) => switch (type) {
        SuggestionType.newLaw => 'newLaw',
        SuggestionType.amendLaw => 'amendLaw',
        SuggestionType.repealLaw => 'repealLaw',
        SuggestionType.publicServiceImprovement => 'publicServiceImprovement',
        SuggestionType.problemAndSolution => 'problemAndSolution',
      };

  static String _scopeKey(LocationScope scope) => switch (scope) {
        LocationScope.country => 'country',
        LocationScope.city => 'city',
        LocationScope.region => 'region',
        LocationScope.neighborhood => 'neighborhood',
      };
}
