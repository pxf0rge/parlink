import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/features/suggestions/domain/suggestion_models.dart';

class SuggestionsRepository {
  SuggestionsRepository({ApiClient? apiClient}) : _api = apiClient ?? ApiClient();

  final ApiClient _api;

  Future<Suggestion> create(SuggestionCreateRequest request) async {
    final cityId = int.tryParse(request.location.cityId ?? '');
    final data = await _api.post(
      '/api/suggestions',
      body: {
        'suggestionType': _typeKey(request.suggestionType),
        'locationScope': _scopeKey(request.locationScope),
        'title': request.title,
        'description': request.description,
        'publishToPeopleNetwork': request.publishToPeopleNetwork,
        'relatedDomains': request.relatedDomains,
        if (cityId != null && cityId > 0) 'cityId': cityId,
      },
    );

    final json = data['suggestion'] as Map<String, dynamic>? ?? {};
    return _fromJson(json, fallback: request);
  }

  Future<List<Suggestion>> fetchAll() async {
    final data = await _api.get('/api/suggestions');
    final list = data['suggestions'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map((j) => _fromJson(j))
        .toList();
  }

  Future<List<Suggestion>> fetchMine() async {
    final data = await _api.get('/api/suggestions/mine');
    final list = data['suggestions'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map((j) => _fromJson(j))
        .toList();
  }

  Future<Suggestion> fetchById(String id) async {
    final data = await _api.get('/api/suggestions/$id');
    final json = data['suggestion'] as Map<String, dynamic>? ?? {};
    return _fromJson(json);
  }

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

  Future<List<Map<String, dynamic>>> fetchProvinces() async {
    try {
      final res = await _api.get('/api/provinces');
      final list = res['provinces'] as List<dynamic>? ?? [];
      return list.whereType<Map<String, dynamic>>().toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> fetchCities(int provinceId) async {
    try {
      final res = await _api.get('/api/cities?provinceId=$provinceId');
      final list = res['cities'] as List<dynamic>? ?? [];
      return list.whereType<Map<String, dynamic>>().toList();
    } catch (_) {
      return [];
    }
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

    return Suggestion(
      id: json['id']?.toString() ?? '',
      authorId: json['authorId']?.toString() ?? '',
      authorName: json['authorName'] as String? ?? '',
      authorAvatar: json['authorAvatar'] as String?,
      suggestionType: _parseType(json['suggestionType'] as String?) ??
          fallback?.suggestionType ??
          SuggestionType.newLaw,
      locationScope: _parseScope(json['locationScope'] as String?) ??
          fallback?.locationScope ??
          LocationScope.city,
      location: SuggestionLocation(
        countryId: fallback?.location.countryId ?? 'ir',
        countryName: fallback?.location.countryName ?? 'ایران',
        cityId: cityId,
        cityName: cityName,
        regionId: fallback?.location.regionId,
        regionName: fallback?.location.regionName,
        neighborhoodId: fallback?.location.neighborhoodId,
        neighborhoodName: fallback?.location.neighborhoodName,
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
