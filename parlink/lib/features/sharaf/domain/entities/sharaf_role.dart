import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';

/// اطلاعات پایه نقش‌های سامانه پارلینک شرف
class SharafRole {
  final String id;
  final String titleFa;
  final String subtitleFa;
  final String descriptionFa;
  final IconData icon;
  final Color accentColor;
  final List<String> capabilities;
  final bool isCoordinator;
  final String leadFa;
  final String descFa;
  final String ctaFa;
  final String imageAsset;
  final String noticeFa;
  final String taskFa;
  final String jobFa;
  final String kind;
  final String shortTitle;
  final String mainTool;
  final String resourceTitle;
  final String peopleTitle;
  final String eventTitle;
  final String eventHeadline;
  final String labTitle;
  final String labIconAsset;
  final String bannerFa;
  final String defaultNameFa;
  final String defaultOrgFa;
  final String focusFa;

  const SharafRole({
    required this.id,
    required this.titleFa,
    required this.subtitleFa,
    required this.descriptionFa,
    required this.icon,
    required this.accentColor,
    required this.capabilities,
    this.isCoordinator = false,
    this.leadFa = '',
    this.descFa = '',
    this.ctaFa = '',
    this.imageAsset = 'assets/images/sharaf/file.webp',
    this.noticeFa = '',
    this.taskFa = '',
    this.jobFa = '',
    this.kind = 'research',
    this.shortTitle = '',
    this.mainTool = '',
    this.resourceTitle = '',
    this.peopleTitle = '',
    this.eventTitle = '',
    this.eventHeadline = '',
    this.labTitle = '',
    this.labIconAsset = 'assets/images/sharaf/file.webp',
    this.bannerFa = '',
    this.defaultNameFa = '',
    this.defaultOrgFa = '',
    this.focusFa = '',
  });

  /// ۷ نقش رسمی مصوب شبکه راهبردی فرهیختگان
  static const List<SharafRole> officialRoles = [
    SharafRole(
      id: 'university_prof',
      titleFa: 'استاد و هیئت علمی دانشگاه',
      subtitleFa: 'تحلیل راهبردی، داوری تخصصی و تدوین سیاست‌نامه',
      descriptionFa:
          'ارائه مقالات سیاستی، شواهد علمی و تحلیل قوانین کلان جهت طرح در صحن علنی و کمیسیون‌های مجلس.',
      icon: Iconsax.teacher_copy,
      accentColor: Color(0xFF0284C7),
      capabilities: [
        'ثبت پروپوزال‌های سیاستی و پژوهشی',
        'داوری مقالات و پیش‌نویس‌های کارگروه',
        'مشارکت در تلفیق بسته‌های رسمی مجلس',
      ],
      leadFa: 'پژوهش شما، بخشی از یک راه‌حل',
      descFa: 'پژوهشتان را معرفی کنید و یک فرصت مرتبط برای همکاری ببینید.',
      ctaFa: 'پژوهشم کجا به کار می‌آید؟',
      imageAsset: 'assets/images/sharaf/research.webp',
      noticeFa: 'یک دعوت پژوهشی در انتظار پاسخ شماست.',
      taskFa: 'یک یادداشت کوتاه دربارهٔ موانع مدیریت مصرف آب تهیه کنید.',
      jobFa: 'عضو هیئت علمی',
      kind: 'research',
      shortTitle: 'دانشگاهیان',
      mainTool: 'پژوهش من',
      resourceTitle: 'بانک شواهد',
      peopleTitle: 'همکاران پژوهش',
      eventTitle: 'نشست تخصصی',
      eventHeadline: 'از شواهد علمی تا پیشنهاد اجرایی',
      labTitle: 'یادداشت سیاستی',
      labIconAsset: 'assets/images/sharaf/research.webp',
      bannerFa: 'پژوهش را به گفتگوی تصمیم‌ساز وصل کنید.',
      defaultNameFa: 'آناهیتا مهر',
      defaultOrgFa: 'دانشگاه نمونه',
      focusFa: 'حکمرانی آب',
    ),
    SharafRole(
      id: 'specialist',
      titleFa: 'کارشناس و متخصص ارشد صنعتی و اجرایی',
      subtitleFa: 'حل مسائل فنی، ارزیابی میدانی و اصلاح مقررات',
      descriptionFa:
          'انتقال تجارب عملیاتی دستگاه‌های اجرایی، صنایع و بخش خصوصی جهت رفع گره‌های آیین‌نامه‌ای.',
      icon: Iconsax.briefcase_copy,
      accentColor: Color(0xFF00A898),
      capabilities: [
        'ارائه راهکارهای فنی و اجرایی برای مسائل کلان',
        'بررسی قابلیت پیاده‌سازی مصوبات در صنعت',
        'ارتباط مستقیم با دفاتر نمایندگان مجلس',
      ],
      leadFa: 'تجربه‌ای که به تصمیم بعدی کمک می‌کند',
      descFa: 'یک تجربهٔ اجرایی و درس آن را در اختیار گروه مرتبط بگذارید.',
      ctaFa: 'ثبت تجربهٔ کاربردی',
      imageAsset: 'assets/images/sharaf/brief.webp',
      noticeFa: 'گروه آب برای مرور تجربه‌های اجرایی از شما دعوت کرده است.',
      taskFa: 'یک تجربهٔ اجرایی مرتبط و محدودیت‌های تعمیم آن را شرح دهید.',
      jobFa: 'کارشناس و مدیر اجرایی',
      kind: 'lesson',
      shortTitle: 'خبرگان',
      mainTool: 'ثبت تجربه',
      resourceTitle: 'تجربه‌نامه‌ها',
      peopleTitle: 'حلقهٔ خبرگان',
      eventTitle: 'اتاق تجربه',
      eventHeadline: 'کجا هماهنگی اجرایی متوقف می‌شود؟',
      labTitle: 'نقشهٔ اقدام',
      labIconAsset: 'assets/images/sharaf/brief.webp',
      bannerFa: 'تجربهٔ اجرایی را با زمینه و درس آن ثبت کنید.',
      defaultNameFa: 'حسین نیک‌روش',
      defaultOrgFa: 'شبکهٔ خبرگان نمونه',
      focusFa: 'مدیریت اجرایی',
    ),
    SharafRole(
      id: 'young_innovator',
      titleFa: 'نوآور و نخبگان جوان',
      subtitleFa: 'ایده‌های تحول‌آفرین و فناوری‌های نوظهور',
      descriptionFa:
          'طراحی راهکارهای دانش‌بنیان، بهره‌گیری از فناوری‌های نوین و داده‌کاوی در حکمرانی هوشمند.',
      icon: Iconsax.lamp_on_copy,
      accentColor: Color(0xFFE8A317),
      capabilities: [
        'ثبت طرح‌های نوآورانه و فناوری‌پایه',
        'مشارکت در حل چالش‌های فناورانه کمیسیون‌ها',
        'کسب مدال‌های اثرگذاری و رتبه‌بندی نخبگی',
      ],
      leadFa: 'راهکارتان را در مقیاس کوچک بیازمایید',
      descFa: 'برای یک مسئلهٔ مشخص، پیشنهاد اجرای آزمایشیِ قابل‌ارزیابی ثبت کنید.',
      ctaFa: 'پیشنهاد اجرای آزمایشی',
      imageAsset: 'assets/images/sharaf/bulb.webp',
      noticeFa: 'یک نیاز فناورانه با توانمندی مجموعهٔ شما مرتبط است.',
      taskFa: 'توانمندی و شرایط اجرای آزمایشی راهکارتان را توضیح دهید.',
      jobFa: 'نمایندهٔ مجموعهٔ فناور و دانش‌بنیان',
      kind: 'pilot',
      shortTitle: 'نوآوری',
      mainTool: 'اجرای آزمایشی',
      resourceTitle: 'راهنمای اجرا',
      peopleTitle: 'شرکای اجرا',
      eventTitle: 'جلسهٔ ارزیابی',
      eventHeadline: 'یک آزمایش کوچک با نتیجهٔ قابل‌سنجش',
      labTitle: 'بوم اجرای آزمایشی',
      labIconAsset: 'assets/images/sharaf/bulb.webp',
      bannerFa: 'راهکار، معیار ارزیابی و نیاز اجرا را کنار هم ببینید.',
      defaultNameFa: 'کیان فرهمند',
      defaultOrgFa: 'مجموعهٔ نمونهٔ آب‌سنج',
      focusFa: 'فناوری آب',
    ),
    SharafRole(
      id: 'civic_lead',
      titleFa: 'تشکل‌ها، سمن‌ها و فعالان اجتماعی',
      subtitleFa: 'دیده‌بانی مردمی، ثبت شواهد میدانی و مطالبات',
      descriptionFa:
          'انعکاس پیامدهای اجتماعی قوانین، گزارش‌های میدانی از مناطق مختلف و دیده‌بانی شفافیت.',
      icon: Iconsax.people_copy,
      accentColor: Color(0xFF059669),
      capabilities: [
        'ثبت گزارش‌های میدانی بر روی تابلوی شواهد سمن‌ها',
        'ارسال مستندات پیوستی و شواهد تصویری',
        'مطالبه‌گری قانون‌مند از دستگاه‌های متولی',
      ],
      leadFa: 'مشاهده‌های میدان را کنار هم بگذارید',
      descFa: 'به یک گزارش مشترک کمک کنید تا موضوع از چند زاویه روشن شود.',
      ctaFa: 'مشارکت در گزارش مشترک',
      imageAsset: 'assets/images/sharaf/users.webp',
      noticeFa: 'گزارش مشترک آب منتظر مشاهدهٔ مجموعهٔ شماست.',
      taskFa: 'مشاهدهٔ میدانی خود را با محل کلی، شاهد و محدودیت آن ثبت کنید.',
      jobFa: 'نمایندهٔ انجمن و تشکل‌های مردمی',
      kind: 'field',
      shortTitle: 'تشکل‌ها',
      mainTool: 'گزارش مشترک',
      resourceTitle: 'ابزار گزارش',
      peopleTitle: 'همراهان محلی',
      eventTitle: 'نشست تشکل‌ها',
      eventHeadline: 'از مشاهدهٔ محلی تا گزارش مشترک',
      labTitle: 'نقشهٔ مشاهدات',
      labIconAsset: 'assets/images/sharaf/users.webp',
      bannerFa: 'مشاهده‌های مجموعهٔ خود را با شاهد و محل کلی ثبت کنید.',
      defaultNameFa: 'محمد رستگار',
      defaultOrgFa: 'انجمن نمونهٔ زیست‌یار',
      focusFa: 'محیط زیست محلی',
    ),
    SharafRole(
      id: 'press_rep',
      titleFa: 'خبرنگار و تحلیل‌گر رسانه‌ای',
      subtitleFa: 'بسته رسانه‌ای، گفتمان‌سازی و شفافیت قانون‌گذاری',
      descriptionFa:
          'دریافت بسته‌های خبری تخصصی، پیگیری استعلام‌های رسانه‌ای و اطلاع‌رسانی فرآیند تصویب قوانین.',
      icon: Iconsax.microphone_copy,
      accentColor: Color(0xFFE11D48),
      capabilities: [
        'دریافت کیت رسانه‌ای مسائل راهبردی (Presskit)',
        'ارسال استعلام و پرسش از دبیرخانه و نمایندگان',
        'انتشار تحلیل‌های رسانه‌ای مرتبط با بسته‌ها',
      ],
      leadFa: 'از شناخت مسئله تا پرسش دقیق',
      descFa: 'بستهٔ موضوع را ببینید و پرسش تخصصی خود را برای دبیر نشست بفرستید.',
      ctaFa: 'دیدن بستهٔ رسانه‌ای',
      imageAsset: 'assets/images/sharaf/media.webp',
      noticeFa: 'بستهٔ نمونهٔ نشست آب برای بررسی شما آماده است.',
      taskFa: 'پرسش‌های مستند و روشن خود را برای دبیر نشست ثبت کنید.',
      jobFa: 'خبرنگار و تحلیل‌گر رسانه‌ای',
      kind: 'question',
      shortTitle: 'رسانه',
      mainTool: 'روایت رسانه‌ای',
      resourceTitle: 'بستهٔ رسانه‌ای',
      peopleTitle: 'ارتباط با دفاتر',
      eventTitle: 'اتاق خبر',
      eventHeadline: 'بررسی ادعا و تعیین خلأ اطلاعاتی',
      labTitle: 'نقشهٔ پرسش',
      labIconAsset: 'assets/images/sharaf/media.webp',
      bannerFa: 'پرسش‌ها را به شواهد و منبع دقیق وصل کنید.',
      defaultNameFa: 'نازنین مرادی',
      defaultOrgFa: 'رسانهٔ نمونهٔ نگاه',
      focusFa: 'مسائل اجتماعی',
    ),
    SharafRole(
      id: 'student',
      titleFa: 'دانشجو و دانش‌آموز پژوهشگر',
      subtitleFa: 'مأموریت‌های حل مسئله و مسیر رشد نخبگی',
      descriptionFa:
          'انجام مأموریت‌های خلاقانه آموزشی، حل تسک‌های پژوهشی و کسب آمادگی برای ورود به شبکه فرهیختگان.',
      icon: Iconsax.book_1_copy,
      accentColor: Color(0xFF8B5CF6),
      capabilities: [
        'دریافت مأموریت‌های مسئله‌محور با راهنمایی اساتید',
        'ارسال راهکارهای دانشجویی و گزارش‌های خلاصه',
        'دریافت امتیاز اثرگذاری و ارتقا به کارشناس',
      ],
      leadFa: 'اولین همکاری، با یک کار روشن',
      descFa: 'یک فعالیت کوتاه را انجام دهید و از راهنمای گروه بازخورد بگیرید.',
      ctaFa: 'شروع اولین همکاری من',
      imageAsset: 'assets/images/sharaf/file.webp',
      noticeFa: 'یک فعالیت مقدماتی با راهنمایی دبیر گروه آماده است.',
      taskFa: 'دو رویکرد ارائه‌شده را مقایسه و یک پرسش تکمیلی مطرح کنید.',
      jobFa: 'دانشجوی پژوهشگر',
      kind: 'assignment',
      shortTitle: 'دانشجویان',
      mainTool: 'فعالیت دانشجویی',
      resourceTitle: 'مرور منابع',
      peopleTitle: 'راهنماهای تخصصی',
      eventTitle: 'کارگاه تمرینی',
      eventHeadline: 'مقایسهٔ دو راهکار بر پایهٔ شواهد',
      labTitle: 'نقشهٔ مهارت',
      labIconAsset: 'assets/images/sharaf/file.webp',
      bannerFa: 'یادگیری را با یک تمرین کوچک و بازخورد کامل کنید.',
      defaultNameFa: 'نیلوفر حاتمی',
      defaultOrgFa: 'دانشگاه نمونه',
      focusFa: 'اقتصاد و توسعه',
    ),
    SharafRole(
      id: 'mp_rep',
      titleFa: 'نماینده مجلس شورای اسلامی',
      subtitleFa: 'دریافت بسته‌های سیاستی، استعلام نظارتی و بازخورد',
      descriptionFa:
          'بررسی بسته‌های سیاستی تلفیق‌شده کارگروه‌ها، طرح سوالات شفاف‌سازی و ارجاع به کمیسیون‌های تخصصی.',
      icon: Iconsax.courthouse_copy,
      accentColor: Color(0xFF1E3A8A),
      capabilities: [
        'مشاهده خط لوله پیشرفت بسته‌های سیاستی',
        'طرح استعلام تکمیلی از متخصصان و کارگروه',
        'ابلاغ بازخورد کمیسیون و اثرگذاری قانون‌گذاری',
      ],
      leadFa: 'پل ارتباطی پارلمان و نخبگان',
      descFa: 'بررسی بسته‌های سیاستی تلفیق‌شده، طرح استعلام نظارتی و بازخورد به نخبگان.',
      ctaFa: 'ورود به پل تقنینی مجلس',
      imageAsset: 'assets/images/sharaf/parliament.webp',
      noticeFa: '۳ استعلام نخبگانی در انتظار بررسی و ارسال به کمیسیون.',
      taskFa: 'بررسی طرح مدیریت منابع آب و دریافت پیشنهادهای نخبگان.',
      jobFa: 'نماینده مجلس شورای اسلامی',
      kind: 'parliament',
      shortTitle: 'پارلمان',
      mainTool: 'پل تقنینی',
      resourceTitle: 'مرور مصوبات',
      peopleTitle: 'مشاوران کمیسیون',
      eventTitle: 'جلسهٔ صحن',
      eventHeadline: 'بررسی طرح مدیریت منابع آب در صحن مجلس',
      labTitle: 'استعلام نظارتی',
      labIconAsset: 'assets/images/sharaf/parliament.webp',
      bannerFa: 'بسته‌های سیاستی نخبگان را به تصمیم صحن وصل کنید.',
      defaultNameFa: 'دکتر علی حسینی',
      defaultOrgFa: 'مجلس شورای اسلامی',
      focusFa: 'قانون‌گذاری آب',
    ),
  ];

  static SharafRole findById(String id) {
    final normalized = switch (id) {
      'academia' || 'university_prof' => 'university_prof',
      'expert' || 'specialist' => 'specialist',
      'innovation' || 'young_innovator' => 'young_innovator',
      'ngo' || 'civic_lead' => 'civic_lead',
      'media' || 'press_rep' => 'press_rep',
      'student' || 'school' => 'student',
      'mp_office' || 'mp_rep' => 'mp_rep',
      _ => id,
    };
    return officialRoles.firstWhere(
      (r) => r.id == normalized || r.id == id,
      orElse: () => officialRoles[1], // default to specialist
    );
  }
}
