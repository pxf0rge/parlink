import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/network/api_client.dart';
import 'package:parlink/core/datetime/jalali_dates.dart';
import 'package:parlink/features/support/domain/support_models.dart';

/// دسترسی بخش «درخواست‌های حمایتی» به بک‌اند پارلینک.
class SupportRepository {
  SupportRepository({ApiClient? apiClient})
      : _api = apiClient ?? AppServices.apiClient;

  final ApiClient _api;

  static const Duration _timeout = Duration(seconds: 8);

  Future<List<SupportResource>> fetchResources(
    SupportCategory category, {
    String? city,
    String? province,
  }) async {
    final query = <String>['category=${category.key}'];
    if (province != null && province.isNotEmpty) {
      query.add('province=${Uri.encodeComponent(province)}');
    }
    if (city != null && city.isNotEmpty) {
      query.add('city=${Uri.encodeComponent(city)}');
    }
    final data = await _api
        .get('/api/support/resources?${query.join('&')}')
        .timeout(_timeout);
    final list = data['resources'] as List<dynamic>? ?? const [];
    return list.whereType<Map<String, dynamic>>().map(_resourceFromJson).toList();
  }

  Future<SupportRequestTicket> createRequest({
    required SupportCategory category,
    int? resourceRemoteId,
    int? representativeId,
    int peopleCount = 1,
    Map<String, String>? formData,
  }) async {
    final body = <String, dynamic>{'category': category.key};
    if (resourceRemoteId != null) body['resourceId'] = resourceRemoteId;
    if (representativeId != null) body['representativeId'] = representativeId;
    if (category == SupportCategory.accommodation) {
      body['peopleCount'] = peopleCount;
    }
    if (formData != null) body['formData'] = formData;
    final data = await _api
        .post('/api/support/requests', body: body)
        .timeout(_timeout);
    return _ticketFromJson(data['request'] as Map<String, dynamic>? ?? {});
  }

  Future<List<SupportRequestTicket>> fetchMyRequests() async {
    final data = await _api.get('/api/support/requests').timeout(_timeout);
    final list = data['requests'] as List<dynamic>? ?? const [];
    return list.whereType<Map<String, dynamic>>().map(_ticketFromJson).toList();
  }

  /// بررسی اعتباری و تطبیق برنامه‌های وام.
  Future<LoanCheckResult> loanCheck({
    required int activeLoans,
    required int monthlyIncome,
    required bool isRuralResident,
    required bool repaidLoanBefore,
    int age = 0,
  }) async {
    final data = await _api
        .post(
          '/api/support/loan-check',
          body: {
            'activeLoans': activeLoans,
            'monthlyIncome': monthlyIncome,
            'isRuralResident': isRuralResident,
            'repaidLoanBefore': repaidLoanBefore,
            'age': age,
          },
        )
        .timeout(_timeout);
    final check = data['check'] as Map<String, dynamic>? ?? {};
    final programs = check['eligiblePrograms'] as List<dynamic>? ?? const [];
    return LoanCheckResult(
      creditScore: (check['creditScore'] as num?)?.toInt() ?? 0,
      activeLoans: (check['activeLoans'] as num?)?.toInt() ?? activeLoans,
      isRuralResident: (check['isRuralResident'] as bool?) ?? isRuralResident,
      eligiblePrograms: programs
          .whereType<Map<String, dynamic>>()
          .map(LoanProgramMatch.fromJson)
          .toList(),
      note: (check['note'] ?? '').toString(),
    );
  }

  SupportResource _resourceFromJson(Map<String, dynamic> j) {
    final remoteId = (j['id'] as num?)?.toInt();
    return SupportResource(
      id: 'srv-$remoteId',
      remoteId: remoteId,
      category: (j['category'] ?? '') == 'financial'
          ? SupportCategory.financial
          : SupportCategory.accommodation,
      title: (j['title'] ?? '').toString(),
      subcategory: (j['subcategory'] ?? '').toString(),
      description: (j['description'] ?? '').toString(),
      province: (j['province'] ?? 'تهران').toString(),
      city: (j['city'] ?? '').toString(),
      address: (j['address'] ?? '').toString(),
      phone: (j['phone'] ?? '').toString(),
      costLabel: (j['cost_label'] ?? '').toString(),
      capacity: (j['capacity'] as num?)?.toInt(),
      capacityLabel: (j['capacity_label'] ?? '').toString(),
      eligibility: (j['eligibility'] ?? '').toString(),
    );
  }

  SupportRequestTicket _ticketFromJson(Map<String, dynamic> j) {
    final createdAt = DateTime.tryParse(
      (j['created_at'] ?? '').toString().replaceFirst(' ', 'T'),
    );
    return SupportRequestTicket(
      id: 'srv-req-${j['id']}',
      trackingCode: (j['tracking_code'] ?? j['trackingCode'] ?? '').toString(),
      category: (j['category'] ?? '') == 'financial'
          ? SupportCategory.financial
          : SupportCategory.accommodation,
      resourceTitle: (j['resource_title'] ?? j['resourceTitle'] ?? '').toString(),
      status: SupportRequestStatus.fromKey((j['status'] ?? 'submitted').toString()),
      createdAtLabel: createdAt != null ? JalaliDates.format(createdAt) : '—',
      peopleCount: (j['people_count'] as num?)?.toInt() ??
          (j['peopleCount'] as num?)?.toInt() ??
          1,
      adminNote: (j['admin_note'] ?? j['adminNote'] ?? '').toString(),
      repNote: (j['rep_note'] ?? j['repNote'] ?? '').toString(),
    );
  }
}
