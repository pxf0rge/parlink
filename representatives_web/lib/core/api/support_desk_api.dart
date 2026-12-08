import 'dart:convert';
import 'dart:io';

import 'package:parlink_representatives_web/core/prefs/app_prefs.dart';
import 'package:parlink_representatives_web/core/utils/jalali.dart';
import 'package:parlink_representatives_web/domain/models/support_desk.dart';

/// API منابع حمایتی (مسکن) + صف میز حمایت نماینده.
abstract final class SupportDeskApi {
  static const bool _inTest = bool.fromEnvironment('FLUTTER_TEST');
  static const String _override = String.fromEnvironment('API_BASE_URL');
  static const String _backendPath = '/parlink_backend';

  static String get _baseUrl {
    if (_override.isNotEmpty) return _override;
    return 'https://parlinkapp.ir$_backendPath';
  }

  /// مسکن‌های ثبت‌شده توسط همین نماینده.
  static Future<List<HousingResource>> fetchMyHousing() async {
    if (_inTest) return const [];
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return const [];

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final data = await _request(
        client,
        'GET',
        '/api/support/resources?category=accommodation&mine=1',
        token: token,
      );
      final list = data['resources'] as List<dynamic>? ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(_housingFromJson)
          .toList();
    } catch (_) {
      return const [];
    } finally {
      client.close(force: true);
    }
  }

  static Future<HousingResource?> createHousing({
    required String title,
    required String province,
    required String city,
    required String address,
    required String phone,
    required int capacity,
    String costLabel = '',
    String eligibility = '',
    String description = '',
  }) async {
    if (_inTest) return null;
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return null;

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final data = await _request(
        client,
        'POST',
        '/api/support/resources',
        token: token,
        body: {
          'category': 'accommodation',
          'title': title,
          'province': province,
          'city': city,
          'address': address,
          'phone': phone,
          'capacity': capacity,
          if (costLabel.isNotEmpty) 'costLabel': costLabel,
          if (eligibility.isNotEmpty) 'eligibility': eligibility,
          if (description.isNotEmpty) 'description': description,
        },
      );
      final raw = data['resource'];
      if (raw is! Map) return null;
      return _housingFromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  static Future<List<SupportDeskRequest>> fetchRepRequests() async {
    if (_inTest) return const [];
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return const [];

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final data = await _request(
        client,
        'GET',
        '/api/support/rep-requests',
        token: token,
      );
      final list = data['requests'] as List<dynamic>? ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(_requestFromJson)
          .toList();
    } catch (_) {
      return const [];
    } finally {
      client.close(force: true);
    }
  }

  static Future<SupportDeskRequest?> reviewRequest({
    required String id,
    required String status,
    String note = '',
  }) async {
    if (_inTest) return null;
    final remoteId = _remoteId(id);
    if (remoteId == null) return null;
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return null;

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final body = <String, dynamic>{'status': status};
      if (note.isNotEmpty) body['note'] = note;
      final data = await _request(
        client,
        'POST',
        '/api/support/requests/$remoteId/review',
        token: token,
        body: body,
      );
      final raw = data['request'];
      if (raw is! Map) return null;
      return _requestFromJson(Map<String, dynamic>.from(raw));
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  static String statusToApi(SupportDeskStatus status) => switch (status) {
        SupportDeskStatus.submitted => 'submitted',
        SupportDeskStatus.underReview => 'under_review',
        SupportDeskStatus.approved => 'approved',
        SupportDeskStatus.rejected => 'rejected',
        SupportDeskStatus.completed => 'completed',
      };

  static int? _remoteId(String id) {
    final digits = id.replaceAll(RegExp(r'[^\d]'), '');
    return int.tryParse(digits);
  }

  static HousingResource _housingFromJson(Map<String, dynamic> j) {
    final remoteId = (j['id'] as num?)?.toInt();
    final createdAt = DateTime.tryParse(
      (j['created_at'] ?? j['createdAt'] ?? '')
          .toString()
          .replaceFirst(' ', 'T'),
    );
    return HousingResource(
      id: 'srv-hs-$remoteId',
      remoteId: remoteId,
      name: (j['title'] ?? j['name'] ?? '').toString(),
      province: (j['province'] ?? 'تهران').toString(),
      city: (j['city'] ?? '').toString(),
      address: (j['address'] ?? '').toString(),
      phone: (j['phone'] ?? '').toString(),
      capacity: (j['capacity'] as num?)?.toInt() ?? 0,
      costLabel: (j['cost_label'] ?? j['costLabel'] ?? '').toString(),
      eligibility: (j['eligibility'] ?? '').toString(),
      description: (j['description'] ?? '').toString(),
      createdAtLabel: createdAt != null
          ? JalaliDates.formatDate(createdAt)
          : (j['created_at'] ?? '').toString(),
    );
  }

  static SupportDeskRequest _requestFromJson(Map<String, dynamic> j) {
    final remoteId = (j['id'] as num?)?.toInt();
    final first = (j['first_name'] ?? '').toString().trim();
    final last = (j['last_name'] ?? '').toString().trim();
    final fullName = '$first $last'.trim();
    final createdAt = DateTime.tryParse(
      (j['created_at'] ?? j['createdAt'] ?? '')
          .toString()
          .replaceFirst(' ', 'T'),
    );
    final formRaw = j['form_data'] ?? j['formData'];
    Map<String, dynamic>? formMap;
    if (formRaw is Map) {
      formMap = Map<String, dynamic>.from(formRaw);
    } else if (formRaw is String && formRaw.isNotEmpty) {
      try {
        final decoded = jsonDecode(formRaw);
        if (decoded is Map) formMap = Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    final people = (j['people_count'] as num?)?.toInt() ??
        (j['peopleCount'] as num?)?.toInt() ??
        1;
    final summaryParts = <String>[];
    if (people > 0) summaryParts.add('$people نفر');
    formMap?.forEach((k, v) {
      final text = v?.toString().trim() ?? '';
      if (text.isEmpty || k == 'peopleCount' || k == 'نفرات') return;
      summaryParts.add('$k: $text');
    });

    return SupportDeskRequest(
      id: 'srv-req-$remoteId',
      trackingCode: (j['tracking_code'] ?? j['trackingCode'] ?? '').toString(),
      category: (j['category'] ?? '') == 'financial'
          ? SupportDeskCategory.financial
          : SupportDeskCategory.accommodation,
      citizenName: fullName.isEmpty ? 'شهروند' : fullName,
      city: (j['city'] ?? '').toString(),
      resourceTitle:
          (j['resource_title'] ?? j['resourceTitle'] ?? '').toString(),
      formDataSummary:
          summaryParts.isEmpty ? '—' : summaryParts.take(3).join(' · '),
      status: _parseStatus((j['status'] ?? 'submitted').toString()),
      createdAtLabel:
          createdAt != null ? JalaliDates.formatDate(createdAt) : '—',
      peopleCount: people,
      creditScore: (j['credit_score'] as num?)?.toInt() ??
          (j['creditScore'] as num?)?.toInt(),
      adminNote: (j['admin_note'] ?? j['adminNote'] ?? '').toString(),
      note: (j['rep_note'] ?? j['repNote'] ?? j['note'] ?? '').toString(),
    );
  }

  static SupportDeskStatus _parseStatus(String key) => switch (key) {
        'under_review' => SupportDeskStatus.underReview,
        'approved' => SupportDeskStatus.approved,
        'rejected' => SupportDeskStatus.rejected,
        'completed' => SupportDeskStatus.completed,
        _ => SupportDeskStatus.submitted,
      };

  static Future<Map<String, dynamic>> _request(
    HttpClient client,
    String method,
    String path, {
    required String token,
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    final request = method == 'POST'
        ? await client.postUrl(uri).timeout(const Duration(seconds: 8))
        : await client.getUrl(uri).timeout(const Duration(seconds: 8));
    request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    if (body != null) {
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      request.add(utf8.encode(jsonEncode(body)));
    }
    final response = await request.close().timeout(const Duration(seconds: 8));
    final text = await response.transform(utf8.decoder).join();
    final decoded = jsonDecode(text);
    if (decoded is! Map<String, dynamic>) {
      throw StateError('bad response');
    }
    if (response.statusCode >= 400 || decoded['success'] == false) {
      throw StateError((decoded['message'] ?? 'error').toString());
    }
    return decoded;
  }
}
