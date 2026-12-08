/// «درخواست‌های حمایتی» — مدل‌های سمت شهروند (اسکان/اقامت + وام و مسائل مالی).
library;

enum SupportCategory {
  accommodation,
  financial;

  String get label => switch (this) {
        SupportCategory.accommodation => 'اسکان و اقامت',
        SupportCategory.financial => 'وام و مسائل مالی',
      };

  String get key => name;
}

enum SupportRequestStatus {
  submitted,
  underReview,
  approved,
  rejected,
  completed;

  String get label => switch (this) {
        SupportRequestStatus.submitted => 'در انتظار بررسی ادمین',
        SupportRequestStatus.underReview => 'تأیید ادمین · انتظار نماینده',
        SupportRequestStatus.approved => 'تأیید نماینده',
        SupportRequestStatus.rejected => 'رد شده',
        SupportRequestStatus.completed => 'انجام شده',
      };

  static SupportRequestStatus fromKey(String key) => switch (key) {
        'under_review' => SupportRequestStatus.underReview,
        'approved' => SupportRequestStatus.approved,
        'rejected' => SupportRequestStatus.rejected,
        'completed' => SupportRequestStatus.completed,
        _ => SupportRequestStatus.submitted,
      };

  String get key => switch (this) {
        SupportRequestStatus.underReview => 'under_review',
        SupportRequestStatus.approved => 'approved',
        SupportRequestStatus.rejected => 'rejected',
        SupportRequestStatus.completed => 'completed',
        SupportRequestStatus.submitted => 'submitted',
      };
}

/// یک منبع حمایتی — مثلاً «اسکان‌گاه نیم‌بها شهرداری تهران» یا «وام مسکن روستایی».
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
    this.remoteId,
  });

  final String id;
  final SupportCategory category;
  final String title;
  final String subcategory;
  final String description;
  final String province;
  final String city;
  final String address;
  final String phone;

  /// «رایگان»، «نیم‌بها»، «کارمزد صفر» و...
  final String costLabel;

  /// ظرفیت خالی به «نفر» — برای اسکان؛ با تأیید درخواست کم می‌شود.
  final int? capacity;
  final String capacityLabel;
  final String eligibility;

  /// شناسه ردیف سرور — برای درخواست خودکار.
  final int? remoteId;

  String get locationLabel => city.isEmpty ? province : '$province · $city';

  /// برچسب ظرفیت — عدد واقعی را ترجیح می‌دهد.
  String get capacitySummary {
    if (capacity != null) return 'ظرفیت خالی: $capacity نفر';
    return capacityLabel.isEmpty ? 'ظرفیت: —' : capacityLabel;
  }

  bool get isAccommodation => category == SupportCategory.accommodation;

  SupportResource copyWith({int? capacity}) {
    return SupportResource(
      id: id,
      category: category,
      title: title,
      subcategory: subcategory,
      description: description,
      province: province,
      city: city,
      address: address,
      phone: phone,
      costLabel: costLabel,
      capacity: capacity ?? this.capacity,
      capacityLabel: capacityLabel,
      eligibility: eligibility,
      remoteId: remoteId,
    );
  }
}

/// پیگیری درخواست حمایتی ثبت‌شده (با کد رهگیری).
class SupportRequestTicket {
  const SupportRequestTicket({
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

  final String id;
  final String trackingCode;
  final SupportCategory category;
  final String resourceTitle;
  final SupportRequestStatus status;
  final String createdAtLabel;

  /// تعداد نفراتی که اسکان خواسته شده — به همان اندازه ظرفیت کم می‌شود.
  final int peopleCount;

  /// پاسخ/دلیل ادمین (تأیید یا رد).
  final String adminNote;

  /// پاسخ/دلیل دفتر نماینده.
  final String repNote;

  SupportRequestTicket copyWith({
    SupportRequestStatus? status,
    String? adminNote,
    String? repNote,
  }) {
    return SupportRequestTicket(
      id: id,
      trackingCode: trackingCode,
      category: category,
      resourceTitle: resourceTitle,
      status: status ?? this.status,
      createdAtLabel: createdAtLabel,
      peopleCount: peopleCount,
      adminNote: adminNote ?? this.adminNote,
      repNote: repNote ?? this.repNote,
    );
  }
}

/// یک برنامه وام منطبق با وضعیت اعتباری کاربر (مثلاً «وام مسکن روستایی»).
class LoanProgramMatch {
  const LoanProgramMatch({
    required this.title,
    this.orgName = '',
    this.description = '',
    this.amountLabel = '',
    this.eligibilityNotes = '',
    this.minCreditScore = 0,
    this.forRural = false,
  });

  final String title;
  final String orgName;
  final String description;
  final String amountLabel;
  final String eligibilityNotes;
  final int minCreditScore;
  final bool forRural;

  static LoanProgramMatch fromJson(Map<String, dynamic> j) {
    return LoanProgramMatch(
      title: (j['title'] ?? '').toString(),
      orgName: (j['org_name'] ?? '').toString(),
      description: (j['description'] ?? '').toString(),
      amountLabel: (j['amount_label'] ?? '').toString(),
      eligibilityNotes: (j['eligibility_notes'] ?? '').toString(),
      minCreditScore: (j['min_credit_score'] as num?)?.toInt() ?? 0,
      forRural: ((j['for_rural'] as num?)?.toInt() ?? 0) == 1,
    );
  }
}

/// نتیجه «بررسی اعتباری» — رتبه + برنامه‌های وامِ منطبق.
class LoanCheckResult {
  const LoanCheckResult({
    required this.creditScore,
    required this.activeLoans,
    required this.isRuralResident,
    required this.eligiblePrograms,
    required this.note,
  });

  final int creditScore;
  final int activeLoans;
  final bool isRuralResident;
  final List<LoanProgramMatch> eligiblePrograms;
  final String note;

  /// برچسب کیفی رتبه برای نمایش.
  String get scoreLabel {
    if (creditScore >= 700) return 'عالی';
    if (creditScore >= 600) return 'خوب';
    if (creditScore >= 500) return 'متوسط';
    return 'ضعیف';
  }
}
