import 'package:flutter/material.dart';
import 'package:parlink/core/config/api_config.dart';

class CouncilMemberItem {
  const CouncilMemberItem({
    required this.id,
    required this.fullName,
    required this.role,
    required this.district,
    required this.commission,
    required this.bio,
    this.userId,
    this.party,
    this.photoUrl,
    this.phoneHint,
    this.termLabel = 'دوره ششم',
    this.followersCount = 0,
    this.isFollowed = false,
  });

  final int id;
  final int? userId;
  final String fullName;
  final String role;
  final String district;
  final String commission;
  final String bio;
  final String? party;
  final String? photoUrl;
  final String? phoneHint;
  final String termLabel;
  final int followersCount;
  final bool isFollowed;

  String? get fullPhotoUrl {
    if (photoUrl == null || photoUrl!.trim().isEmpty) return null;
    final url = photoUrl!.trim();
    if (url.startsWith('http://') || url.startsWith('https://')) return url;
    if (url.startsWith('/')) {
      final base = ApiConfig.baseUrl.replaceAll('/parlink_backend', '');
      return '$base$url';
    }
    return '${ApiConfig.baseUrl}/$url';
  }

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '؟';
    return parts.first.characters.first;
  }

  factory CouncilMemberItem.fromJson(Map<String, dynamic> json) {
    return CouncilMemberItem(
      id: int.tryParse('${json['id']}') ?? 0,
      userId: json['user_id'] != null ? int.tryParse('${json['user_id']}') : null,
      fullName: json['full_name']?.toString() ?? '',
      role: json['role']?.toString() ?? 'عضو شورا',
      district: json['district']?.toString() ?? '',
      commission: json['commission']?.toString() ?? '',
      bio: json['bio']?.toString() ?? '',
      party: json['party']?.toString(),
      photoUrl: json['photo_url']?.toString(),
      phoneHint: json['phone_hint']?.toString(),
      termLabel: json['term_label']?.toString() ?? 'دوره ششم',
      followersCount: int.tryParse('${json['followers_count']}') ?? 0,
      isFollowed: json['is_followed'] == true || json['is_followed'] == 1,
    );
  }

  CouncilMemberItem copyWith({bool? isFollowed, int? followersCount}) {
    return CouncilMemberItem(
      id: id,
      userId: userId,
      fullName: fullName,
      role: role,
      district: district,
      commission: commission,
      bio: bio,
      party: party,
      photoUrl: photoUrl,
      phoneHint: phoneHint,
      termLabel: termLabel,
      followersCount: followersCount ?? this.followersCount,
      isFollowed: isFollowed ?? this.isFollowed,
    );
  }
}

class CityResolutionTimelineStep {
  const CityResolutionTimelineStep({
    required this.id,
    required this.stepTitle,
    this.stepDate = '',
    this.status = 'completed',
    this.description,
  });

  final int id;
  final String stepTitle;
  final String stepDate;
  final String status;
  final String? description;

  factory CityResolutionTimelineStep.fromJson(Map<String, dynamic> json) {
    return CityResolutionTimelineStep(
      id: int.tryParse('${json['id']}') ?? 0,
      stepTitle: json['step_title']?.toString() ?? '',
      stepDate: json['step_date']?.toString() ?? '',
      status: json['status']?.toString() ?? 'completed',
      description: json['description']?.toString(),
    );
  }
}

class CityResolutionReport {
  const CityResolutionReport({
    required this.id,
    required this.title,
    this.reporterName,
    this.progressPercent,
    required this.reportText,
    this.attachmentUrl,
    this.createdAt = '',
  });

  final int id;
  final String title;
  final String? reporterName;
  final int? progressPercent;
  final String reportText;
  final String? attachmentUrl;
  final String createdAt;

  factory CityResolutionReport.fromJson(Map<String, dynamic> json) {
    return CityResolutionReport(
      id: int.tryParse('${json['id']}') ?? 0,
      title: json['title']?.toString() ?? '',
      reporterName: json['reporter_name']?.toString(),
      progressPercent: json['progress_percent'] != null
          ? int.tryParse('${json['progress_percent']}')
          : null,
      reportText: json['report_text']?.toString() ?? '',
      attachmentUrl: json['attachment_url']?.toString(),
      createdAt: json['created_at']?.toString() ?? '',
    );
  }
}

class CityResolutionItem {
  const CityResolutionItem({
    required this.id,
    required this.title,
    required this.summary,
    required this.status,
    required this.category,
    this.body,
    this.dateLabel = '',
    this.cityName = 'تهران',
    this.progressPercent = 0,
    this.executiveBody,
    this.budget,
    this.timeline = const [],
    this.reports = const [],
  });

  final int id;
  final String title;
  final String summary;
  final String? body;
  final String status;
  final String category;
  final String dateLabel;
  final String cityName;
  final int progressPercent;
  final String? executiveBody;
  final String? budget;
  final List<CityResolutionTimelineStep> timeline;
  final List<CityResolutionReport> reports;

  factory CityResolutionItem.fromJson(Map<String, dynamic> json) {
    final rawTimeline = json['timeline'] as List<dynamic>? ?? const [];
    final rawReports = json['reports'] as List<dynamic>? ?? const [];

    return CityResolutionItem(
      id: int.tryParse('${json['id']}') ?? 0,
      title: json['title']?.toString() ?? '',
      summary: json['summary']?.toString() ?? '',
      body: json['body']?.toString(),
      status: json['status']?.toString() ?? 'در حال پیگیری',
      category: json['category']?.toString() ?? 'عمومی',
      dateLabel: json['date_label']?.toString() ?? '',
      cityName: json['city_name']?.toString() ?? 'تهران',
      progressPercent: int.tryParse('${json['progress_percent']}') ?? 0,
      executiveBody: json['executive_body']?.toString(),
      budget: json['budget']?.toString(),
      timeline: rawTimeline
          .whereType<Map<String, dynamic>>()
          .map(CityResolutionTimelineStep.fromJson)
          .toList(),
      reports: rawReports
          .whereType<Map<String, dynamic>>()
          .map(CityResolutionReport.fromJson)
          .toList(),
    );
  }

  Color get statusColor {
    return switch (status) {
      'تصویب‌شده' => const Color(0xFF059669),
      'در حال اجرا' => const Color(0xFF0284C7),
      'در بررسی' => const Color(0xFFD97706),
      'پیشنهادی' => const Color(0xFF7C3AED),
      _ => const Color(0xFF00A898),
    };
  }
}

class CouncilCommissionItem {
  const CouncilCommissionItem({
    required this.id,
    required this.title,
    required this.description,
  });

  final int id;
  final String title;
  final String description;

  factory CouncilCommissionItem.fromJson(Map<String, dynamic> json) {
    return CouncilCommissionItem(
      id: int.tryParse('${json['id']}') ?? 0,
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
    );
  }
}

class CouncilFactItem {
  const CouncilFactItem({
    required this.title,
    required this.body,
    required this.iconName,
  });

  final String title;
  final String body;
  final String iconName;

  IconData get icon {
    return switch (iconName) {
      'how_to_vote' => Icons.how_to_vote_rounded,
      'account_balance_wallet' => Icons.account_balance_wallet_rounded,
      'location_city' => Icons.location_city_rounded,
      'forum' => Icons.forum_rounded,
      _ => Icons.info_outline_rounded,
    };
  }

  factory CouncilFactItem.fromJson(Map<String, dynamic> json) {
    return CouncilFactItem(
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      iconName: json['icon']?.toString() ?? 'info',
    );
  }
}

class CouncilInfo {
  const CouncilInfo({
    required this.id,
    required this.cityName,
    required this.termLabel,
    required this.termSubtitle,
    required this.overview,
    required this.stats,
    required this.commissions,
    required this.facts,
  });

  final int id;
  final String cityName;
  final String termLabel;
  final String termSubtitle;
  final String overview;
  final List<(String, String, IconData)> stats;
  final List<CouncilCommissionItem> commissions;
  final List<CouncilFactItem> facts;

  factory CouncilInfo.fromJson(Map<String, dynamic> json) {
    final c = json['council'] as Map<String, dynamic>? ?? (json.containsKey('id') ? json : {});
    final rawStats = (json['stats'] as List<dynamic>?) ??
        (json['stats_cache'] as List<dynamic>?) ??
        (c['stats_cache'] as List<dynamic>?) ??
        [];
    final statsList = <(String, String, IconData)>[];
    for (final s in rawStats) {
      if (s is Map<String, dynamic>) {
        final count = s['count']?.toString() ?? '۰';
        final label = s['label']?.toString() ?? '';
        final iconName = s['icon']?.toString() ?? '';
        final icon = switch (iconName) {
          'groups' => Icons.groups_rounded,
          'account_tree' => Icons.account_tree_rounded,
          'gavel' => Icons.gavel_rounded,
          'event_note' => Icons.event_note_rounded,
          _ => Icons.star_rounded,
        };
        statsList.add((count, label, icon));
      }
    }

    final rawComm = (json['commissions'] as List<dynamic>?) ?? [];
    final commissionsList = rawComm
        .whereType<Map<String, dynamic>>()
        .map(CouncilCommissionItem.fromJson)
        .toList();

    final rawFacts = (json['facts'] as List<dynamic>?) ?? [];
    final factsList = rawFacts
        .whereType<Map<String, dynamic>>()
        .map(CouncilFactItem.fromJson)
        .toList();

    return CouncilInfo(
      id: int.tryParse('${c['id']}') ?? 0,
      cityName: c['city_name']?.toString() ?? 'تهران',
      termLabel: c['term_label']?.toString() ?? 'دوره ششم',
      termSubtitle: c['term_subtitle']?.toString() ?? 'شورای اسلامی شهر و مدیریت شهری',
      overview: c['overview']?.toString() ?? '',
      stats: statsList,
      commissions: commissionsList,
      facts: factsList,
    );
  }
}

class CouncilSuggestionItem {
  const CouncilSuggestionItem({
    required this.id,
    required this.councilId,
    required this.authorName,
    required this.commissionTitle,
    required this.district,
    required this.title,
    required this.description,
    required this.status,
    required this.supportCount,
    required this.supportedByMe,
    this.createdAt,
  });

  final int id;
  final int councilId;
  final String authorName;
  final String commissionTitle;
  final String district;
  final String title;
  final String description;
  final String status;
  final int supportCount;
  final bool supportedByMe;
  final String? createdAt;

  factory CouncilSuggestionItem.fromJson(Map<String, dynamic> json) {
    return CouncilSuggestionItem(
      id: int.tryParse('${json['id']}') ?? 0,
      councilId: int.tryParse('${json['council_id']}') ?? 0,
      authorName: json['author_name']?.toString() ?? 'شهروند',
      commissionTitle: json['commission_title']?.toString() ?? '',
      district: json['district']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      status: json['status']?.toString() ?? 'under_review',
      supportCount: int.tryParse('${json['support_count']}') ?? 0,
      supportedByMe: json['supported_by_me'] == true || json['supported_by_me'] == 1,
      createdAt: json['created_at']?.toString(),
    );
  }

  CouncilSuggestionItem copyWith({
    bool? supportedByMe,
    int? supportCount,
  }) {
    return CouncilSuggestionItem(
      id: id,
      councilId: councilId,
      authorName: authorName,
      commissionTitle: commissionTitle,
      district: district,
      title: title,
      description: description,
      status: status,
      supportCount: supportCount ?? this.supportCount,
      supportedByMe: supportedByMe ?? this.supportedByMe,
      createdAt: createdAt,
    );
  }
}

