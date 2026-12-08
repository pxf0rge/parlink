/// «میز حمایت» — درخواست‌های حمایتی مردمی (اسکان/وام) برای نظارت نماینده.
library;

enum SupportDeskCategory {
  accommodation,
  financial;

  String get label => switch (this) {
        SupportDeskCategory.accommodation => 'اسکان و اقامت',
        SupportDeskCategory.financial => 'وام و مسائل مالی',
      };
}

enum SupportDeskStatus {
  submitted,
  underReview,
  approved,
  rejected,
  completed;

  String get label => switch (this) {
        SupportDeskStatus.submitted => 'منتظر ادمین',
        SupportDeskStatus.underReview => 'آماده بررسی نماینده',
        SupportDeskStatus.approved => 'تأیید شده',
        SupportDeskStatus.rejected => 'رد شده',
        SupportDeskStatus.completed => 'انجام شده',
      };

  bool get isClosed =>
      this == SupportDeskStatus.rejected || this == SupportDeskStatus.completed;

  /// فقط پس از تأیید ادمین قابل اقدام نماینده است.
  bool get canRepAct => this == SupportDeskStatus.underReview;
}

/// درخواست حمایتی که شهروند به‌صورت خودکار از اپ ثبت کرده و دفتر باید بررسی کند.
class SupportDeskRequest {
  const SupportDeskRequest({
    required this.id,
    required this.trackingCode,
    required this.category,
    required this.citizenName,
    required this.city,
    required this.resourceTitle,
    required this.formDataSummary,
    required this.status,
    required this.createdAtLabel,
    this.peopleCount = 1,
    this.creditScore,
    this.adminNote = '',
    this.note = '',
  });

  final String id;
  final String trackingCode;
  final SupportDeskCategory category;

  /// نام شهروند درخواست‌دهنده.
  final String citizenName;
  final String city;
  final String resourceTitle;

  /// خلاصه اطلاعات فرم خوداظهاری (مثلاً «۳ نفر · ۱۰ شب» یا درآمد اظهاری).
  final String formDataSummary;
  final SupportDeskStatus status;
  final String createdAtLabel;

  /// تعداد نفرات اسکان — با تأیید به همان اندازه ظرفیت خالی کم می‌شود.
  final int peopleCount;

  /// رتبه اعتباری — فقط برای درخواست‌های مالی.
  final int? creditScore;

  /// یادداشت/تأیید ادمین قبل از رسیدن به نماینده.
  final String adminNote;

  /// یادداشت/دلیل نماینده.
  final String note;

  SupportDeskRequest copyWith({
    SupportDeskStatus? status,
    String? adminNote,
    String? note,
  }) {
    return SupportDeskRequest(
      id: id,
      trackingCode: trackingCode,
      category: category,
      citizenName: citizenName,
      city: city,
      resourceTitle: resourceTitle,
      formDataSummary: formDataSummary,
      status: status ?? this.status,
      createdAtLabel: createdAtLabel,
      peopleCount: peopleCount,
      creditScore: creditScore,
      adminNote: adminNote ?? this.adminNote,
      note: note ?? this.note,
    );
  }
}

/// یک «مسکن» — منبع اسکانی که نماینده دستی ثبت می‌کند و شهروندان از اپ
/// روی آن درخواست اسکان می‌دهند. ظرفیت خالی با تأیید درخواست کم می‌شود.
class HousingResource {
  const HousingResource({
    required this.id,
    required this.name,
    required this.province,
    required this.city,
    required this.address,
    required this.phone,
    required this.capacity,
    this.costLabel = '',
    this.eligibility = '',
    this.description = '',
    this.createdAtLabel = '',
    this.remoteId,
  });

  final String id;
  final String name;
  final String province;
  final String city;
  final String address;
  final String phone;

  /// ظرفیت خالی به «نفر».
  final int capacity;
  final String costLabel;
  final String eligibility;
  final String description;
  final String createdAtLabel;

  /// شناسه ردیف سرور.
  final int? remoteId;

  String get locationLabel => city.isEmpty ? province : '$province · $city';

  bool get isFull => capacity <= 0;

  HousingResource copyWith({int? capacity}) {
    return HousingResource(
      id: id,
      name: name,
      province: province,
      city: city,
      address: address,
      phone: phone,
      capacity: capacity ?? this.capacity,
      costLabel: costLabel,
      eligibility: eligibility,
      description: description,
      createdAtLabel: createdAtLabel,
      remoteId: remoteId,
    );
  }
}
