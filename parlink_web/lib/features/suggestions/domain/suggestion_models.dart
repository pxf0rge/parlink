enum SuggestionType {
  newLaw,
  amendLaw,
  repealLaw,
  publicServiceImprovement,
  problemAndSolution,
}

enum LocationScope { country, city, region, neighborhood }

enum SuggestionStatus {
  pending,
  underReview,
  approved,
  rejected,
  published,
  archived,
}

enum SuggestionFeedback { none, support, notUseful }

class SuggestionLocation {
  const SuggestionLocation({
    this.countryId,
    this.countryName,
    this.cityId,
    this.cityName,
    this.regionId,
    this.regionName,
    this.neighborhoodId,
    this.neighborhoodName,
  });

  final String? countryId;
  final String? countryName;
  final String? cityId;
  final String? cityName;
  final String? regionId;
  final String? regionName;
  final String? neighborhoodId;
  final String? neighborhoodName;

  String toDisplayText() {
    final parts = <String>[
      if (countryName != null && countryName!.isNotEmpty) countryName!,
      if (cityName != null && cityName!.isNotEmpty) cityName!,
      if (regionName != null && regionName!.isNotEmpty) regionName!,
      if (neighborhoodName != null && neighborhoodName!.isNotEmpty)
        neighborhoodName!,
    ];
    return parts.join('، ');
  }
}

class Suggestion {
  const Suggestion({
    required this.id,
    required this.authorId,
    required this.authorName,
    required this.authorAvatar,
    required this.suggestionType,
    required this.locationScope,
    required this.location,
    required this.title,
    required this.description,
    required this.publishToPeopleNetwork,
    required this.createdAt,
    required this.status,
    required this.supportCount,
    required this.notUsefulCount,
    required this.relatedDomains,
    this.userFeedback = SuggestionFeedback.none,
  });

  final String id;
  final String authorId;
  final String authorName;
  final String? authorAvatar;
  final SuggestionType suggestionType;
  final LocationScope locationScope;
  final SuggestionLocation location;
  final String title;
  final String description;
  final bool publishToPeopleNetwork;
  final DateTime createdAt;
  final SuggestionStatus status;
  final int supportCount;
  final int notUsefulCount;
  final List<String> relatedDomains;
  final SuggestionFeedback userFeedback;

  int get totalFeedback => supportCount + notUsefulCount;

  int? get supportPercentage {
    if (totalFeedback == 0) return null;
    final value = (supportCount / totalFeedback) * 100;
    return value.round();
  }

  Suggestion copyWith({
    int? supportCount,
    int? notUsefulCount,
    SuggestionFeedback? userFeedback,
    SuggestionStatus? status,
  }) {
    return Suggestion(
      id: id,
      authorId: authorId,
      authorName: authorName,
      authorAvatar: authorAvatar,
      suggestionType: suggestionType,
      locationScope: locationScope,
      location: location,
      title: title,
      description: description,
      publishToPeopleNetwork: publishToPeopleNetwork,
      createdAt: createdAt,
      status: status ?? this.status,
      supportCount: supportCount ?? this.supportCount,
      notUsefulCount: notUsefulCount ?? this.notUsefulCount,
      relatedDomains: relatedDomains,
      userFeedback: userFeedback ?? this.userFeedback,
    );
  }
}

class SuggestionCreateRequest {
  const SuggestionCreateRequest({
    required this.suggestionType,
    required this.locationScope,
    required this.location,
    required this.title,
    required this.description,
    required this.publishToPeopleNetwork,
    required this.relatedDomains,
  });

  final SuggestionType suggestionType;
  final LocationScope locationScope;
  final SuggestionLocation location;
  final String title;
  final String description;
  final bool publishToPeopleNetwork;
  final List<String> relatedDomains;
}
