import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/config/api_config.dart';
import 'package:parlink/core/datetime/jalali_dates.dart';
import 'package:parlink/core/network/api_client.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/network/network_logger.dart';
import 'package:parlink/core/network/progress_multipart_request.dart';
import 'package:parlink/features/auth/data/auth_session_storage.dart';
import 'package:parlink/features/contact_requests/domain/contact_request.dart';

class ContactRequestRepository {
  ContactRequestRepository({
    ApiClient? apiClient,
    AuthSessionStorage? storage,
  })  : _api = apiClient ?? AppServices.apiClient,
        _storage = storage ?? AppServices.sessionStorage;

  final ApiClient _api;
  final AuthSessionStorage _storage;
  static const Duration _timeout = Duration(seconds: 12);

  Future<List<ContactRequest>> fetchMine() async {
    final data = await _api.get('/api/contact-requests').timeout(_timeout);
    final list = data['requests'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(fromJson)
        .toList();
  }

  Future<ContactRequest> fetchById(String id) async {
    final data =
        await _api.get('/api/contact-requests/$id').timeout(_timeout);
    return fromJson(data['request'] as Map<String, dynamic>? ?? {});
  }

  Future<ContactRequest> create({
    required int representativeId,
    required ContactRequestSubject subject,
    required String description,
    required ContactPriority priority,
    String city = '',
    String district = '',
    List<ContactAttachment> attachments = const [],
  }) async {
    final data = await _api
        .post(
          '/api/contact-requests',
          body: {
            'representativeId': representativeId,
            'subject': subject.name,
            'description': description,
            'priority': priority.name,
            if (city.isNotEmpty) 'city': city,
            if (district.isNotEmpty) 'district': district,
            if (attachments.isNotEmpty)
              'attachments': attachments.map((a) => a.toJson()).toList(),
          },
        )
        .timeout(_timeout);
    return fromJson(data['request'] as Map<String, dynamic>? ?? {});
  }

  Future<ContactAttachment> uploadAttachment({
    required List<int> bytes,
    required String filename,
  }) async {
    final token = await _storage.readAccessToken();
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/contact-requests/attachments');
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

    final streamed = await request.send().timeout(const Duration(seconds: 30));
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
        message: decoded?['message']?.toString() ?? 'آپلود پیوست ناموفق بود.',
        statusCode: response.statusCode,
      );
    }

    final att = decoded['attachment'];
    if (att is! Map) {
      throw ApiException(
        code: 'UPLOAD_FAILED',
        message: 'پاسخ آپلود نامعتبر بود.',
        statusCode: response.statusCode,
      );
    }
    return ContactAttachment.fromJson(Map<String, dynamic>.from(att));
  }

  static ContactRequest fromJson(Map<String, dynamic> j) {
    final subjectKey = (j['subject'] ?? '').toString();
    final subjectLabel = (j['subjectLabel'] ?? '').toString();
    final createdAt = (j['createdAt'] ?? '').toString();
    final createdLabel = (j['createdAtLabel'] ?? '').toString();

    final timelineRaw = j['timeline'] as List<dynamic>? ?? const [];
    final timeline = timelineRaw.whereType<Map>().map((e) {
      final m = Map<String, dynamic>.from(e);
      final at = (m['at'] ?? '').toString();
      final label = (m['dateLabel'] ?? '').toString();
      return ContactTimelineEvent(
        title: (m['title'] ?? '').toString(),
        dateLabel: label.isNotEmpty ? label : _formatAt(at),
      );
    }).toList();

    final attachments = (j['attachments'] as List<dynamic>? ?? const [])
        .map(ContactAttachment.fromJson)
        .where((a) => a.name.isNotEmpty)
        .toList();

    return ContactRequest(
      id: (j['id'] ?? '').toString(),
      trackingNumber:
          (j['trackingNumber'] ?? j['trackingCode'] ?? '').toString(),
      representativeName: (j['representativeName'] ?? 'نماینده').toString(),
      district: (j['district'] ?? '').toString(),
      subject: subjectLabel.isNotEmpty
          ? subjectLabel
          : _subjectLabelFromKey(subjectKey),
      description: (j['description'] ?? '').toString(),
      priority: _priorityFrom(j['priority']),
      city: (j['city'] ?? '').toString(),
      createdAtLabel: createdLabel.isNotEmpty
          ? createdLabel
          : _formatAt(createdAt),
      status: _statusFrom(j['status']),
      attachments: attachments,
      timeline: timeline,
      representativeResponse: j['representativeResponse']?.toString(),
      representativeId: (j['representativeId'] as num?)?.toInt(),
    );
  }

  static String _formatAt(String raw) {
    if (raw.isEmpty) return '';
    final dt = DateTime.tryParse(raw.replaceFirst(' ', 'T'));
    if (dt == null) return raw;
    return JalaliDates.format(dt.toLocal());
  }

  static String _subjectLabelFromKey(String key) {
    for (final s in ContactRequestSubject.values) {
      if (s.name == key) return s.label;
    }
    return key;
  }

  static ContactPriority _priorityFrom(Object? raw) {
    final key = (raw ?? 'normal').toString();
    return ContactPriority.values.firstWhere(
      (p) => p.name == key,
      orElse: () => ContactPriority.normal,
    );
  }

  static ContactRequestStatus _statusFrom(Object? raw) {
    final key = (raw ?? 'pending_review').toString();
    return switch (key) {
      'pending_review' => ContactRequestStatus.pendingReview,
      'under_review' => ContactRequestStatus.underReview,
      'accepted' => ContactRequestStatus.accepted,
      'needs_info' => ContactRequestStatus.needsInfo,
      'rejected' => ContactRequestStatus.rejected,
      'done' => ContactRequestStatus.done,
      _ => ContactRequestStatus.pendingReview,
    };
  }
}
