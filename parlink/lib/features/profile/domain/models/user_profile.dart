class UserProfile {
  const UserProfile({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.fullName,
    this.phoneNumber,
    this.email,
    this.cityId,
    this.cityName,
    this.provinceId,
    this.province,
    this.electoralDistrict,
    this.avatarUrl,
    this.gender,
    this.birthDate,
    this.bio,
    required this.profileCompleted,
    required this.profileCompletionPercentage,
    this.missingProfileFields = const [],
    this.role,
    this.representationPeriod,
    this.supervisorFullName,
    this.councilRole,
    this.commission,
    this.councilId,
    this.councilMemberId,
    this.sharafRoleId,
    this.sharafRoleTitle,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as int? ?? 0,
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      phoneNumber: json['phoneNumber'] as String?,
      email: json['email'] as String?,
      cityId: json['cityId'] as int?,
      cityName: json['cityName'] as String?,
      provinceId: json['provinceId'] as int?,
      province: json['province'] as String?,
      electoralDistrict: json['electoralDistrict'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      gender: json['gender'] as String?,
      birthDate: json['birthDate'] as String?,
      bio: json['bio'] as String?,
      profileCompleted: json['profileCompleted'] as bool? ?? false,
      profileCompletionPercentage: json['profileCompletionPercentage'] as int? ?? 0,
      missingProfileFields: (json['missingProfileFields'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      role: json['role'] as String?,
      representationPeriod: json['representationPeriod'] as String?,
      supervisorFullName: json['supervisorFullName'] as String?,
      councilRole: json['councilRole'] as String?,
      commission: json['commission'] as String?,
      councilId: json['councilId'] as int?,
      councilMemberId: json['councilMemberId'] as int?,
      sharafRoleId: json['sharafRoleId'] as String?,
      sharafRoleTitle: json['sharafRoleTitle'] as String?,
    );
  }

  final int id;
  final String firstName;
  final String lastName;
  final String fullName;
  final String? phoneNumber;
  final String? email;
  final int? cityId;
  final String? cityName;
  final int? provinceId;
  final String? province;
  final String? electoralDistrict;
  final String? avatarUrl;
  final String? gender;
  final String? birthDate;
  final String? bio;
  final bool profileCompleted;
  final int profileCompletionPercentage;
  final List<String> missingProfileFields;
  final String? role;
  final String? representationPeriod;
  final String? supervisorFullName;
  final String? councilRole;
  final String? commission;
  final int? councilId;
  final int? councilMemberId;
  final String? sharafRoleId;
  final String? sharafRoleTitle;

  bool get isRepresentative => role == 'representative';
  bool get isOfficeChief => role == 'office_chief';
  bool get isCouncilMember => role == 'council_member';
  bool get isOfficial => isRepresentative || isOfficeChief || isCouncilMember;
  bool get isSharafUser =>
      sharafRoleId != null &&
      sharafRoleId!.isNotEmpty &&
      sharafRoleId != 'citizen';
}

class UserProfileInput {
  const UserProfileInput({
    required this.firstName,
    required this.lastName,
    required this.cityId,
    this.email,
    this.gender,
    this.birthDate,
    this.bio,
  });

  Map<String, dynamic> toJson() => {
        'firstName': firstName,
        'lastName': lastName,
        'cityId': cityId,
        if (email != null) 'email': email,
        if (gender != null) 'gender': gender,
        if (birthDate != null) 'birthDate': birthDate,
        if (bio != null) 'bio': bio,
      };

  final String firstName;
  final String lastName;
  final int cityId;
  final String? email;
  final String? gender;
  final String? birthDate;
  final String? bio;
}
