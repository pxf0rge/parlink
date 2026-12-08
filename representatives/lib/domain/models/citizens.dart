/// شهروند (کاربر Citizen پارلینک) — داده نمایشی محلی.
class Citizen {
  const Citizen({
    required this.id,
    required this.fullName,
    required this.city,
    this.phoneMasked = '',
    this.bio = '',
  });

  final String id;
  final String fullName;
  final String city;
  final String phoneMasked;
  final String bio;

  String get displayCity => city.trim().isNotEmpty ? city.trim() : 'حوزه انتخابیه';

  String get initials {
    final parts =
        fullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '؟';
    String first(String s) => String.fromCharCode(s.runes.first);
    if (parts.length == 1) return first(parts.first);
    return '${first(parts.first)}${first(parts.last)}';
  }

  Citizen copyWith({
    String? id,
    String? fullName,
    String? city,
    String? phoneMasked,
    String? bio,
  }) {
    return Citizen(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      city: city ?? this.city,
      phoneMasked: phoneMasked ?? this.phoneMasked,
      bio: bio ?? this.bio,
    );
  }
}
