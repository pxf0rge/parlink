import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/home/presentation/utils/home_icon_mapper.dart';

class UserProfileSummary {
  const UserProfileSummary({
    required this.userName,
    required this.profileCompletionPercentage,
    required this.badgeTitle,
    required this.badgeIcon,
    this.avatarUrl,
    this.cityId,
    this.cityName,
    this.electoralDistrict,
    this.showProfileCompletionCard = true,
    this.missingProfileFields = const [],
    this.sharafRoleId,
    this.sharafRoleTitle,
  });

  final String userName;
  final int profileCompletionPercentage;
  final String badgeTitle;
  final IconData badgeIcon;
  final String? avatarUrl;
  final int? cityId;
  final String? cityName;
  final String? electoralDistrict;
  final bool showProfileCompletionCard;
  final List<String> missingProfileFields;
  final String? sharafRoleId;
  final String? sharafRoleTitle;

  bool get isSharafUser =>
      sharafRoleId != null &&
      sharafRoleId!.isNotEmpty &&
      sharafRoleId != 'citizen';

  bool get isProfileComplete => profileCompletionPercentage >= 100;

  String get greeting => 'سلام $userName';

  String get completionHint {
    if (isProfileComplete) return 'پروفایل تکمیل شده';
    if (missingProfileFields.isNotEmpty) {
      return 'برای تکمیل: ${_missingLabel(missingProfileFields.first)}';
    }
    return 'پروفایل خود را کامل کنید';
  }

  static String _missingLabel(String field) {
    return switch (field) {
      'firstName' => 'نام',
      'lastName' => 'نام خانوادگی',
      'phoneNumber' => 'شماره موبایل',
      'city' => 'شهر',
      'electoralDistrict' => 'حوزه انتخابیه',
      'avatar' => 'تصویر پروفایل',
      'email' => 'ایمیل',
      'gender' => 'جنسیت',
      'birthDate' => 'تاریخ تولد',
      _ => field,
    };
  }

  factory UserProfileSummary.fromHomeProfile(Map<String, dynamic> json) {
    final fullName = json['fullName'] as String? ?? '';
    final firstName = json['firstName'] as String? ?? '';
    final rawCityId = json['cityId'] ?? json['city_id'];
    return UserProfileSummary(
      userName: fullName.isNotEmpty ? fullName : firstName,
      profileCompletionPercentage:
          json['profileCompletionPercentage'] as int? ?? 0,
      badgeTitle: json['cityName'] as String? ?? 'شهروند Parlink',
      badgeIcon: Icons.verified_outlined,
      avatarUrl: json['avatarUrl'] as String?,
      cityId: rawCityId is int ? rawCityId : int.tryParse(rawCityId?.toString() ?? ''),
      cityName: json['cityName'] as String?,
      electoralDistrict: json['electoralDistrict'] as String?,
      showProfileCompletionCard:
          json['showProfileCompletionCard'] as bool? ?? false,
      missingProfileFields: (json['missingProfileFields'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      sharafRoleId: json['sharafRoleId'] as String?,
      sharafRoleTitle: json['sharafRoleTitle'] as String?,
    );
  }
}

class HomeHeroItem {
  const HomeHeroItem({
    required this.title,
    required this.description,
    required this.cta,
    required this.icon,
    this.accent = AppColors.primary,
    this.route = '',
    this.imageAsset,
    this.imageUrl,
  });

  factory HomeHeroItem.fromJson(Map<String, dynamic> json) {
    String? rawImage = (json['imageUrl'] ?? json['image_url']) as String?;
    if (rawImage != null && rawImage.trim().isNotEmpty) {
      final trimmed = rawImage.trim();
      if (!trimmed.startsWith('http://') && !trimmed.startsWith('https://')) {
        final clean = trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
        rawImage = 'https://parlinkapp.ir/parlink_backend/$clean';
      }
    } else {
      rawImage = null;
    }

    return HomeHeroItem(
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      cta: (json['ctaText'] ?? json['cta_text']) as String? ?? 'مشاهده',
      icon: HomeIconMapper.icon(json['icon'] as String?),
      accent: HomeIconMapper.accent(json['icon'] as String?),
      route: (json['linkRoute'] ?? json['link_route']) as String? ?? '',
      imageUrl: rawImage,
      imageAsset: json['imageAsset'] as String?,
    );
  }

  final String title;
  final String description;
  final String cta;
  final IconData icon;
  final Color accent;
  final String route;
  final String? imageAsset;
  final String? imageUrl;

  bool get hasImage =>
      (imageUrl != null && imageUrl!.trim().isNotEmpty) ||
      (imageAsset != null && imageAsset!.trim().isNotEmpty);

  HomeHeroItem copyWith({
    String? title,
    String? description,
    String? cta,
    IconData? icon,
    Color? accent,
    String? route,
    String? imageAsset,
    String? imageUrl,
  }) {
    return HomeHeroItem(
      title: title ?? this.title,
      description: description ?? this.description,
      cta: cta ?? this.cta,
      icon: icon ?? this.icon,
      accent: accent ?? this.accent,
      route: route ?? this.route,
      imageAsset: imageAsset ?? this.imageAsset,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }
}

class QuickAccessItem {
  const QuickAccessItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.accent = AppColors.primary,
    this.route = '',
  });

  factory QuickAccessItem.fromJson(Map<String, dynamic> json) {
    return QuickAccessItem(
      id: json['itemKey'] as String? ?? '',
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      icon: HomeIconMapper.icon(json['icon'] as String?),
      accent: HomeIconMapper.accent(json['icon'] as String?),
      route: json['route'] as String? ?? '',
    );
  }

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final String route;
}

class HomeTopicItem {
  const HomeTopicItem({
    required this.key,
    required this.label,
  });

  factory HomeTopicItem.fromJson(Map<String, dynamic> json) => HomeTopicItem(
        key: json['key'] as String? ?? '',
        label: json['label'] as String? ?? '',
      );

  final String key;
  final String label;
}

class CivicUpdateItem {
  const CivicUpdateItem({
    required this.id,
    required this.type,
    required this.title,
    required this.description,
    required this.actionText,
    required this.timeLabel,
    required this.icon,
    this.accent = AppColors.primary,
    this.isLocal = false,
    this.topicKey,
    this.topicLabel,
    this.isTopicMatch = false,
  });

  factory CivicUpdateItem.fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String? ?? '';
    return CivicUpdateItem(
      id: json['id'] as int? ?? 0,
      type: type,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      actionText: json['actionText'] as String? ?? 'مشاهده',
      timeLabel: json['timeLabel'] as String? ?? '',
      icon: HomeIconMapper.civicTypeIcon(type),
      accent: HomeIconMapper.civicTypeAccent(type),
      isLocal: json['isLocal'] as bool? ?? false,
      topicKey: json['topicKey'] as String?,
      topicLabel: json['topicLabel'] as String?,
      isTopicMatch: json['isTopicMatch'] as bool? ?? false,
    );
  }

  final int id;
  final String type;
  final String title;
  final String description;
  final String actionText;
  final String timeLabel;
  final IconData icon;
  final Color accent;
  final bool isLocal;
  final String? topicKey;
  final String? topicLabel;
  final bool isTopicMatch;
}

class FeedPreferences {
  const FeedPreferences({
    required this.showSessions,
    required this.showLaws,
    required this.showRepActivity,
    required this.showHotSuggestions,
  });

  factory FeedPreferences.fromJson(Map<String, dynamic> json) {
    return FeedPreferences(
      showSessions: json['showSessions'] as bool? ?? true,
      showLaws: json['showLaws'] as bool? ?? true,
      showRepActivity: json['showRepActivity'] as bool? ?? true,
      showHotSuggestions: json['showHotSuggestions'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
        'showSessions': showSessions,
        'showLaws': showLaws,
        'showRepActivity': showRepActivity,
        'showHotSuggestions': showHotSuggestions,
      };

  final bool showSessions;
  final bool showLaws;
  final bool showRepActivity;
  final bool showHotSuggestions;
}

class LawGameTeaser {
  const LawGameTeaser({
    required this.title,
    required this.description,
    required this.ctaText,
    required this.route,
    required this.available,
  });

  factory LawGameTeaser.fromJson(Map<String, dynamic> json) {
    return LawGameTeaser(
      title: json['title'] as String? ?? 'قانون روز',
      description: json['description'] as String? ?? '',
      ctaText: json['ctaText'] as String? ?? 'شروع',
      route: json['route'] as String? ?? 'law_game',
      available: json['available'] as bool? ?? false,
    );
  }

  final String title;
  final String description;
  final String ctaText;
  final String route;
  final bool available;
}

class HomePayload {
  const HomePayload({
    required this.profile,
    required this.banners,
    required this.quickAccess,
    required this.civicUpdates,
    required this.feedPreferences,
    required this.lawGameTeaser,
    this.selectedTopics = const [],
    this.pointsBalance = 0,
    this.lifetimeEarned = 0,
    this.badgeCount = 0,
  });

  factory HomePayload.fromJson(Map<String, dynamic> json) {
    final points = json['points'] as Map<String, dynamic>? ?? const {};
    return HomePayload(
      profile: UserProfileSummary.fromHomeProfile(
        json['profile'] as Map<String, dynamic>? ?? {},
      ),
      banners: (json['banners'] as List<dynamic>? ?? [])
          .map((e) => HomeHeroItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      quickAccess: (json['quickAccess'] as List<dynamic>? ?? [])
          .map((e) => QuickAccessItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      civicUpdates: (json['civicUpdates'] as List<dynamic>? ?? [])
          .map((e) => CivicUpdateItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      feedPreferences: FeedPreferences.fromJson(
        json['feedPreferences'] as Map<String, dynamic>? ?? {},
      ),
      lawGameTeaser: LawGameTeaser.fromJson(
        json['lawGameTeaser'] as Map<String, dynamic>? ?? {},
      ),
      selectedTopics: (json['selectedTopics'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(HomeTopicItem.fromJson)
          .toList(),
      pointsBalance: (points['balance'] as num?)?.toInt() ?? 0,
      lifetimeEarned: (points['lifetimeEarned'] as num?)?.toInt() ?? 0,
      badgeCount: (points['badgeCount'] as num?)?.toInt() ?? 0,
    );
  }

  final UserProfileSummary profile;
  final List<HomeHeroItem> banners;
  final List<QuickAccessItem> quickAccess;
  final List<CivicUpdateItem> civicUpdates;
  final FeedPreferences feedPreferences;
  final LawGameTeaser lawGameTeaser;
  final List<HomeTopicItem> selectedTopics;
  final int pointsBalance;
  final int lifetimeEarned;
  final int badgeCount;
}
