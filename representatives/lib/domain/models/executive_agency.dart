/// دستگاه اجرایی — وزارتخانه، سازمان، شهرداری و …
class ExecutiveAgency {
  const ExecutiveAgency({
    required this.id,
    required this.name,
    this.shortName = '',
    this.category = 'ministry',
    this.description = '',
    this.phone = '',
    this.email = '',
    this.website = '',
    this.address = '',
    this.province = '',
    this.contactPerson = '',
    this.messages = const [],
  });

  final String id;
  final String name;
  final String shortName;
  final String category;
  final String description;
  final String phone;
  final String email;
  final String website;
  final String address;
  final String province;
  final String contactPerson;
  final List<AgencyChatMessage> messages;

  String get categoryLabel => switch (category) {
        'ministry' => 'وزارتخانه',
        'organization' => 'سازمان',
        'municipal' => 'شهرداری',
        'provincial' => 'استانی',
        _ => 'دستگاه اجرایی',
      };

  String get initials {
    final source = shortName.trim().isNotEmpty ? shortName : name;
    if (source.isEmpty) return 'د';
    return source.substring(0, 1);
  }

  ExecutiveAgency copyWith({
    String? id,
    String? name,
    String? shortName,
    String? category,
    String? description,
    String? phone,
    String? email,
    String? website,
    String? address,
    String? province,
    String? contactPerson,
    List<AgencyChatMessage>? messages,
  }) {
    return ExecutiveAgency(
      id: id ?? this.id,
      name: name ?? this.name,
      shortName: shortName ?? this.shortName,
      category: category ?? this.category,
      description: description ?? this.description,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      website: website ?? this.website,
      address: address ?? this.address,
      province: province ?? this.province,
      contactPerson: contactPerson ?? this.contactPerson,
      messages: messages ?? this.messages,
    );
  }
}

/// پیام نماینده به دستگاه اجرایی (یا پاسخ ثبت‌شده).
class AgencyChatMessage {
  const AgencyChatMessage({
    required this.id,
    required this.body,
    required this.createdAtLabel,
    this.fromMe = true,
    this.senderName = '',
  });

  final String id;
  final String body;
  final String createdAtLabel;
  final bool fromMe;
  final String senderName;
}
