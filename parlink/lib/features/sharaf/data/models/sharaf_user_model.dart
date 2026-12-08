class SharafUserModel {
  final int id;
  final String phone;
  final String roleId;
  final String fullName;
  final String? organization;
  final String? title;
  final String? expertiseArea;
  final int impactScore;
  final bool isActive;
  final bool isCoordinator;
  final String? avatarUrl;
  final Map<String, dynamic> privacySettings;

  const SharafUserModel({
    required this.id,
    required this.phone,
    required this.roleId,
    required this.fullName,
    this.organization,
    this.title,
    this.expertiseArea,
    this.impactScore = 0,
    this.isActive = true,
    this.isCoordinator = false,
    this.avatarUrl,
    this.privacySettings = const {},
  });

  factory SharafUserModel.fromJson(Map<String, dynamic> json) {
    return SharafUserModel(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      phone: json['phone']?.toString() ?? '',
      roleId: json['role_id']?.toString() ?? 'specialist',
      fullName: json['full_name']?.toString() ?? '',
      organization: json['organization']?.toString(),
      title: json['title']?.toString(),
      expertiseArea: json['expertise_area']?.toString(),
      impactScore: json['impact_score'] is int
          ? json['impact_score'] as int
          : int.tryParse(json['impact_score']?.toString() ?? '0') ?? 0,
      isActive: json['is_active'] == true || json['is_active'] == 1 || json['is_active'] == '1',
      isCoordinator: json['is_coordinator'] == true ||
          json['is_coordinator'] == 1 ||
          json['is_coordinator'] == '1',
      avatarUrl: json['avatar_url']?.toString() ?? json['avatarUrl']?.toString(),
      privacySettings: json['privacy_settings'] is Map<String, dynamic>
          ? json['privacy_settings'] as Map<String, dynamic>
          : {},
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'phone': phone,
      'role_id': roleId,
      'full_name': fullName,
      'organization': organization,
      'title': title,
      'expertise_area': expertiseArea,
      'impact_score': impactScore,
      'is_active': isActive,
      'is_coordinator': isCoordinator,
      'avatar_url': avatarUrl,
      'privacy_settings': privacySettings,
    };
  }

  SharafUserModel copyWith({
    int? id,
    String? phone,
    String? roleId,
    String? fullName,
    String? organization,
    String? title,
    String? expertiseArea,
    int? impactScore,
    bool? isActive,
    bool? isCoordinator,
    String? avatarUrl,
    Map<String, dynamic>? privacySettings,
  }) {
    return SharafUserModel(
      id: id ?? this.id,
      phone: phone ?? this.phone,
      roleId: roleId ?? this.roleId,
      fullName: fullName ?? this.fullName,
      organization: organization ?? this.organization,
      title: title ?? this.title,
      expertiseArea: expertiseArea ?? this.expertiseArea,
      impactScore: impactScore ?? this.impactScore,
      isActive: isActive ?? this.isActive,
      isCoordinator: isCoordinator ?? this.isCoordinator,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      privacySettings: privacySettings ?? this.privacySettings,
    );
  }
}
