/// سطوح «حمایت مردمی» از پیشنهادها.
///
/// یک قانون کسب‌وکار کوچک و جداشده است تا آستانه‌ها بعداً توسط پیکربندی
/// سرور/پنل مدیریت قابل تغییر باشند و در هیچ ویجتی hard-code نشوند.
///
/// NOTE: نسخه‌ی آینه‌ای همین فایل در اپ «پارلینک نمایندگان» وجود دارد
/// (`representatives/lib/domain/suggestion_priority.dart`)؛ هر دو را هماهنگ
/// نگه دارید تا مفهوم «حمایت مردمی» در هر دو محصول یکسان باشد.
enum SuggestionPriority {
  normal,
  attention,
  broad,
  demand;

  String get label => switch (this) {
        SuggestionPriority.normal => '',
        SuggestionPriority.attention => 'مورد توجه مردم',
        SuggestionPriority.broad => 'حمایت گسترده',
        SuggestionPriority.demand => 'مطالبه مهم مردم',
      };
}

abstract final class SuggestionPriorityRules {
  SuggestionPriorityRules._();

  /// آستانه‌های قابل تنظیم (پیش‌فرض دمو).
  static const int attentionThreshold = 10;
  static const int broadThreshold = 50;
  static const int demandThreshold = 100;

  static SuggestionPriority getSuggestionPriority(int supporterCount) {
    if (supporterCount >= demandThreshold) return SuggestionPriority.demand;
    if (supporterCount >= broadThreshold) return SuggestionPriority.broad;
    if (supporterCount >= attentionThreshold) return SuggestionPriority.attention;
    return SuggestionPriority.normal;
  }

  /// آستانه‌ی بعدی برای رسیدن به سطح بالاتر؛ برای پیشنهادهای «مطالبه مهم مردم»
  /// آستانه‌ی دیگری وجود ندارد و `null` برمی‌گردد.
  static int? nextThreshold(int supporterCount) {
    if (supporterCount < attentionThreshold) return attentionThreshold;
    if (supporterCount < broadThreshold) return broadThreshold;
    if (supporterCount < demandThreshold) return demandThreshold;
    return null;
  }

  static int supportersRemainingToNextLevel(int supporterCount) {
    final next = nextThreshold(supporterCount);
    if (next == null) return 0;
    return next - supporterCount;
  }

  /// نرخ پیشرفت به سمت سطح بعدی (۰ تا ۱).
  static double progressToNextLevel(int supporterCount) {
    if (supporterCount >= demandThreshold) return 1;
    final next = nextThreshold(supporterCount)!;
    final prev = supporterCount < attentionThreshold
        ? 0
        : supporterCount < broadThreshold
            ? attentionThreshold
            : broadThreshold;
    return ((supporterCount - prev) / (next - prev)).clamp(0.0, 1.0);
  }

  /// پیام تشویقی که در صفحه‌ی جزئیات پیشنهاد نشان داده می‌شود.
  static String celebrationNote(int supporterCount) {
    if (supporterCount >= demandThreshold) {
      return 'این پیشنهاد به یک مطالبه مهم مردم تبدیل شده است.';
    }
    if (supporterCount >= broadThreshold) {
      return 'این پیشنهاد حمایت گسترده شهروندان را دریافت کرده است.';
    }
    if (supporterCount >= attentionThreshold) {
      return 'این پیشنهاد مورد توجه مردم قرار گرفته است.';
    }
    final remaining = supportersRemainingToNextLevel(supporterCount);
    return '$remaining حمایت دیگر تا «مورد توجه مردم».';
  }
}
