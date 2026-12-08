enum RewardPartner {
  filimo,
  hamrahAval,
  irancell,
  digikala,
  snapp,
  other,
}

class RewardOffer {
  const RewardOffer({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.partnerLabel,
    required this.partner,
    required this.pointsCost,
    required this.badge,
    this.expiresInDays,
    this.available = true,
    this.featured = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final String partnerLabel;
  final RewardPartner partner;
  final int pointsCost;
  final String badge;
  final int? expiresInDays;
  final bool available;
  final bool featured;

  factory RewardOffer.fromJson(Map<String, dynamic> json) {
    return RewardOffer(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      partnerLabel: (json['partnerLabel'] ?? '').toString(),
      partner: _partnerFromKey((json['partner'] ?? '').toString()),
      pointsCost: (json['pointsCost'] as num?)?.toInt() ?? 0,
      badge: (json['badge'] ?? '').toString(),
      expiresInDays: (json['expiresInDays'] as num?)?.toInt(),
      available: json['available'] == true,
      featured: json['featured'] == true,
    );
  }

  static RewardPartner _partnerFromKey(String key) => switch (key) {
        'filimo' => RewardPartner.filimo,
        'hamrahAval' => RewardPartner.hamrahAval,
        'irancell' => RewardPartner.irancell,
        'digikala' => RewardPartner.digikala,
        'snapp' => RewardPartner.snapp,
        _ => RewardPartner.other,
      };
}

/// کاتالوگ محلی پشتیبان اگر API در دسترس نباشد.
abstract final class RewardCatalog {
  static const List<RewardOffer> featured = [
    RewardOffer(
      id: 'filimo_1m',
      title: 'کد تخفیف یک‌ماهه فیلیمو',
      subtitle: 'اشتراک یک‌ماهه نیم‌بها برای تماشای فیلم و سریال',
      partnerLabel: 'فیلیمو',
      partner: RewardPartner.filimo,
      pointsCost: 420,
      badge: 'پرطرفدار',
      expiresInDays: 14,
      featured: true,
    ),
    RewardOffer(
      id: 'mci_2gb',
      title: '۲ گیگ اینترنت رایگان همراه اول',
      subtitle: 'بسته اینترنت هدیه قابل فعال‌سازی روی خط خودتان',
      partnerLabel: 'همراه اول',
      partner: RewardPartner.hamrahAval,
      pointsCost: 280,
      badge: 'جدید',
      expiresInDays: 7,
      featured: true,
    ),
  ];

  static const List<RewardOffer> all = [
    ...featured,
    RewardOffer(
      id: 'irancell_1gb',
      title: '۱ گیگ اینترنت ایرانسل',
      subtitle: 'بسته اینترنت یک‌روزه برای خطوط ایرانسل',
      partnerLabel: 'ایرانسل',
      partner: RewardPartner.irancell,
      pointsCost: 160,
      badge: 'سریع',
    ),
    RewardOffer(
      id: 'digikala_50',
      title: 'کد تخفیف ۵۰ هزار تومانی دیجی‌کالا',
      subtitle: 'قابل استفاده در سفارش‌های بالای ۳۰۰ هزار تومان',
      partnerLabel: 'دیجی‌کالا',
      partner: RewardPartner.digikala,
      pointsCost: 500,
      badge: 'ویژه',
      expiresInDays: 21,
    ),
    RewardOffer(
      id: 'snapp_ride',
      title: 'کد تخفیف اسنپ',
      subtitle: '۲۰٪ تخفیف تا سقف ۴۰ هزار تومان برای یک سفر',
      partnerLabel: 'اسنپ',
      partner: RewardPartner.snapp,
      pointsCost: 220,
      badge: 'روزانه',
    ),
    RewardOffer(
      id: 'filimo_3m',
      title: 'سه ماه فیلیمو با تخفیف ویژه',
      subtitle: 'کد اشتراک سه‌ماهه با ۳۰٪ تخفیف',
      partnerLabel: 'فیلیمو',
      partner: RewardPartner.filimo,
      pointsCost: 980,
      badge: 'پیشنهاد ویژه',
      available: false,
    ),
  ];
}
