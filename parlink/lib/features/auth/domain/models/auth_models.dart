class AuthUser {
  const AuthUser({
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

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id'] as int,
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      phoneNumber: json['phoneNumber'] as String?,
      email: json['email'] as String?,
      cityId: _asInt(json['cityId']),
      cityName: json['cityName'] as String?,
      provinceId: _asInt(json['provinceId']),
      province: json['province'] as String?,
      electoralDistrict: json['electoralDistrict'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      gender: json['gender'] as String?,
      birthDate: json['birthDate'] as String?,
      bio: json['bio'] as String?,
      profileCompleted: json['profileCompleted'] as bool? ?? false,
      role: json['role'] as String?,
      representationPeriod: json['representationPeriod'] as String?,
      supervisorFullName: json['supervisorFullName'] as String?,
      councilRole: json['councilRole'] as String?,
      commission: json['commission'] as String?,
      councilId: _asInt(json['councilId']),
      councilMemberId: _asInt(json['councilMemberId']),
      sharafRoleId: json['sharafRoleId'] as String?,
      sharafRoleTitle: json['sharafRoleTitle'] as String?,
    );
  }

  AuthUser copyWith({
    String? firstName,
    String? lastName,
    String? fullName,
    String? phoneNumber,
    String? email,
    int? cityId,
    String? cityName,
    int? provinceId,
    String? province,
    String? electoralDistrict,
    String? avatarUrl,
    String? gender,
    String? birthDate,
    String? bio,
    bool? profileCompleted,
    String? role,
    String? representationPeriod,
    String? supervisorFullName,
    String? councilRole,
    String? commission,
    int? councilId,
    int? councilMemberId,
    String? sharafRoleId,
    String? sharafRoleTitle,
  }) {
    return AuthUser(
      id: id,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      cityId: cityId ?? this.cityId,
      cityName: cityName ?? this.cityName,
      provinceId: provinceId ?? this.provinceId,
      province: province ?? this.province,
      electoralDistrict: electoralDistrict ?? this.electoralDistrict,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      gender: gender ?? this.gender,
      birthDate: birthDate ?? this.birthDate,
      bio: bio ?? this.bio,
      profileCompleted: profileCompleted ?? this.profileCompleted,
      role: role ?? this.role,
      representationPeriod: representationPeriod ?? this.representationPeriod,
      supervisorFullName: supervisorFullName ?? this.supervisorFullName,
      councilRole: councilRole ?? this.councilRole,
      commission: commission ?? this.commission,
      councilId: councilId ?? this.councilId,
      councilMemberId: councilMemberId ?? this.councilMemberId,
      sharafRoleId: sharafRoleId ?? this.sharafRoleId,
      sharafRoleTitle: sharafRoleTitle ?? this.sharafRoleTitle,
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
  bool get isSharafUser => sharafRoleId != null && sharafRoleId!.isNotEmpty && sharafRoleId != 'citizen';

  String get displayName => fullName.isNotEmpty ? fullName : firstName;
}

class ProvinceOption {
  const ProvinceOption({
    required this.id,
    required this.name,
  });

  factory ProvinceOption.fromJson(Map<String, dynamic> json) {
    return ProvinceOption(
      id: _asInt(json['id']) ?? 0,
      name: json['name'] as String? ?? '',
    );
  }

  final int id;
  final String name;
}

class CityOption {
  const CityOption({
    required this.id,
    required this.name,
    required this.provinceId,
    required this.province,
    this.electoralDistrict,
  });

  factory CityOption.fromJson(Map<String, dynamic> json) {
    return CityOption(
      id: _asInt(json['id']) ?? 0,
      name: json['name'] as String? ?? '',
      provinceId: _asInt(json['provinceId']) ?? 0,
      province: json['province'] as String? ?? '',
      electoralDistrict: json['electoralDistrict'] as String?,
    );
  }

  final int id;
  final String name;
  final int provinceId;
  final String province;
  final String? electoralDistrict;

  String get label => name;
}

int? _asInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

class AuthSession {
  const AuthSession({required this.user});

  final AuthUser user;
}

class RegistrationPrefill {
  const RegistrationPrefill({
    this.firstName = '',
    this.lastName = '',
    this.email,
  });

  final String firstName;
  final String lastName;
  final String? email;
}
