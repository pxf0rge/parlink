/// «حوزه تخصصی نماینده» — حوزه انتخابی، گزارش‌های مرکز پژوهش‌ها و اخبار حوزه.
library;

/// حوزه‌های تخصصی قابل انتخاب.
enum RepFieldDomain {
  economy('economy', 'اقتصادی', 'بازار، ارز، بانک، مالیات و تعهدات ارزی'),
  social('social', 'اجتماعی', 'معیشت، اشتغال، آسیب‌های اجتماعی و خانواده'),
  energy('energy', 'انرژی', 'برق، گاز، نفت و بالانس انرژی کشور'),
  construction('construction', 'عمران و شهرسازی', 'مسکن، راه، آب و پروژه‌های عمرانی'),
  education('education', 'آموزش و پژوهش', 'مدارس، دانشگاه‌ها و پژوهش‌های کاربردی'),
  health('health', 'سلامت و درمان', 'بیمه درمان، بیمارستان‌ها و دارو'),
  environment('environment', 'محیط‌زیست', 'آلودگی هوا، منابع طبیعی و پسماند'),
  legal('legal', 'حقوقی و قضایی', 'قوانین عادی، لوایح و روند اصلاحیه‌ها');

  const RepFieldDomain(this.key, this.label, this.description);

  final String key;
  final String label;
  final String description;

  static RepFieldDomain fromKey(String key) => RepFieldDomain.values.firstWhere(
        (d) => d.key == key,
        orElse: () => RepFieldDomain.social,
      );
}

/// گزارش مرکز پژوهش‌های مجلس در حوزه نماینده.
class ResearchReport {
  const ResearchReport({
    required this.id,
    required this.title,
    required this.summary,
    required this.documentLabel,
    required this.dateLabel,
  });

  final String id;
  final String title;
  final String summary;
  final String documentLabel;
  final String dateLabel;
}

/// پیام نماینده به مرکز پژوهش‌ها (پیشنهاد یا انتقاد).
enum ResearchFeedbackKind {
  suggestion,
  criticism;

  String get label => switch (this) {
        ResearchFeedbackKind.suggestion => 'پیشنهاد',
        ResearchFeedbackKind.criticism => 'انتقاد',
      };

  String get apiKey => switch (this) {
        ResearchFeedbackKind.suggestion => 'suggestion',
        ResearchFeedbackKind.criticism => 'criticism',
      };

  static ResearchFeedbackKind fromKey(String key) => switch (key) {
        'criticism' => ResearchFeedbackKind.criticism,
        _ => ResearchFeedbackKind.suggestion,
      };
}

class ResearchCenterFeedback {
  const ResearchCenterFeedback({
    required this.id,
    required this.kind,
    required this.domainKey,
    required this.subject,
    required this.body,
    required this.createdAtLabel,
    this.statusLabel = 'ثبت‌شده',
    this.remoteId,
  });

  final String id;
  final ResearchFeedbackKind kind;
  final String domainKey;
  final String subject;
  final String body;
  final String createdAtLabel;
  final String statusLabel;
  final int? remoteId;
}

/// خبر تازه حوزه — اتصال به بانک خبری همان حوزه.
class FieldNewsItem {
  const FieldNewsItem({
    required this.id,
    required this.title,
    required this.summary,
    required this.sourceName,
    required this.timeLabel,
  });

  final String id;
  final String title;
  final String summary;
  final String sourceName;
  final String timeLabel;
}
