import 'package:parlink_web/core/utils.dart';

/// یک منبع حمایتی — اسکان/مسکن یا وام.
class SupportResource {
  const SupportResource({
    required this.id,
    required this.category,
    required this.title,
    this.subcategory = '',
    this.description = '',
    this.province = 'تهران',
    this.city = '',
    this.address = '',
    this.phone = '',
    this.costLabel = '',
    this.capacity,
    this.capacityLabel = '',
    this.eligibility = '',
  });

  factory SupportResource.fromJson(Map<String, dynamic> j) {
    return SupportResource(
      id: j['id'] as int? ?? 0,
      category: j['category']?.toString() ?? 'accommodation',
      title: j['title']?.toString() ?? '',
      subcategory: j['subcategory']?.toString() ?? '',
      description: j['description']?.toString() ?? '',
      province: j['province']?.toString() ?? 'تهران',
      city: j['city']?.toString() ?? '',
      address: j['address']?.toString() ?? '',
      phone: j['phone']?.toString() ?? '',
      costLabel: j['cost_label']?.toString() ?? '',
      capacity: (j['capacity'] as num?)?.toInt(),
      capacityLabel: j['capacity_label']?.toString() ?? '',
      eligibility: j['eligibility']?.toString() ?? '',
    );
  }

  final int id;
  final String category;
  final String title;
  final String subcategory;
  final String description;
  final String province;
  final String city;
  final String address;
  final String phone;
  final String costLabel;
  final int? capacity;
  final String capacityLabel;
  final String eligibility;

  bool get isAccommodation => category == 'accommodation';

  String get locationLabel => city.isEmpty ? province : '$province · $city';

  String get capacitySummary {
    if (capacity != null) return 'ظرفیت خالی: ${toPersianNumber(capacity!)} نفر';
    return capacityLabel.isEmpty ? 'ظرفیت: —' : capacityLabel;
  }
}

/// پیگیری درخواست حمایتی با کد رهگیری.
class SupportTicket {
  const SupportTicket({
    required this.id,
    required this.trackingCode,
    required this.category,
    required this.resourceTitle,
    required this.status,
    required this.createdAtLabel,
    this.peopleCount = 1,
    this.adminNote = '',
    this.repNote = '',
  });

  factory SupportTicket.fromJson(Map<String, dynamic> j) {
    return SupportTicket(
      id: j['id'] as int? ?? 0,
      trackingCode: j['tracking_code']?.toString() ?? '',
      category: j['category']?.toString() ?? 'accommodation',
      resourceTitle: j['resource_title']?.toString() ?? '',
      status: j['status']?.toString() ?? 'submitted',
      createdAtLabel: formatServerDate(j['created_at']),
      peopleCount: (j['people_count'] as num?)?.toInt() ?? 1,
      adminNote: j['admin_note']?.toString() ?? '',
      repNote: j['rep_note']?.toString() ?? '',
    );
  }

  final int id;
  final String trackingCode;
  final String category;
  final String resourceTitle;
  final String status;
  final String createdAtLabel;
  final int peopleCount;
  final String adminNote;
  final String repNote;

  String get statusLabel => switch (status) {
        'under_review' => 'تأیید ادمین · انتظار نماینده',
        'approved' => 'تأیید نماینده',
        'rejected' => 'رد شده',
        'completed' => 'انجام شده',
        _ => 'در انتظار بررسی ادمین',
      };
}