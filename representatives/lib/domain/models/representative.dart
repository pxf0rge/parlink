/// پروفایل نماینده — داده نمایشی محلی.
class Representative {
  const Representative({
    required this.fullName,
    required this.position,
    required this.district,
    required this.province,
    required this.period,
    required this.committees,
    this.city = '',
    this.bio = '',
    this.phone = '',
    this.email = '',
    this.officeAddress = '',
    this.partyLabel = '',
    this.avatarUrl,
    this.supervisorFullName,
  });

  final String fullName;
  final String position;
  final String district;
  final String province;
  final String city;
  final String period;

  /// عضویت‌های کمیسیونی (مثلاً «کمیسیون عمران»)
  final List<String> committees;

  final String bio;
  final String phone;
  final String email;
  final String officeAddress;
  final String partyLabel;

  /// آدرس تصویر پروفایل؛ اگر خالی باشد حروف‌اول نمایش داده می‌شود.
  final String? avatarUrl;

  /// برای مسئول دفتر: نام نمایندهٔ بالادست.
  final String? supervisorFullName;

  String get initials {
    final parts =
        fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'پ';
    String first(String s) => String.fromCharCode(s.runes.first);
    if (parts.length == 1) return first(parts.first);
    return '${first(parts.first)}${first(parts.last)}';
  }

  /// «دکتر محمد احمدی» ← «سلام، دکتر احمدی» (لقب + نام خانوادگی).
  String get greetingName {
    const titles = ['دکتر', 'مهندس', 'حجت‌الاسلام', 'حجة‌الاسلام', 'شیخ', 'آیت‌الله'];
    final parts =
        fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '';
    if (parts.length < 2) return parts.first;
    if (titles.contains(parts.first)) {
      return '${parts.first} ${parts.last}';
    }
    return fullName;
  }

  Representative copyWith({
    String? fullName,
    String? position,
    String? district,
    String? province,
    String? city,
    String? period,
    List<String>? committees,
    String? bio,
    String? phone,
    String? email,
    String? officeAddress,
    String? partyLabel,
    String? avatarUrl,
    bool clearAvatarUrl = false,
    String? supervisorFullName,
    bool clearSupervisorFullName = false,
  }) {
    return Representative(
      fullName: fullName ?? this.fullName,
      position: position ?? this.position,
      district: district ?? this.district,
      province: province ?? this.province,
      city: city ?? this.city,
      period: period ?? this.period,
      committees: committees ?? this.committees,
      bio: bio ?? this.bio,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      officeAddress: officeAddress ?? this.officeAddress,
      partyLabel: partyLabel ?? this.partyLabel,
      avatarUrl: clearAvatarUrl ? null : (avatarUrl ?? this.avatarUrl),
      supervisorFullName: clearSupervisorFullName
          ? null
          : (supervisorFullName ?? this.supervisorFullName),
    );
  }
}
