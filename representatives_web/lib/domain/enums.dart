// Shared domain enums for the Parlink Representatives demo.
// Labels are canonical Persian strings (product is fa-only, like Citizen).

/// رسیدگی به درخواست‌های شهروندان
enum RequestStatus {
  pending,
  reviewing,
  following,
  responded,
  closed;

  String get label => switch (this) {
        RequestStatus.pending => 'جدید',
        RequestStatus.reviewing => 'در حال بررسی',
        RequestStatus.following => 'در حال پیگیری',
        RequestStatus.responded => 'پاسخ داده شده',
        RequestStatus.closed => 'بسته شده',
      };

  bool get isHandled => this == RequestStatus.responded || this == RequestStatus.closed;
  bool get isPending => this == RequestStatus.pending || this == RequestStatus.reviewing;
}

/// وضعیت پیشنهادهای مردمی
enum SuggestionStatus {
  fresh,
  reviewing,
  accepted,
  rejected,
  done;

  String get label => switch (this) {
        SuggestionStatus.fresh => 'جدید',
        SuggestionStatus.reviewing => 'در حال بررسی',
        SuggestionStatus.accepted => 'پذیرفته شده',
        SuggestionStatus.rejected => 'رد شده',
        SuggestionStatus.done => 'اجرا شده',
      };
}

/// دسته‌بندی فعالیت‌های نماینده
enum ActivityCategory {
  parliamentary,
  sessions,
  visits,
  speeches,
  meetings,
  constituency;

  String get label => switch (this) {
        ActivityCategory.parliamentary => 'فعالیت پارلمانی',
        ActivityCategory.sessions => 'جلسات',
        ActivityCategory.visits => 'بازدیدها',
        ActivityCategory.speeches => 'سخنرانی‌ها',
        ActivityCategory.meetings => 'ملاقات با مردم',
        ActivityCategory.constituency => 'پیگیری مسائل حوزه',
      };
}

/// وضعیت وعده‌ها و تعهدات
enum PromiseStatus {
  planned,
  inProgress,
  delayed,
  done;

  String get label => switch (this) {
        PromiseStatus.planned => 'برنامه‌ریزی شده',
        PromiseStatus.inProgress => 'در حال اجرا',
        PromiseStatus.delayed => 'با تأخیر',
        PromiseStatus.done => 'تکمیل شده',
      };

  bool get isDone => this == PromiseStatus.done;
}

/// دسته‌بندی اعلان‌ها
enum NotificationCategory {
  citizens,
  messages,
  sessions,
  activities,
  system;

  String get label => switch (this) {
        NotificationCategory.citizens => 'درخواست‌های مردمی',
        NotificationCategory.messages => 'پیام‌ها',
        NotificationCategory.sessions => 'جلسات',
        NotificationCategory.activities => 'فعالیت‌ها',
        NotificationCategory.system => 'سیستم',
      };
}

/// نوع تعامل در برگه «مردم» (صندوق یکپارچه)
enum PeopleKind {
  request,
  suggestion,
  conversation,
  followUp,
  media,
  contact,
  support;

  String get label => switch (this) {
        PeopleKind.request => 'درخواست',
        PeopleKind.suggestion => 'پیشنهاد',
        PeopleKind.conversation => 'پیام',
        PeopleKind.followUp => 'پیگیری',
        PeopleKind.media => 'رسانه',
        PeopleKind.contact => 'ارتباط',
        PeopleKind.support => 'حمایتی',
      };
}

/// رویداد زمانی درخواست (برای timeline)
enum TimelineKind { created, status, note, response, referral }
