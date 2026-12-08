/// تطبیق استان/شهر شهروند با نماینده — برای اجازهٔ پیام.
bool canMessageRepresentative({
  int? userProvinceId,
  String? userProvince,
  int? userCityId,
  String? userCity,
  int? repProvinceId,
  String? repProvince,
  int? repCityId,
  String? repCity,
}) {
  final up = (userProvince ?? '').trim();
  final uc = (userCity ?? '').trim();
  if (userProvinceId == null && up.isEmpty && userCityId == null && uc.isEmpty) {
    return false;
  }

  final rp = (repProvince ?? '').trim();
  final rc = (repCity ?? '').trim();

  bool overlaps(String a, String b) {
    if (a.isEmpty || b.isEmpty) return false;
    return a == b || a.contains(b) || b.contains(a);
  }

  // شهر یکسان
  if (userCityId != null && repCityId != null && userCityId == repCityId) {
    return true;
  }
  if (overlaps(uc, rc)) return true;

  // استان یکسان
  if (userProvinceId != null &&
      repProvinceId != null &&
      userProvinceId == repProvinceId) {
    return true;
  }
  if (overlaps(up, rp)) return true;

  return false;
}

/// آیا کاربر استان یا شهر در پروفایل دارد؟
bool hasUserLocation({
  int? provinceId,
  String? province,
  int? cityId,
  String? city,
}) {
  return provinceId != null ||
      (province ?? '').trim().isNotEmpty ||
      cityId != null ||
      (city ?? '').trim().isNotEmpty;
}

String userLocationLabel({
  String? province,
  String? city,
}) {
  final parts = <String>[
    if ((city ?? '').trim().isNotEmpty) city!.trim(),
    if ((province ?? '').trim().isNotEmpty) province!.trim(),
  ];
  return parts.join('، ');
}
