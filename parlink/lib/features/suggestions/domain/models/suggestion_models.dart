import 'package:flutter/widgets.dart';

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

class SuggestionTimelineStep {
  const SuggestionTimelineStep({
    required this.status,
    required this.title,
    required this.description,
    required this.date,
    this.isDone = true,
  });

  final String status;
  final String title;
  final String description;
  final String date;
  final bool isDone;

  factory SuggestionTimelineStep.fromJson(Map<String, dynamic> json) {
    return SuggestionTimelineStep(
      status: json['status']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      date: json['date']?.toString() ?? json['created_at']?.toString() ?? '',
      isDone: json['isDone'] != false,
    );
  }

  Map<String, dynamic> toJson() => {
        'status': status,
        'title': title,
        'description': description,
        'date': date,
        'isDone': isDone,
      };
}

class SuggestionLocation {
  const SuggestionLocation({
    this.countryId,
    this.countryName,
    this.provinceId,
    this.provinceName,
    this.cityId,
    this.cityName,
    this.regionId,
    this.regionName,
    this.neighborhoodId,
    this.neighborhoodName,
  });

  final String? countryId;
  final String? countryName;
  final String? provinceId;
  final String? provinceName;
  final String? cityId;
  final String? cityName;
  final String? regionId;
  final String? regionName;
  final String? neighborhoodId;
  final String? neighborhoodName;

  String toDisplayText() {
    final parts = <String>[
      if (countryName != null && countryName!.isNotEmpty) countryName!,
      if (provinceName != null && provinceName!.isNotEmpty) provinceName!,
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
    this.attachmentUrl,
    this.attachmentName,
    this.attachmentSize,
    this.attachmentMime,
    this.targetRepresentativeId,
    this.targetOfficeName,
    this.repStatus = 'fresh',
    this.timeline = const [],
    this.officialResponse,
    this.officialResponseAt,
    this.officialResponderName,
    this.clarificationRequested = false,
    this.clarificationQuestion,
    this.clarificationAnswer,
    this.clarificationAttachmentUrl,
    this.clarificationAnsweredAt,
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

  final String? attachmentUrl;
  final String? attachmentName;
  final int? attachmentSize;
  final String? attachmentMime;
  final int? targetRepresentativeId;
  final String? targetOfficeName;
  final List<SuggestionTimelineStep> timeline;
  final String repStatus;
  final String? officialResponse;
  final String? officialResponseAt;
  final String? officialResponderName;
  final bool clarificationRequested;
  final String? clarificationQuestion;
  final String? clarificationAnswer;
  final String? clarificationAttachmentUrl;
  final String? clarificationAnsweredAt;

  int get totalFeedback => supportCount + notUsefulCount;

  int? get supportPercentage {
    if (totalFeedback == 0) {
      return null;
    }
    final value = (supportCount / totalFeedback) * 100;
    return value.round();
  }

  bool get needsClarification {
    if (clarificationRequested) return true;
    final rStatus = repStatus.toLowerCase().trim();
    return rStatus == 'needs_clarification' || rStatus == 'clarify' || rStatus == 'incomplete';
  }

  Suggestion copyWith({
    int? supportCount,
    int? notUsefulCount,
    SuggestionFeedback? userFeedback,
    SuggestionStatus? status,
    List<SuggestionTimelineStep>? timeline,
    String? officialResponse,
    String? officialResponseAt,
    String? officialResponderName,
    bool? clarificationRequested,
    String? clarificationQuestion,
    String? clarificationAnswer,
    String? clarificationAttachmentUrl,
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
      attachmentUrl: attachmentUrl,
      attachmentName: attachmentName,
      attachmentSize: attachmentSize,
      attachmentMime: attachmentMime,
      targetRepresentativeId: targetRepresentativeId,
      targetOfficeName: targetOfficeName,
      timeline: timeline ?? this.timeline,
      officialResponse: officialResponse ?? this.officialResponse,
      officialResponseAt: officialResponseAt ?? this.officialResponseAt,
      officialResponderName: officialResponderName ?? this.officialResponderName,
      clarificationRequested: clarificationRequested ?? this.clarificationRequested,
      clarificationQuestion: clarificationQuestion ?? this.clarificationQuestion,
      clarificationAnswer: clarificationAnswer ?? this.clarificationAnswer,
      clarificationAttachmentUrl: clarificationAttachmentUrl ?? this.clarificationAttachmentUrl,
      clarificationAnsweredAt: clarificationAnsweredAt,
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
    this.attachmentUrl,
    this.attachmentName,
    this.attachmentSize,
    this.attachmentMime,
    this.targetRepresentativeId,
    this.targetOfficeName,
  });

  final SuggestionType suggestionType;
  final LocationScope locationScope;
  final SuggestionLocation location;
  final String title;
  final String description;
  final bool publishToPeopleNetwork;
  final List<String> relatedDomains;
  final String? attachmentUrl;
  final String? attachmentName;
  final int? attachmentSize;
  final String? attachmentMime;
  final int? targetRepresentativeId;
  final String? targetOfficeName;
}

class SuggestionCommentItem {
  const SuggestionCommentItem({
    required this.id,
    required this.suggestionId,
    required this.authorId,
    required this.authorName,
    this.authorAvatar,
    this.authorRole = 'citizen',
    required this.body,
    this.isOffice = false,
    this.officeTitle,
    required this.createdAt,
  });

  final String id;
  final String suggestionId;
  final String authorId;
  final String authorName;
  final String? authorAvatar;
  final String authorRole;
  final String body;
  final bool isOffice;
  final String? officeTitle;
  final String createdAt;

  String get authorInitial {
    final trimmed = authorName.trim();
    if (trimmed.isEmpty) return 'ش';
    return trimmed.characters.first;
  }

  factory SuggestionCommentItem.fromJson(Map<String, dynamic> json) {
    return SuggestionCommentItem(
      id: json['id']?.toString() ?? '',
      suggestionId: json['suggestionId']?.toString() ?? '',
      authorId: json['authorId']?.toString() ?? '',
      authorName: json['authorName']?.toString() ?? 'شهروند',
      authorAvatar: json['authorAvatar']?.toString(),
      authorRole: json['authorRole']?.toString() ?? 'citizen',
      body: json['body']?.toString() ?? '',
      isOffice: json['isOffice'] == true,
      officeTitle: json['officeTitle']?.toString(),
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'suggestionId': suggestionId,
        'authorId': authorId,
        'authorName': authorName,
        'authorAvatar': authorAvatar,
        'authorRole': authorRole,
        'body': body,
        'isOffice': isOffice,
        'officeTitle': officeTitle,
        'createdAt': createdAt,
      };
}
