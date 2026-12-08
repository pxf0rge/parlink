import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:parlink_representatives/core/api/api_config.dart';
import 'package:parlink_representatives/core/prefs/app_prefs.dart';
import 'package:parlink_representatives/core/utils/jalali.dart';
import 'package:parlink_representatives/domain/models/support_desk.dart';

/// API منابع حمایتی (مسکن) + صف میز حمایت نماینده.
abstract final class SupportDeskApi {
  static String get _baseUrl => ApiConfig.baseUrl;

  static Future<_AuthClient?> _client() async {
    if (ApiConfig.inTest) return null;
    final token = await AppPrefs.accessToken();
    if (token == null || token.isEmpty) return null;
    return _AuthClient(token);
  }

  /// مسکن‌های ثبت‌شده توسط همین نماینده.
  static Future<List<HousingResource>> fetchMyHousing() async {
    final c = await _client();
    if (c == null) return const [];
    try {
      final data = await c.get(
        '/api/support/resources?category=accommodation&mine=1',
      );
      final list = data['resources'] as List<dynamic>? ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(_housingFromJson)
          .toList();
    } catch (_) {
      return const [];
    } finally {
      c.close();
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
    final c = await _client();
    if (c == null) return null;
    try {
      final data = await c.post('/api/support/resources', {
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
      });
      final raw = data['resource'] as Map<String, dynamic>?;
      return raw == null ? null : _housingFromJson(raw);
    } catch (_) {
      return null;
    } finally {
      c.close();
    }
  }

  static Future<List<SupportDeskRequest>> fetchRepRequests() async {
    final c = await _client();
    if (c == null) return const [];
    try {
      final data = await c.get('/api/support/rep-requests');
      final list = data['requests'] as List<dynamic>? ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(_requestFromJson)
          .toList();
    } catch (_) {
      return const [];
    } finally {
      c.close();
    }
  }

  static Future<SupportDeskRequest?> reviewRequest({
    required String id,
    required String status,
    String note = '',
  }) async {
    final c = await _client();
    if (c == null) return null;
    final remoteId = _remoteId(id);
    if (remoteId == null) return null;
    try {
      final body = <String, dynamic>{'status': status};
      if (note.isNotEmpty) body['note'] = note;
      final data =
          await c.post('/api/support/requests/$remoteId/review', body);
      final raw = data['request'] as Map<String, dynamic>?;
      return raw == null ? null : _requestFromJson(raw);
    } catch (_) {
      return null;
    } finally {
      c.close();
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
      (j['created_at'] ?? j['createdAt'] ?? '').toString().replaceFirst(' ', 'T'),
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
      (j['created_at'] ?? j['createdAt'] ?? '').toString().replaceFirst(' ', 'T'),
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
      createdAtLabel: createdAt != null
          ? JalaliDates.formatDate(createdAt)
          : '—',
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
}

class _AuthClient {
  _AuthClient(this.token) : _http = http.Client();

  final String token;
  final http.Client _http;

  Future<Map<String, dynamic>> get(String path) async {
    final res = await _http.get(
      Uri.parse('${SupportDeskApi._baseUrl}$path'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );
    return _decode(res);
  }

  Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final res = await _http.post(
      Uri.parse('${SupportDeskApi._baseUrl}$path'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );
    return _decode(res);
  }

  Map<String, dynamic> _decode(http.Response res) {
    final decoded = jsonDecode(res.body);
    if (decoded is! Map<String, dynamic>) {
      throw StateError('bad response');
    }
    if (res.statusCode >= 400 || decoded['success'] == false) {
      throw StateError((decoded['message'] ?? 'error').toString());
    }
    return decoded;
  }

  void close() => _http.close();
}
