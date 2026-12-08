enum MediaType {
  newsAgency,
  newspaper,
  webNews,
  publication,
  magazine,
  radio,
  tv,
  local,
  other;

  String get label => switch (this) {
        MediaType.newsAgency => 'خبرگزاری',
        MediaType.newspaper => 'روزنامه',
        MediaType.webNews => 'پایگاه خبری',
        MediaType.publication => 'نشریه',
        MediaType.magazine => 'مجله',
        MediaType.radio => 'رادیو',
        MediaType.tv => 'تلویزیون',
        MediaType.local => 'رسانه محلی',
        MediaType.other => 'سایر',
      };

  static MediaType fromString(String? raw) => switch ((raw ?? '').toLowerCase()) {
        'newsagency' || 'news_agency' || 'خبرگزاری' => MediaType.newsAgency,
        'newspaper' || 'روزنامه' => MediaType.newspaper,
        'webnews' || 'web_news' || 'پایگاه خبری' => MediaType.webNews,
        'publication' || 'نشریه' => MediaType.publication,
        'magazine' || 'مجله' => MediaType.magazine,
        'radio' || 'رادیو' => MediaType.radio,
        'tv' || 'تلویزیون' => MediaType.tv,
        'local' || 'رسانه محلی' => MediaType.local,
        _ => MediaType.other,
      };
}

class MediaOrganization {
  const MediaOrganization({
    required this.id,
    required this.name,
    required this.type,
    required this.province,
    required this.city,
    required this.managerName,
    this.licenseNumber = '',
    this.licenseIssuer = '',
    this.licenseExpiryLabel = '',
    this.description = '',
    this.verified = false,
    this.postsCount = 0,
    this.remoteId,
  });

  final String id;
  final String name;
  final MediaType type;
  final String province;
  final String city;
  final String managerName;
  final String licenseNumber;
  final String licenseIssuer;
  final String licenseExpiryLabel;
  final String description;
  final bool verified;
  final int postsCount;
  final int? remoteId;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'م';
    String first(String s) => String.fromCharCode(s.runes.first);
    if (parts.length == 1) return first(parts.first);
    return '${first(parts.first)}${first(parts.last)}';
  }

  String get locationLabel => '$province · $city';

  factory MediaOrganization.fromJson(Map<String, dynamic> json) {
    return MediaOrganization(
      id: (json['id'] ?? json['remoteId'] ?? '').toString(),
      name: json['name']?.toString() ?? 'رسانه',
      type: MediaType.fromString(json['type']?.toString()),
      province: json['province']?.toString() ?? 'تهران',
      city: json['city']?.toString() ?? 'تهران',
      managerName: json['managerName']?.toString() ?? '',
      licenseNumber: json['licenseNumber']?.toString() ?? '',
      licenseIssuer: json['licenseIssuer']?.toString() ?? '',
      licenseExpiryLabel: json['licenseExpiry']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      verified: json['status'] == 'approved' || json['verified'] == true,
      postsCount: (json['postsCount'] as num?)?.toInt() ?? 0,
      remoteId: (json['id'] as num?)?.toInt(),
    );
  }
}

class MediaPost {
  const MediaPost({
    required this.id,
    required this.mediaId,
    required this.mediaName,
    required this.body,
    required this.dateLabel,
    required this.city,
    this.likes = 0,
    this.likedByMe = false,
    this.verified = true,
  });

  final String id;
  final String mediaId;
  final String mediaName;
  final String body;
  final String dateLabel;
  final String city;
  final int likes;
  final bool likedByMe;
  final bool verified;

  factory MediaPost.fromJson(Map<String, dynamic> json, [MediaOrganization? org]) {
    return MediaPost(
      id: (json['id'] ?? '').toString(),
      mediaId: (json['mediaId'] ?? org?.id ?? '').toString(),
      mediaName: json['mediaName']?.toString() ?? org?.name ?? 'رسانه رسمی',
      body: json['body']?.toString() ?? '',
      dateLabel: json['publishedAt']?.toString() ?? json['createdAt']?.toString() ?? '',
      city: json['city']?.toString() ?? org?.city ?? '',
      likes: (json['likesCount'] as num?)?.toInt() ?? (json['likes'] as num?)?.toInt() ?? 0,
      likedByMe: json['likedByMe'] == true,
      verified: true,
    );
  }
}
