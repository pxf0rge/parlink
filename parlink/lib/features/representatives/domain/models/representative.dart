class Representative {
  const Representative({
    required this.id,
    required this.sourceId,
    required this.periodNo,
    required this.fullName,
    this.firstName,
    this.lastName,
    this.provinceName,
    this.provinceId,
    this.cityName,
    this.cityId,
    this.electoralDistrict,
    this.constituencyLabel,
    this.photoUrl,
    this.sourceUrl,
    this.onParlink = false,
    this.userId,
    this.isFollowing = false,
  });

  factory Representative.fromJson(Map<String, dynamic> json) {
    return Representative(
      id: _asInt(json['id']),
      sourceId: json['sourceId']?.toString() ?? '',
      periodNo: _asInt(json['periodNo']),
      fullName: json['fullName'] as String? ?? '',
      firstName: json['firstName'] as String?,
      lastName: json['lastName'] as String?,
      provinceName: json['provinceName'] as String?,
      provinceId: _asIntNullable(json['provinceId']),
      cityName: json['cityName'] as String?,
      cityId: _asIntNullable(json['cityId']),
      electoralDistrict: json['electoralDistrict'] as String?,
      constituencyLabel: json['constituencyLabel'] as String?,
      photoUrl: json['photoUrl'] as String?,
      sourceUrl: json['sourceUrl'] as String?,
      onParlink: json['onParlink'] == true,
      userId: _asIntNullable(json['userId']),
      isFollowing: json['isFollowing'] == true,
    );
  }

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static int? _asIntNullable(Object? value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  final int id;
  final String sourceId;
  final int periodNo;
  final String fullName;
  final String? firstName;
  final String? lastName;
  final String? provinceName;
  final int? provinceId;
  final String? cityName;
  final int? cityId;
  final String? electoralDistrict;
  final String? constituencyLabel;
  final String? photoUrl;
  final String? sourceUrl;
  final bool onParlink;
  final int? userId;
  final bool isFollowing;

  /// شناسه کاربر نماینده در پارلینک (برای فالو و چت).
  int? get parlinkUserId => userId ?? (onParlink && id > 0 ? id : null);

  Representative copyWith({bool? isFollowing}) {
    return Representative(
      id: id,
      sourceId: sourceId,
      periodNo: periodNo,
      fullName: fullName,
      firstName: firstName,
      lastName: lastName,
      provinceName: provinceName,
      provinceId: provinceId,
      cityName: cityName,
      cityId: cityId,
      electoralDistrict: electoralDistrict,
      constituencyLabel: constituencyLabel,
      photoUrl: photoUrl,
      sourceUrl: sourceUrl,
      onParlink: onParlink,
      userId: userId,
      isFollowing: isFollowing ?? this.isFollowing,
    );
  }
}

class RepresentativeListResult {
  const RepresentativeListResult({
    required this.items,
    required this.total,
    required this.page,
    required this.perPage,
    required this.periodNo,
  });

  factory RepresentativeListResult.fromJson(Map<String, dynamic> json) {
    return RepresentativeListResult(
      items: (json['items'] as List<dynamic>? ?? [])
          .map((e) => Representative.fromJson(e as Map<String, dynamic>))
          .toList(),
      total: Representative._asInt(json['total']),
      page: Representative._asInt(json['page']) == 0
          ? 1
          : Representative._asInt(json['page']),
      perPage: Representative._asInt(json['perPage']) == 0
          ? 24
          : Representative._asInt(json['perPage']),
      periodNo: Representative._asInt(json['periodNo']),
    );
  }

  final List<Representative> items;
  final int total;
  final int page;
  final int perPage;
  final int periodNo;

  bool get hasMore => page * perPage < total;
}
