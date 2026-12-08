class OnboardingFeatureModel {
  const OnboardingFeatureModel({
    required this.label,
    required this.iconKey,
  });

  factory OnboardingFeatureModel.fromJson(Map<String, dynamic> json) {
    return OnboardingFeatureModel(
      label: json['label'] as String? ?? '',
      iconKey: json['icon'] as String? ?? 'chat',
    );
  }

  final String label;
  final String iconKey;
}

class OnboardingBadgeModel {
  const OnboardingBadgeModel({
    required this.title,
    required this.subtitle,
    required this.iconKey,
  });

  factory OnboardingBadgeModel.fromJson(Map<String, dynamic> json) {
    return OnboardingBadgeModel(
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      iconKey: json['icon'] as String? ?? 'award',
    );
  }

  final String title;
  final String subtitle;
  final String iconKey;
}

class OnboardingPageModel {
  const OnboardingPageModel({
    required this.pageTitle,
    required this.pageText,
    required this.btnText,
    required this.pageImg,
    this.features = const [],
    this.badge,
  });

  factory OnboardingPageModel.fromJson(Map<String, dynamic> json) {
    final featuresRaw = json['features'] as List<dynamic>? ?? const [];
    final badgeRaw = json['badge'];
    return OnboardingPageModel(
      pageTitle: json['pageTitle'] as String,
      pageText: json['pageText'] as String,
      btnText: json['btnText'] as String,
      pageImg: (json['pageImg'] as String).replaceAll('\\', '/'),
      features: featuresRaw
          .whereType<Map<String, dynamic>>()
          .map(OnboardingFeatureModel.fromJson)
          .toList(),
      badge: badgeRaw is Map<String, dynamic>
          ? OnboardingBadgeModel.fromJson(badgeRaw)
          : null,
    );
  }

  final String pageTitle;
  final String pageText;
  final String btnText;
  final String pageImg;
  final List<OnboardingFeatureModel> features;
  final OnboardingBadgeModel? badge;
}
