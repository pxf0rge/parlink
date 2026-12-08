import 'package:flutter/material.dart';

class ParliamentStat {
  const ParliamentStat({
    required this.value,
    required this.label,
    required this.icon,
  });

  final String value;
  final String label;
  final IconData icon;
}

class ParliamentDuty {
  const ParliamentDuty({
    required this.title,
    required this.description,
    required this.icon,
  });

  final String title;
  final String description;
  final IconData icon;
}

class ParliamentStructureNode {
  const ParliamentStructureNode({
    required this.title,
    required this.description,
    required this.icon,
    this.isHighlighted = false,
  });

  final String title;
  final String description;
  final IconData icon;
  final bool isHighlighted;
}

class ParliamentLawStep {
  const ParliamentLawStep({
    required this.title,
    required this.description,
    required this.icon,
  });

  final String title;
  final String description;
  final IconData icon;
}

class ParliamentLeader {
  const ParliamentLeader({
    required this.name,
    required this.role,
    required this.since,
  });

  final String name;
  final String role;
  final String since;
}

class ParliamentTimelineEvent {
  const ParliamentTimelineEvent({
    required this.year,
    required this.title,
    required this.description,
  });

  final String year;
  final String title;
  final String description;
}

class ParliamentCommission {
  const ParliamentCommission({
    required this.title,
    required this.description,
    required this.icon,
  });

  final String title;
  final String description;
  final IconData icon;
}

class ParliamentSection {
  const ParliamentSection({
    required this.id,
    required this.title,
    required this.icon,
    required this.summary,
    required this.body,
    this.bullets = const [],
  });

  final String id;
  final String title;
  final IconData icon;
  final String summary;
  final String body;
  final List<String> bullets;
}

abstract final class ParliamentContent {
  // ─── هدر ───────────────────────────────────────────────────────────
  static const String title = 'مجلس شورای اسلامی';
  static const String subtitle = 'مجلس ملی و قانون‌گذار کشور';

  // ─── بخش ۱: معرفی عمومی ─────────────────────────────────────────
  static const String overviewTitle = 'مجلس شورای اسلامی چیست؟';
  static const String overviewBody =
      'مجلس شورای اسلامی نهادی است که نمایندگان منتخب مردم در آن '
      'قانون می‌سازند، بودجه کشور را تصویب می‌کنند و بر کار دولت '
      'نظارت دارند. هر شهروند ایرانی با رأی دادن در انتخابات، '
      'مستقیماً در تعیین این نمایندگان نقش دارد.\n\n'
      'ایران یک مجلس ملی دارد — یعنی همه تصمیم‌های قانون‌گذاری '
      'در همین یک نهاد گرفته می‌شود. نمایندگان هر ۴ سال یک‌بار '
      'با رأی مستقیم مردم انتخاب می‌شوند.';

  static const List<ParliamentStat> stats = [
    ParliamentStat(value: '۲۹۰', label: 'نماینده', icon: Icons.people_rounded),
    ParliamentStat(
        value: '۴ سال', label: 'هر دوره', icon: Icons.schedule_rounded),
    ParliamentStat(
        value: '۲۰۷', label: 'حوزه انتخابیه', icon: Icons.map_rounded),
    ParliamentStat(
        value: '۳۱', label: 'استان', icon: Icons.location_city_rounded),
  ];

  // ─── بخش ۲: مجلس حاضر ──────────────────────────────────────────
  static const String currentTermTitle = 'مجلس حاضر';
  static const String currentTermSubtitle = 'دوره دوازدهم — سی‌وششمین مجلس';
  static const String currentTermBody =
      'دوازدهمین دوره مجلس شورای اسلامی از خرداد ۱۴۰۳ آغاز به کار کرد. '
      'انتخابات این دوره در دو مرحله برگزار شد: '
      'مرحله اول یازدهم اسفند ۱۴۰۲ و مرحله دوم بیستم اردیبهشت ۱۴۰۳. '
      'بیش از ۴۸ هزار نفر ثبت‌نام کردند و نهایتاً ۲۹۰ نماینده '
      'از سراسر کشور انتخاب شدند.';

  static const List<String> currentTermFeatures = [
    'آغاز به کار: خرداد ۱۴۰۳',
    'پایان دوره: خرداد ۱۴۰۷',
    'رئیس مجلس: محمد باقر قالیباف',
    'نایب‌رئیس اول: علی نیکزاد',
    'نایب‌رئیس دوم: حمیدرضا حاج‌بابایی',
    'اکثریت کرسی‌ها در اختیار اصولگرایان',
  ];

  static const List<ParliamentLeader> leadership = [
    ParliamentLeader(
        name: 'محمد باقر قالیباف',
        role: 'رئیس مجلس',
        since: 'از سال ۱۳۹۹'),
    ParliamentLeader(
        name: 'علی نیکزاد',
        role: 'نایب‌رئیس اول',
        since: 'از سال ۱۴۰۴'),
    ParliamentLeader(
        name: 'حمیدرضا حاج‌بابایی',
        role: 'نایب‌رئیس دوم',
        since: 'از سال ۱۴۰۴'),
  ];

  // ─── بخش ۳: وظایف و اختیارات (کارت‌ها) ───────────────────────
  static const List<ParliamentDuty> duties = [
    ParliamentDuty(
      title: 'قانون‌گذاری',
      description:
          'قوانین جدید را تصویب می‌کند و قوانین قدیمی را اصلاح یا لغو می‌کند.',
      icon: Icons.gavel_rounded,
    ),
    ParliamentDuty(
      title: 'نظارت',
      description:
          'بر عملکرد دولت، وزارتخانه‌ها و دستگاه‌های اجرایی نظارت دارد.',
      icon: Icons.remove_red_eye_rounded,
    ),
    ParliamentDuty(
      title: 'تصویب بودجه',
      description:
          'بودجه سالانه کشور را بررسی و تصویب می‌کند تا هزینه‌کرد دولت مشخص شود.',
      icon: Icons.account_balance_wallet_rounded,
    ),
    ParliamentDuty(
      title: 'بررسی مسائل مهم',
      description:
          'درباره موضوعات مهم ملی تحقیق می‌کند و در صورت لزوم وزیران را استیضاح می‌کند.',
      icon: Icons.search_rounded,
    ),
    ParliamentDuty(
      title: 'سیاست‌گذاری عمومی',
      description:
          'در تعیین سیاست‌های کلی کشور در حوزه‌های اقتصادی، اجتماعی و فرهنگی نقش دارد.',
      icon: Icons.public_rounded,
    ),
    ParliamentDuty(
      title: 'تأیید معاهدات',
      description:
          'قراردادها و توافق‌های بین‌المللی دولت با کشورهای دیگر را تأیید می‌کند.',
      icon: Icons.handshake_rounded,
    ),
  ];

  // ─── بخش ۴: ساختار مجلس ─────────────────────────────────────────
  static const List<ParliamentStructureNode> structure = [
    ParliamentStructureNode(
      title: 'نمایندگان',
      description:
          '۲۹۰ نماینده منتخب مردم از سراسر کشور — اساس و پایه مجلس هستند.',
      icon: Icons.people_rounded,
    ),
    ParliamentStructureNode(
      title: 'هیئت رئیسه',
      description:
          'رئیس و دو نایب‌رئیس که نمایندگان هر سال انتخابشان می‌کنند؛ '
          'جلسات را اداره می‌کنند.',
      icon: Icons.supervisor_account_rounded,
      isHighlighted: true,
    ),
    ParliamentStructureNode(
      title: 'کمیسیون‌های تخصصی',
      description:
          '۱۳ کمیسیون که هر لایحه و طرح را قبل از رفتن به صحن مجلس '
          'در حوزه تخصصی خود بررسی می‌کنند.',
      icon: Icons.grid_view_rounded,
    ),
    ParliamentStructureNode(
      title: 'صحن علنی',
      description:
          'جایی که همه نمایندگان دور هم جمع می‌شوند، بحث می‌کنند و رأی می‌دهند.',
      icon: Icons.record_voice_over_rounded,
      isHighlighted: true,
    ),
  ];

  // ─── بخش ۵: مسیر تصویب قانون (timeline کامل) ───────────────────
  static const List<ParliamentLawStep> lawTimeline = [
    ParliamentLawStep(
      title: 'ایده یا پیشنهاد',
      description:
          'ماجرا اینجا شروع می‌شود — یک مشکل در جامعه، یک نیاز جدید، '
          'یا یک ایده برای بهتر شدن زندگی مردم.',
      icon: Icons.lightbulb_rounded,
    ),
    ParliamentLawStep(
      title: 'طرح یا لایحه',
      description:
          'ایده به یک متن رسمی تبدیل می‌شود. اگر از طرف نمایندگان باشد «طرح» '
          'و اگر از طرف دولت باشد «لایحه» نام دارد.',
      icon: Icons.edit_document,
    ),
    ParliamentLawStep(
      title: 'بررسی در کمیسیون',
      description:
          'کمیسیون تخصصی مرتبط متن را بررسی می‌کند، اصلاح می‌کند '
          'و نظر کارشناسی می‌دهد.',
      icon: Icons.groups_rounded,
    ),
    ParliamentLawStep(
      title: 'بررسی در صحن مجلس',
      description:
          'متن در صحن علنی مجلس قرائت می‌شود، نمایندگان نظر می‌دهند '
          'و پیشنهادهای اصلاحی ارائه می‌کنند.',
      icon: Icons.record_voice_over_rounded,
    ),
    ParliamentLawStep(
      title: 'رأی‌گیری',
      description:
          'نمایندگان رأی می‌دهند. اگر اکثریت موافق بودند، مصوبه به مرحله بعد '
          'می‌رود.',
      icon: Icons.how_to_vote_rounded,
    ),
    ParliamentLawStep(
      title: 'بررسی شورای نگهبان',
      description:
          'شورای نگهبان حداکثر ۱۰ روز فرصت دارد بررسی کند که مصوبه '
          'با قانون اساسی و شرع سازگار باشد. در صورت اختلاف، به مجلس '
          'برمی‌گردد یا به مجمع تشخیص مصلحت ارجاع می‌شود.',
      icon: Icons.verified_user_rounded,
    ),
    ParliamentLawStep(
      title: 'تأیید و ابلاغ قانون',
      description:
          'رئیس‌جمهور قانون را امضا می‌کند و برای اجرا ابلاغ می‌شود. '
          'از این لحظه قانون لازم‌الاجراست.',
      icon: Icons.task_alt_rounded,
    ),
  ];

  // ─── تاریخچه ─────────────────────────────────────────────────────
  static const List<ParliamentTimelineEvent> history = [
    ParliamentTimelineEvent(
      year: '۱۲۸۵',
      title: 'شروع مشروطیت',
      description:
          'با انقلاب مشروطه، برای اولین‌بار مجلس ملی در ایران شکل گرفت '
          'و مردم توانستند از طریق نماینده، در سرنوشت کشور نقش داشته باشند.',
    ),
    ParliamentTimelineEvent(
      year: '۱۳۵۸',
      title: 'بعد از انقلاب',
      description:
          'مجلس سنا منحل شد و ساختار قانون‌گذاری دوباره طراحی شد. '
          'شورای نگهبان هم وارد فرایند تصویب قوانین شد.',
    ),
    ParliamentTimelineEvent(
      year: '۱۳۵۹',
      title: 'اولین دوره',
      description:
          'اولین دوره مجلس شورای اسلامی در ۲۴ فروردین ۱۳۵۹ آغاز به کار کرد '
          'و نام «مجلس ملی» به «مجلس شورای اسلامی» تغییر کرد.',
    ),
    ParliamentTimelineEvent(
      year: '۱۳۶۸',
      title: 'بازنگری قانون اساسی',
      description:
          'نام و نقش مجلس در قانون اساسی بازنگری‌شده تثبیت شد '
          'و اختیارات نظارتی آن بیشتر شد.',
    ),
    ParliamentTimelineEvent(
      year: '۱۳۸۳',
      title: 'انتقال به بهارستان',
      description:
          'مجلس به ساختمان جدید میدان بهارستان تهران منتقل شد — '
          'همان جایی که امروز جلسات در آن برگزار می‌شود.',
    ),
    ParliamentTimelineEvent(
      year: '۱۴۰۳',
      title: 'دوازدهمین دوره',
      description:
          'انتخابات دو مرحله‌ای برگزار شد و دوازدهمین دوره مجلس '
          '(سی‌وششمین مجلس) از خرداد ۱۴۰۳ کار خود را آغاز کرد.',
    ),
  ];

  // ─── کمیسیون‌های ویژه ───────────────────────────────────────────
  static const List<ParliamentCommission> privilegedCommissions = [
    ParliamentCommission(
      title: 'کمیسیون مشترک',
      description: 'وقتی یک موضوع به چند کمیسیون مربوط باشد.',
      icon: Icons.hub_rounded,
    ),
    ParliamentCommission(
      title: 'کمیسیون ویژه',
      description: 'برای رسیدگی سریع به مسائل فوری و مهم.',
      icon: Icons.priority_high_rounded,
    ),
    ParliamentCommission(
      title: 'کمیسیون تلفیق',
      description: 'وقتی چند مصوبه باید با هم هماهنگ شوند.',
      icon: Icons.merge_rounded,
    ),
    ParliamentCommission(
      title: 'کمیسیون تحقیق',
      description: 'بررسی شکایات و پیگیری تخلفات اداری.',
      icon: Icons.fact_check_rounded,
    ),
    ParliamentCommission(
      title: 'کمیسیون آیین‌نامه داخلی',
      description: 'تعیین قوانین برگزاری جلسات مجلس.',
      icon: Icons.rule_rounded,
    ),
    ParliamentCommission(
      title: 'کمیسیون اصل ۹۰',
      description: 'رسیدگی به شکایت مردم از دستگاه‌های دولتی.',
      icon: Icons.support_agent_rounded,
    ),
  ];

  // ─── کمیسیون‌های تخصصی ──────────────────────────────────────────
  static const List<ParliamentCommission> expertCommissions = [
    ParliamentCommission(
        title: 'آموزش و پژوهش',
        description: 'مدارس، دانشگاه‌ها و فناوری.',
        icon: Icons.school_rounded),
    ParliamentCommission(
        title: 'اجتماعی',
        description: 'کار، رفاه، تأمین اجتماعی و خانواده.',
        icon: Icons.groups_rounded),
    ParliamentCommission(
        title: 'اقتصادی',
        description: 'بازار، بانک، بیمه و تجارت.',
        icon: Icons.trending_up_rounded),
    ParliamentCommission(
        title: 'امنیت ملی و سیاست خارجی',
        description: 'دفاع، امنیت و روابط با دیگر کشورها.',
        icon: Icons.public_rounded),
    ParliamentCommission(
        title: 'انرژی',
        description: 'نفت، گاز، برق و انرژی‌های نو.',
        icon: Icons.bolt_rounded),
    ParliamentCommission(
        title: 'برنامه، بودجه و محاسبات',
        description: 'بودجه سالانه و هزینه‌کرد دولت.',
        icon: Icons.account_balance_wallet_rounded),
    ParliamentCommission(
        title: 'بهداشت و درمان',
        description: 'سلامت، دارو و خدمات درمانی.',
        icon: Icons.local_hospital_rounded),
    ParliamentCommission(
        title: 'کشور و شوراها',
        description: 'امور داخلی، استانداری و شوراهای شهر.',
        icon: Icons.apartment_rounded),
    ParliamentCommission(
        title: 'صنایع و معادن',
        description: 'کارخانه‌ها، معادن و تولید.',
        icon: Icons.factory_rounded),
    ParliamentCommission(
        title: 'عمران',
        description: 'راه، مسکن، مترو و پل.',
        icon: Icons.construction_rounded),
    ParliamentCommission(
        title: 'فرهنگی',
        description: 'رسانه، هنر، کتاب و گردشگری.',
        icon: Icons.palette_rounded),
    ParliamentCommission(
        title: 'قضایی و حقوقی',
        description: 'قوانین مدنی، کیفری و دادگاه.',
        icon: Icons.gavel_rounded),
    ParliamentCommission(
        title: 'کشاورزی و منابع طبیعی',
        description: 'آب، خاک، جنگل و محیط‌زیست.',
        icon: Icons.eco_rounded),
  ];

  // ─── اختیارات (برای بخش expandable) ────────────────────────────
  static const List<ParliamentSection> sections = [
    ParliamentSection(
      id: 'membership',
      title: 'نمایندگان مجلس',
      icon: Icons.how_to_vote_rounded,
      summary: '۲۹۰ نفر؛ ۵ کرسی مخصوص اقلیت‌های دینی.',
      body:
          'مجلس الان ۲۹۰ نماینده دارد. هر نماینده از یک حوزه انتخابیه '
          'با رأی مستقیم مردم انتخاب می‌شود. در کل ۲۰۷ حوزه داریم — '
          '۲۰۲ حوزه جغرافیایی و ۵ حوزه مخصوص اقلیت‌های دینی.',
      bullets: [
        '۲ کرسی برای ارامنه (شمال و جنوب)',
        '۱ کرسی برای آشوریان و کلدانیان',
        '۱ کرسی برای یهودیان',
        '۱ کرسی برای زرتشتیان',
        'بیشترین کرسی: تهران با ۳۰ نماینده',
        'حداقل سن نامزدی: ۳۰ سال — حداکثر: ۷۵ سال',
        'حداقل مدرک: کارشناسی ارشد یا سطح ۳ حوزه',
      ],
    ),
    ParliamentSection(
      id: 'elections',
      title: 'انتخابات',
      icon: Icons.ballot_rounded,
      summary: 'هر ۴ سال یک‌بار، با رأی مستقیم مردم.',
      body:
          'انتخابات مجلس هر چهار سال یک‌بار برگزار می‌شود. '
          'اگر در مرحله اول هیچ نامزدی ۲۰٪ رأی نیاورد، '
          'مرحله دوم بین دو نفر اول برگزار می‌شود.',
      bullets: [
        'ثبت‌نام آنلاین و بارگذاری مدرک تحصیلی',
        'بررسی صلاحیت توسط شورای نگهبان',
        'حق رأی از ۱۸ سالگی',
        'انتخابات بعدی: سال ۱۴۰۷',
      ],
    ),
    ParliamentSection(
      id: 'institutions',
      title: 'مجلس با چه نهادهایی کار می‌کند؟',
      icon: Icons.device_hub_rounded,
      summary: 'بعد از مجلس، شورای نگهبان و رئیس‌جمهور هم در کار هستند.',
      body:
          'وقتی مجلس یک قانون را تصویب می‌کند، کار تمام نمی‌شود. '
          'شورای نگهبان حداکثر ۱۰ روز بررسی می‌کند که قانون '
          'با شرع و قانون اساسی سازگار باشد. '
          'اگر اختلاف بود، مجمع تشخیص مصلحت میانجی‌گری می‌کند.',
      bullets: [
        'شورای نگهبان: بررسی شرعی و قانونی مصوبات',
        'مجمع تشخیص مصلحت: حل اختلاف بین مجلس و شورای نگهبان',
        'رئیس‌جمهور: امضای قوانین و اجرای آن‌ها',
        'دیوان محاسبات: نظارت مالی (زیرمجموعه مجلس)',
        'مرکز پژوهش‌های مجلس: کمک علمی به نمایندگان',
      ],
    ),
    ParliamentSection(
      id: 'citizens',
      title: 'شما چطور می‌توانید درگیر شوید؟',
      icon: Icons.volunteer_activism_rounded,
      summary: 'قوانین را بخوانید، پیشنهاد بدهید و در جریان باشید.',
      body:
          'پارلینک می‌خواهد فاصله بین مردم و مجلس کمتر شود. '
          'شما می‌توانید قوانین جدید را بخوانید، پیشنهاد ثبت کنید '
          'و از کار مجلس باخبر بمانید. اگر شکایت رسمی از یک دستگاه '
          'دولتی دارید، از طریق کمیسیون اصل ۹۰ پیگیری کنید.',
      bullets: [
        'خواندن قوانین جدید در بخش «قوانین مجلس»',
        'ثبت پیشنهاد در «شبکه افراد»',
        'پیگیری نماینده حوزه خودتان',
        'دیدن خبرها و رویدادهای مجلس در صفحه خانه',
      ],
    ),
  ];

  static const List<String> formerSpeakers = [
    'اکبر هاشمی رفسنجانی — ۱۳۵۹ تا ۱۳۶۸',
    'مهدی کروبی — ۱۳۶۸ تا ۱۳۷۱ و ۱۳۷۹ تا ۱۳۸۳',
    'علی‌اکبر ناطق‌نوری — ۱۳۷۱ تا ۱۳۷۹',
    'غلامعلی حدادعادل — ۱۳۸۳ تا ۱۳۸۷',
    'علی لاریجانی — ۱۳۸۷ تا ۱۳۹۹',
    'محمد باقر قالیباف — ۱۳۹۹ تا امروز',
  ];
}
