import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/network/api_client.dart';
import 'package:parlink/features/city_council/domain/council_models.dart';

class CityCouncilRepository {
  CityCouncilRepository({ApiClient? apiClient})
      : _api = apiClient ?? AppServices.apiClient;

  final ApiClient _api;
  static const Duration _timeout = Duration(seconds: 12);

  Future<CouncilInfo> fetchCouncilMine({int? cityId}) async {
    final query = cityId != null ? '?cityId=$cityId' : '';
    final res = await _api.get('/api/councils/mine$query').timeout(_timeout);
    final data = res['data'] as Map<String, dynamic>? ?? {};
    return CouncilInfo.fromJson(data);
  }

  Future<List<CouncilMemberItem>> fetchMembers({
    int? cityId,
    String? commission,
    String? q,
  }) async {
    final params = <String>[];
    if (cityId != null) params.add('cityId=$cityId');
    if (commission != null && commission.isNotEmpty && commission != 'همه') {
      params.add('commission=${Uri.encodeComponent(commission)}');
    }
    if (q != null && q.trim().isNotEmpty) {
      params.add('q=${Uri.encodeComponent(q.trim())}');
    }
    final qs = params.isNotEmpty ? '?${params.join('&')}' : '';
    final res = await _api.get('/api/council-members$qs').timeout(_timeout);
    final list = res['data'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(CouncilMemberItem.fromJson)
        .toList();
  }

  Future<CouncilMemberItem> fetchMemberById(int id) async {
    final res = await _api.get('/api/council-members/$id').timeout(_timeout);
    final data = res['data'] as Map<String, dynamic>? ?? {};
    return CouncilMemberItem.fromJson(data);
  }

  Future<CouncilMemberItem?> fetchMyMember({int? cityId}) async {
    final qs = cityId != null ? '?cityId=$cityId' : '';
    try {
      final res = await _api.get('/api/council-members/mine$qs').timeout(_timeout);
      final data = res['data'] as Map<String, dynamic>? ?? {};
      if (data.isEmpty) return null;
      return CouncilMemberItem.fromJson(data);
    } catch (_) {
      return null;
    }
  }

  Future<bool> followMember(int id) async {
    try {
      final res = await _api.post('/api/council-members/$id/follow').timeout(_timeout);
      return res['success'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> unfollowMember(int id) async {
    try {
      final res = await _api.delete('/api/council-members/$id/follow').timeout(_timeout);
      return res['success'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<List<CityResolutionItem>> fetchResolutions({
    int? cityId,
    String? status,
    String? category,
    String? q,
  }) async {
    final params = <String>[];
    if (cityId != null) params.add('cityId=$cityId');
    if (status != null && status.isNotEmpty && status != 'همه') {
      params.add('status=${Uri.encodeComponent(status)}');
    }
    if (category != null && category.isNotEmpty && category != 'همه') {
      params.add('category=${Uri.encodeComponent(category)}');
    }
    if (q != null && q.trim().isNotEmpty) {
      params.add('q=${Uri.encodeComponent(q.trim())}');
    }
    final qs = params.isNotEmpty ? '?${params.join('&')}' : '';
    final res = await _api.get('/api/city-resolutions$qs').timeout(_timeout);
    final list = res['data'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(CityResolutionItem.fromJson)
        .toList();
  }

  Future<CityResolutionItem> fetchResolutionById(int id) async {
    final res = await _api.get('/api/city-resolutions/$id').timeout(_timeout);
    final data = res['data'] as Map<String, dynamic>? ?? {};
    return CityResolutionItem.fromJson(data);
  }

  Future<List<CouncilSuggestionItem>> fetchSuggestions({
    int? cityId,
    String? commission,
    String? q,
  }) async {
    final params = <String>[];
    if (cityId != null) params.add('cityId=$cityId');
    if (commission != null && commission.isNotEmpty && commission != 'همه') {
      params.add('commission=${Uri.encodeComponent(commission)}');
    }
    if (q != null && q.trim().isNotEmpty) {
      params.add('q=${Uri.encodeComponent(q.trim())}');
    }
    final qs = params.isNotEmpty ? '?${params.join('&')}' : '';
    final res = await _api.get('/api/council-suggestions$qs').timeout(_timeout);
    final list = res['data'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(CouncilSuggestionItem.fromJson)
        .toList();
  }

  Future<CouncilSuggestionItem> fetchSuggestionById(int id) async {
    final res = await _api.get('/api/council-suggestions/$id').timeout(_timeout);
    final data = res['data'] as Map<String, dynamic>? ?? {};
    return CouncilSuggestionItem.fromJson(data);
  }

  Future<bool> createSuggestion({
    int? councilId,
    int? commissionId,
    String? commissionTitle,
    String? district,
    required String title,
    required String description,
  }) async {
    try {
      final res = await _api.post('/api/council-suggestions', body: {
        if (councilId != null) ...{
          'council_id': councilId,
          'city_id': councilId,
        },
        if (commissionId != null) 'commission_id': commissionId,
        if (commissionTitle != null) 'commission_title': commissionTitle,
        if (district != null) 'district': district,
        'title': title,
        'description': description,
      }).timeout(_timeout);
      return res['success'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> toggleSupportSuggestion(int id, bool currentSupported) async {
    try {
      if (currentSupported) {
        final res = await _api.delete('/api/council-suggestions/$id/support').timeout(_timeout);
        return res['success'] == true;
      } else {
        final res = await _api.post('/api/council-suggestions/$id/support').timeout(_timeout);
        return res['success'] == true;
      }
    } catch (_) {
      return false;
    }
  }
}

