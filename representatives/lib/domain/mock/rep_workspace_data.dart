import 'package:parlink_representatives/domain/models/executive_agency.dart';
import 'package:parlink_representatives/domain/models/law_explorer.dart';
import 'package:parlink_representatives/domain/models/media_interview.dart';
import 'package:parlink_representatives/domain/models/office_training.dart';
import 'package:parlink_representatives/domain/models/rep_field.dart';
import 'package:parlink_representatives/domain/models/rep_network.dart';
import 'package:parlink_representatives/domain/models/rep_public_page.dart';
import 'package:parlink_representatives/domain/models/rep_space.dart';
import 'package:parlink_representatives/domain/models/support_desk.dart';

/// داده نمایشی «فضای کار نماینده» — هماهنگ با دموی بک‌اند پارلینک.
abstract final class RepWorkspaceData {
  // ---------------------------------------------------------------------------
  // فضای همکاران — تجربه‌ها
  // ---------------------------------------------------------------------------
  static List<RepExperience> experiences() => const [
        RepExperience(
          id: 'exp-1',
          authorName: 'حجت‌الاسلام نوری — نماینده اسبق زابل',
          topic: 'انرژی',
          title: 'پیگیری موفق نوبت‌دهی پست برق روستایی',
          body:
              'در حوزه ما اکثر درخواست‌ها درباره برق روستایی بود. پیگیری سه‌جانبه '
              '(فرمانداری + توزیع + بودجه استانی) در ۴۵ روز جواب داد؛ ۴۲۰ مشترک متصل شدند. '
              'جزئیات مراحل و نامه‌ها را در جلسه مشترک ارائه می‌کنم.',
          timeAgo: '۲ روز پیش',
          likes: 31,
          periodLabel: 'دوره دهم و یازدهم',
          isVeteran: true,
        ),
        RepExperience(
          id: 'exp-2',
          authorName: 'دکتر رضایی — نماینده اسبق قم',
          topic: 'تعهدات ارزی',
          title: 'الگوی جلسه مشترک برای تعهدات ارزی',
          body:
              'پیشنهاد می‌کنم برای موضوع تعهدات ارزی جلسه مشترک با بانک مرکزی بگذاریم. '
              'پرونده‌های واحدهای تولیدی مشابه است و پاسخ‌دهی پراکنده بوده؛ تجربه ما نشان داد '
              'با یک نامه جمع‌بستی از سوی چند نماینده، پرونده‌ها سریع‌تر تعیین تکلیف می‌شوند.',
          timeAgo: '۵ روز پیش',
          likes: 26,
          periodLabel: 'دوره نهم تا یازدهم',
          isVeteran: true,
        ),
        RepExperience(
          id: 'exp-3',
          authorName: 'مهندس کاظمی — نماینده تبریز',
          topic: 'آموزش',
          title: 'کمک‌های مردمی مدارس فرسوده',
          body:
              'برای مدارس فرسوده، ستاد نوسازی + خیرین مدرسه‌ساز را همزمان فعال کردیم؛ '
              'سه مدرسه در یک سال بازسازی شد. اگر دفتر شما الگوی مشابهی دارد، به اشتراک بگذارید.',
          timeAgo: '۱ هفته پیش',
          likes: 18,
          periodLabel: 'دوره دوازدهم',
        ),
        RepExperience(
          id: 'exp-4',
          authorName: 'دکتر موسوی — نماینده اسبق مشهد',
          topic: 'خدمات دفتر',
          title: 'ساماندهی مراجعات مردمی در ماه‌های پرترافیک',
          body:
              'در دوره قبل، صف مراجعات حضوری گاه به چند روز می‌رسید. با تقسیم نوبت '
              '(صبح: معیشت و اسکان، عصر: نامه‌نگاری و پیگیری اداری) و ثبت همه درخواست‌ها '
              'در یک دفترچه رهگیری مشترک، هم مردم راضی‌تر شدند و هم مسئول دفتر کمتر دچار '
              'خطای پیگیری شد. این الگو را به نمایندگان تازه‌وارد توصیه می‌کنم.',
          timeAgo: '۳ روز پیش',
          likes: 44,
          periodLabel: 'دوره هشتم تا یازدهم',
          isVeteran: true,
        ),
        RepExperience(
          id: 'exp-5',
          authorName: 'دکتر احمدی — نماینده اسبق اهواز',
          topic: 'عمران',
          title: 'شتاب‌دهی پروژه‌های نیمه‌تمام با کارگروه استانی',
          body:
              'پروژه‌های نیمه‌تمام معمولاً بین دستگاه‌ها می‌مانند. تشکیل کارگروه ماهانه '
              'با استانداری، سازمان برنامه و پیمانکار اصلی، و پیگیری مصوبات در صحن کمیسیون '
              'عمران مجلس، سه پل و دو راه روستایی را در کمتر از یک سال به بهره‌برداری رساند.',
          timeAgo: '۱۰ روز پیش',
          likes: 37,
          periodLabel: 'دوره دهم و یازدهم',
          isVeteran: true,
        ),
        RepExperience(
          id: 'exp-6',
          authorName: 'مهندس جعفری — نماینده بیرجند',
          topic: 'آب و کشاورزی',
          title: 'هماهنگی آبیاری نوین با جهاد کشاورزی',
          body:
              'برای باغات عناب، سهم آورده کشاورز را با اعتبار استانی و معرفی دفتر پایین آوردیم. '
              'کلید کار: یک فایل مشترک از متقاضیان تأییدشده و بازدید میدانی ماهانه با کارشناس جهاد.',
          timeAgo: '۴ روز پیش',
          likes: 15,
          periodLabel: 'دوره دوازدهم',
        ),
      ];

  // ---------------------------------------------------------------------------
  // موضوعات پرتکرار بین نمایندگان
  // ---------------------------------------------------------------------------
  static List<HotTopic> hotTopics() => const [
        HotTopic(
          id: 'topic-1',
          title: 'چالش تعهدات ارزی',
          description:
              'مردم و واحدهای تولیدی زیادی درباره عدم اجرای تعهدات ارزی بانک‌ها به دفاتر '
              'مراجعه می‌کنند؛ نیاز به تصمیم و طرح مشترک داریم.',
          domainLabel: 'اقتصادی',
          inquiryCount: 148,
          confirmCount: 4,
          status: HotTopicStatus.inReview,
          raisedByName: 'نماینده مردم قم',
          raisedAtLabel: '۱۰ روز پیش',
        ),
        HotTopic(
          id: 'topic-2',
          title: 'بالانس برق تابستان',
          description:
              'قطعی برق مناطق روستایی و صنایع کوچک؛ تجربه‌های پیگیری موفق بین همکاران جمع‌آوری شود.',
          domainLabel: 'انرژی',
          inquiryCount: 210,
          confirmCount: 5,
          status: HotTopicStatus.escalated,
          raisedByName: 'نماینده مردم زابل',
          raisedAtLabel: '۳ هفته پیش',
        ),
        HotTopic(
          id: 'topic-3',
          title: 'نوسان قیمت نهاده‌های دام',
          description:
              'گزارش مراجعات مردم درباره دامداران خرد و گران‌شدن نهاده‌ها؛ پیگیری با وزارت جهاد کشاورزی.',
          domainLabel: 'اقتصادی',
          inquiryCount: 96,
          confirmCount: 3,
          status: HotTopicStatus.open,
          raisedByName: 'نماینده مردم مشهد',
          raisedAtLabel: '۱ هفته پیش',
        ),
      ];

  // ---------------------------------------------------------------------------
  // بانک قوانین + سرگذشت با هوش مصنوعی
  // ---------------------------------------------------------------------------
  static List<LawEntry> laws() => const [
        LawEntry(
          id: 'law-1',
          title: 'قانون واردات خودرو به کشور',
          subject: 'واردات خودرو',
          approvalDateLabel: '۱۴۰۲/۱۱/۱۵',
          status: 'معتبر',
          summary:
              'تعیین تکلیف واردات خودرو، ثبت سفارش و تخصیص ارز برای واردکنندگان رسمی.',
          sourceUrl: 'https://rc.majlis.ir',
        ),
        LawEntry(
          id: 'law-2',
          title: 'قانون تنظیم بازار ارز',
          subject: 'بازار ارز',
          approvalDateLabel: '۱۴۰۰/۰۴/۰۸',
          status: 'دارای اصلاحیه',
          summary: 'ساماندهی بازار ارز، تعهدات ارزی بانک‌ها و ضوابط حواله.',
          sourceUrl: 'https://rc.majlis.ir',
        ),
        LawEntry(
          id: 'law-3',
          title: 'قانون بالانس برق و اصلاح الگوی مصرف',
          subject: 'انرژی',
          approvalDateLabel: '۱۴۰۳/۰۲/۲۹',
          status: 'معتبر',
          summary: 'تکالیف دولت در تأمین برق، توسعه تجدیدپذیرها و مدیریت مصرف.',
          sourceUrl: 'https://rc.majlis.ir',
        ),
        LawEntry(
          id: 'law-4',
          title: 'قانون جهش تولید دانش‌بنیان',
          subject: 'اقتصاد دانش‌بنیان',
          approvalDateLabel: '۱۴۰۱/۱۱/۲۴',
          status: 'معتبر',
          summary: 'معافیت‌ها و تسهیلات شرکت‌های دانش‌بنیان و صندوق‌های حمایت.',
          sourceUrl: 'https://rc.majlis.ir',
        ),
        LawEntry(
          id: 'law-5',
          title: 'قانون ساماندهی مبادلات ارزی صادرکنندگان',
          subject: 'تعهدات ارزی',
          approvalDateLabel: '۱۳۹۸/۰۵/۱۲',
          status: 'منقضی',
          summary: 'تکلیف بازگشت ارز حاصل از صادرات و ضمانت اجراها.',
          sourceUrl: 'https://rc.majlis.ir',
        ),
      ];

  /// خط زمانی دموی «سرگذشت قانون» — در اپ واقعی از هوش مصنوعی بک‌اند تولید می‌شود.
  static LawHistory lawHistory(LawEntry law) {
    final timeline = <LawTimelineEvent>[
      LawTimelineEvent(
        dateLabel: law.approvalDateLabel,
        title: 'تصویب در مجلس شورای اسلامی',
        description:
            '«${law.title}» در صحن علنی مجلس تصویب و به شورای نگهبان ارسال شد.',
        kind: LawTimelineKind.approval,
      ),
      const LawTimelineEvent(
        dateLabel: 'یک ماه بعد',
        title: 'ابلاغ به دولت',
        description:
            'پس از تأیید نهایی، قانون برای اجرا به دولت ابلاغ و در روزنامه رسمی منتشر شد.',
        kind: LawTimelineKind.announcement,
      ),
      LawTimelineEvent(
        dateLabel: 'دو سال بعد',
        title: 'اصلاحیه و تکمیل',
        description:
            'در اجرای قانون، آیین‌نامه‌های اجرایی تدوین شد و بخشی از ضوابط در قالب '
            '«${law.subject}» اصلاح گردید.',
        kind: LawTimelineKind.amendment,
      ),
      LawTimelineEvent(
        dateLabel: 'اکنون',
        title: 'وضعیت اجرا',
        description:
            'وضعیت کنونی قانون «${law.status}» است؛ مراجعات مردمی نشان می‌دهد مهم‌ترین '
            'چالش، اجرای منظم و پاسخ‌گویی دستگاه‌های مجری است.',
        kind: LawTimelineKind.note,
      ),
    ];
    return LawHistory(
      lawId: law.id,
      summary:
          '«${law.title}» در ${law.approvalDateLabel} تصویب شد و مسیر آن از ابلاغ تا '
          'آیین‌نامه‌های اجرایی و اصلاحیه‌های بعدی ادامه داشته است. در حوزه '
          '${law.subject}، ترتیب قوانین مرتبط و وضعیت فعلی («${law.status}») برای '
          'پیگیری مراجعات مردمی تعیین‌کننده است.',
      timeline: timeline,
      generatedAtLabel: 'اکنون',
    );
  }

  // ---------------------------------------------------------------------------
  // حوزه تخصصی — گزارش مرکز پژوهش‌ها + اخبار
  // ---------------------------------------------------------------------------
  static List<ResearchReport> reports(RepFieldDomain domain) {
    const shared = <ResearchReport>[
      ResearchReport(
        id: 'report-economy-1',
        title: 'مسیر اجرای تعهدات ارزی بانک‌ها',
        summary:
            'گزارش کارشناسی درباره اثر تکلیف ارزی بر تولید و راهکارهای اجرایی برای تعیین تکلیف پرونده‌ها.',
        documentLabel: 'گزارش-تعهدات-ارزی.pdf',
        dateLabel: '۸ روز پیش',
      ),
      ResearchReport(
        id: 'report-energy-1',
        title: 'گزارش بالانس برق و سهم تجدیدپذیرها',
        summary:
            'تحلیل ظرفیت تولید، مصرف و سناریوهای مدیریت مصرف تابستان؛ پیشنهاد توسعه سولار روستایی.',
        documentLabel: 'گزارش-بالانس-برق.pdf',
        dateLabel: '۱۲ روز پیش',
      ),
      ResearchReport(
        id: 'report-social-1',
        title: 'وضعیت اشتغال نیروی کار متخصص',
        summary: 'روند بیکاری گروه‌های تحصیل‌کرده و سیاست‌های اشتغال‌زایی استانی.',
        documentLabel: 'گزارش-اشتغال.pdf',
        dateLabel: '۲۰ روز پیش',
      ),
      ResearchReport(
        id: 'report-construction-1',
        title: 'پیشنهادهای تأمین مسکن روستایی',
        summary: 'سهم خوداظهاری‌ها و تسهیلات مسکن روستایی در استان‌ها.',
        documentLabel: 'گزارش-مسکن-روستایی.pdf',
        dateLabel: '۳۳ روز پیش',
      ),
      ResearchReport(
        id: 'report-education-1',
        title: 'وضعیت فضای فیزیکی مدارس',
        summary: 'آمار مدارس فرسوده و اولویت‌بندی اعتبارات نوسازی.',
        documentLabel: 'گزارش-مدارس.pdf',
        dateLabel: '۴۱ روز پیش',
      ),
      ResearchReport(
        id: 'report-health-1',
        title: 'پوشش بیمه درمان خانوارها',
        summary: 'تحلیل پوشش بیمه‌ای و سهم پرداخت از جیب شهروندان.',
        documentLabel: 'گزارش-بیمه-درمان.pdf',
        dateLabel: '۱۵ روز پیش',
      ),
      ResearchReport(
        id: 'report-environment-1',
        title: 'آلودگی هوای کلان‌شهرها',
        summary: 'منابع آلودگی و اثر طرح‌های جایگزینی سوخت.',
        documentLabel: 'گزارش-آلودگی-هوا.pdf',
        dateLabel: '۲۵ روز پیش',
      ),
      ResearchReport(
        id: 'report-legal-1',
        title: 'روند اصلاح قوانین تجاری',
        summary: 'بررسی لوایح در دست بررسی کمیسیون‌های اقتصادی.',
        documentLabel: 'گزارش-قوانین-تجاری.pdf',
        dateLabel: '۱۹ روز پیش',
      ),
    ];
    final first = switch (domain) {
      RepFieldDomain.economy => 0,
      RepFieldDomain.energy => 1,
      RepFieldDomain.social => 2,
      RepFieldDomain.construction => 3,
      RepFieldDomain.education => 4,
      RepFieldDomain.health => 5,
      RepFieldDomain.environment => 6,
      RepFieldDomain.legal => 7,
    };
    return [
      shared[first],
      shared[(first + 1) % shared.length],
      shared[(first + 2) % shared.length],
    ];
  }

  static List<FieldNewsItem> news(RepFieldDomain domain) {
    const shared = <FieldNewsItem>[
      FieldNewsItem(
        id: 'news-economy-1',
        title: 'تکلیف جدید بانک‌ها درباره تعهدات ارزی تولیدی‌ها',
        summary: 'آیین‌نامه اجرایی بخشی از تعهدات ارزی بانک‌ها بازنگری شد.',
        sourceName: 'خبرگزاری اقتصادی',
        timeLabel: '۹ ساعت پیش',
      ),
      FieldNewsItem(
        id: 'news-energy-1',
        title: 'افتتاح ۱۲۰ مگاوات نیروگاه خورشیدی جنوب کشور',
        summary: 'فاز نخست نیروگاه خورشیدی با مشارکت بخش خصوصی متصل شد.',
        sourceName: 'خبرگزاری انرژی',
        timeLabel: '۶ ساعت پیش',
      ),
      FieldNewsItem(
        id: 'news-energy-2',
        title: 'اعتبار جدید تجهیز شبکه برق روستایی',
        summary: 'اعتبار تکمیلی تجهیز شبکه توزیع برق روستایی ابلاغ شد.',
        sourceName: 'پایگاه خبری وزارت نیرو',
        timeLabel: '۲۰ ساعت پیش',
      ),
      FieldNewsItem(
        id: 'news-social-1',
        title: 'رشد ثبت‌نام بیمه روستایی',
        summary: 'پوشش بیمه‌ای خانوارهای روستایی نسبت به سال قبل رشد کرد.',
        sourceName: 'خبرگزاری اجتماعی',
        timeLabel: '۱۴ ساعت پیش',
      ),
      FieldNewsItem(
        id: 'news-construction-1',
        title: 'آغاز فاز دوم مسکن ملی در شهرهای کوچک',
        summary: 'تمرکز فاز دوم بر شهرهای زیر ۱۰۰ هزار نفر است.',
        sourceName: 'خبرگزاری عمران',
        timeLabel: '۳۰ ساعت پیش',
      ),
      FieldNewsItem(
        id: 'news-education-1',
        title: 'تخصیص اعتبار نوسازی مدارس فرسوده',
        summary: 'سهمیه نوسازی مدارس فرسوده استان‌ها اعلام شد.',
        sourceName: 'پایگاه خبری آموزش‌وپرورش',
        timeLabel: '۴۰ ساعت پیش',
      ),
      FieldNewsItem(
        id: 'news-health-1',
        title: 'توسعه مراکز درمانی مناطق محروم',
        summary: '۹ مرکز جدید درمانی در مناطق محروم افتتاح شد.',
        sourceName: 'خبرگزاری سلامت',
        timeLabel: '۲۲ ساعت پیش',
      ),
      FieldNewsItem(
        id: 'news-environment-1',
        title: 'کاهش ذرات معلق با جایگزینی سوخت',
        summary: 'گزارش هوای پاک نشان داد تابستان امسال ذرات معلق کمتر بود.',
        sourceName: 'خبرگزاری محیط‌زیست',
        timeLabel: '۲۶ ساعت پیش',
      ),
      FieldNewsItem(
        id: 'news-legal-1',
        title: 'بررسی لایحه تجارت در کمیسیون قضایی',
        summary: 'بند تنظیم مقررات لایحه تجارت به صحن آمد.',
        sourceName: 'خبرگزاری قضایی',
        timeLabel: '۱۸ ساعت پیش',
      ),
    ];
    final first = switch (domain) {
      RepFieldDomain.economy => 0,
      RepFieldDomain.energy => 1,
      RepFieldDomain.social => 3,
      RepFieldDomain.construction => 4,
      RepFieldDomain.education => 5,
      RepFieldDomain.health => 6,
      RepFieldDomain.environment => 7,
      RepFieldDomain.legal => 8,
    };
    return [
      shared[first],
      shared[(first + 1) % shared.length],
      shared[(first + 2) % shared.length],
    ];
  }

  // ---------------------------------------------------------------------------
  // صفحه عمومی نماینده
  // ---------------------------------------------------------------------------
  static List<RepPagePost> publicPosts() => const [
        RepPagePost(
          id: 'pub-1',
          kind: RepPagePostKind.text,
          title: 'گزارش عملکرد تابستان',
          body:
              'پیگیری نوبت‌دهی پست برق روستایی با مدیریت توزیع استان به نتیجه رسید؛ '
              '۴۲۰ مشترک جدید متصل شدند.',
          dateLabel: '۳ روز پیش',
          likes: 84,
          views: 1520,
        ),
        RepPagePost(
          id: 'pub-2',
          kind: RepPagePostKind.live,
          title: 'لایو پرسش‌وپاسخ مردمی',
          body:
              'لایو هفتگی: پاسخ به سؤالات مردم درباره تعرفه‌ها و پیگیری پرونده‌های ارجاعی دفتر.',
          dateLabel: '۸ مرداد',
          mediaLabel: 'لایو-۸-مرداد.mp4',
          liveDurationMin: 65,
          likes: 132,
          views: 2100,
        ),
        RepPagePost(
          id: 'pub-3',
          kind: RepPagePostKind.live,
          title: 'لایو کمیسیون انرژی',
          body: 'خلاصه لایو توضیح برنامه بالانس برق کشور و سهم منابع تجدیدپذیر.',
          dateLabel: '۱ مرداد',
          mediaLabel: 'لایو-کمیسیون-انرژی.mp4',
          liveDurationMin: 48,
          likes: 97,
          views: 1780,
        ),
        RepPagePost(
          id: 'pub-4',
          kind: RepPagePostKind.image,
          title: 'بازدید میدانی از طرح راه روستایی',
          body: 'پیشرفت فیزیکی طرح به ۷۵٪ رسید؛ تلاش می‌کنیم تا پایان پاییز بهره‌برداری شود.',
          dateLabel: '۱۰ روز پیش',
          mediaLabel: 'بازدید-راه.jpg',
          likes: 61,
          views: 990,
        ),
      ];

  // ---------------------------------------------------------------------------
  // مسکن‌ها — منابع اسکانی که نماینده دستی ثبت کرده
  // ---------------------------------------------------------------------------
  static List<HousingResource> housingResources() => const [
        HousingResource(
          id: 'hs-1',
          name: 'اسکان‌گاه‌های شهرداری تهران (خانه مسافر مناطق)',
          province: 'تهران',
          city: 'تهران',
          address: 'مناطق ۲۲گانه شهرداری — معرفی از طریق دفتر نماینده/شهرداری منطقه',
          phone: '۱۳۷',
          capacity: 120,
          costLabel: 'نیم‌بها',
          eligibility: 'راهماندگان، مسافران کم‌درآمد، بیماران بستری خارج از شهر',
          description:
              'اقامت کوتاه‌مدت نیم‌بها برای مسافران و راهماندگان با معرفی دفتر تسهیلات شهرداری یا دفتر نماینده.',
          createdAtLabel: '۱۴۰۵/۰۶/۰۱',
        ),
        HousingResource(
          id: 'hs-2',
          name: 'مهمان‌سراهای کارگری مرکز کار',
          province: 'تهران',
          city: 'تهران',
          address: 'مهمان‌سرای کارگری — محله‌های حاشیه شهر',
          phone: '۱۴۲',
          capacity: 300,
          costLabel: 'نیم‌بها',
          eligibility: 'کارگران فصلی و جویای کار',
          description: 'اقامت ماهانه بسیار ارزان برای کارگران فصلی با معرفی اداره کار.',
          createdAtLabel: '۱۴۰۵/۰۵/۲۸',
        ),
        HousingResource(
          id: 'hs-3',
          name: 'مسکن حمایتی دفتر نماینده (مشهد)',
          province: 'خراسان رضوی',
          city: 'مشهد',
          address: 'بلوار وکیل‌آباد، مجتمع فرهنگی — معرفی از دفتر نماینده',
          phone: '۰۵۱-۳۲۲۰۰۰۰۰',
          capacity: 25,
          costLabel: 'رایگان',
          eligibility: 'خانواده‌های معرفی‌شده دفتر؛ اولویت بیماران',
          description:
              'واحدهای اسکان رایگان موقت برای خانواده‌های در راه‌مانده و بیماران با معرفی دفتر نماینده.',
          createdAtLabel: '۱۴۰۵/۰۶/۱۰',
        ),
        HousingResource(
          id: 'hs-4',
          name: 'مسکن حمایتی دفتر نماینده (اصفهان)',
          province: 'اصفهان',
          city: 'اصفهان',
          address: 'خیابان چهارباغ بالا — هماهنگی با دفتر نماینده',
          phone: '۰۳۱-۳۲۲۵۵۵۰۰',
          capacity: 18,
          costLabel: 'نیم‌بها',
          eligibility: 'مسافران و راهماندگان معرفی‌شده',
          description:
              'اسکان نیم‌بها در مهمان‌سرای هماهنگ‌شده برای مسافران و راهماندگان.',
          createdAtLabel: '۱۴۰۵/۰۶/۰۸',
        ),
      ];

  // ---------------------------------------------------------------------------
  // میز حمایت — درخواست‌های مردمی
  // ---------------------------------------------------------------------------
  static List<SupportDeskRequest> supportRequests() => const [
        SupportDeskRequest(
          id: 'sd-1',
          trackingCode: 'SKN-DEMO-101',
          category: SupportDeskCategory.accommodation,
          citizenName: 'حسین کریمی',
          city: 'تهران',
          resourceTitle: 'اسکان‌گاه‌های شهرداری تهران (خانه مسافر مناطق)',
          formDataSummary: '۳ نفر · ۱۰ شب · همراه بیمار بستری',
          status: SupportDeskStatus.underReview,
          createdAtLabel: '۱۴۰۵/۰۶/۱۵',
          peopleCount: 3,
          adminNote: 'مدارک تأیید شد؛ برای تصمیم نهایی به دفتر نماینده ارسال گردید.',
        ),
        SupportDeskRequest(
          id: 'sd-2',
          trackingCode: 'WAM-LOCAL-772',
          category: SupportDeskCategory.financial,
          citizenName: 'مریم ناصری',
          city: 'تهران',
          resourceTitle: 'وام مسکن روستایی — بنیاد مسکن',
          formDataSummary: 'درآمد اظهاری: ۱۲ میلیون تومان · روستانشین',
          status: SupportDeskStatus.underReview,
          createdAtLabel: '۱۴۰۵/۰۶/۱۴',
          creditScore: 690,
          adminNote: 'بررسی اعتباری اولیه قابل قبول است.',
        ),
        SupportDeskRequest(
          id: 'sd-3',
          trackingCode: 'WAM-LOCAL-118',
          category: SupportDeskCategory.financial,
          citizenName: 'علی رضایی',
          city: 'تهران',
          resourceTitle: 'وام قرض‌الحسنه اضطراری — کمیته امداد',
          formDataSummary: 'درآمد اظهاری: ۶ میلیون تومان · ۱ وام فعال',
          status: SupportDeskStatus.approved,
          createdAtLabel: '۱۴۰۵/۰۶/۱۰',
          creditScore: 610,
          adminNote: 'تأیید ادمین انجام شد.',
          note: 'پذیرفته شد؛ برای تکمیل مدارک به کمیته امداد منطقه معرفی گردید.',
        ),
        SupportDeskRequest(
          id: 'sd-4',
          trackingCode: 'SKN-LOCAL-204',
          category: SupportDeskCategory.accommodation,
          citizenName: 'زهرا احمدی',
          city: 'تهران',
          resourceTitle: 'مهمان‌سراهای کارگری مرکز کار',
          formDataSummary: '۱ نفر · ۱ ماه',
          status: SupportDeskStatus.completed,
          createdAtLabel: '۱۴۰۵/۰۵/۳۰',
          peopleCount: 1,
          adminNote: 'تأیید ادمین.',
          note: 'اسکان با هزینه نیم‌بها انجام شد.',
        ),
      ];

  // ---------------------------------------------------------------------------
  // درخواست‌های رسانه‌ها
  // ---------------------------------------------------------------------------
  static List<MediaInterviewIncoming> mediaInterviews() => const [
        MediaInterviewIncoming(
          id: 'mi-1',
          mediaName: 'خبرگزاری پارلینک نیوز',
          mediaTypeLabel: 'خبرگزاری',
          kind: MediaInterviewKind.inPerson,
          subject: 'مصاحبه درباره بالانس برق و برنامه‌های کمیسیون انرژی',
          status: MediaInterviewState.pending,
          createdAtLabel: '۱۴۰۵/۰۶/۱۶',
          questions:
              '۱) وضعیت نوبت‌دهی پست برق روستایی چطور پیش می‌رود؟ '
              '۲) برنامه کمیسیون برای منابع تجدیدپذیر چیست؟',
          preferredLabel: 'هفته آینده، بعدازظهر',
        ),
        MediaInterviewIncoming(
          id: 'mi-2',
          mediaName: 'روزنامه امید خراسان جنوبی',
          mediaTypeLabel: 'روزنامه',
          kind: MediaInterviewKind.written,
          subject: 'پرسش مکتوب درباره اعتبارات مدارس فرسوده',
          status: MediaInterviewState.approved,
          createdAtLabel: '۱۴۰۵/۰۶/۱۲',
          questions: 'سهم استان از اعتبارات نوسازی چقدر است و جدول زمانی دارد؟',
          preferredLabel: 'پاسخ تا پایان هفته',
        ),
        MediaInterviewIncoming(
          id: 'mi-3',
          mediaName: 'پایگاه خبری شهر فردا',
          mediaTypeLabel: 'پایگاه خبری',
          kind: MediaInterviewKind.phone,
          subject: 'گزارش تلفنی پیشرفت طرح راه‌سازی',
          status: MediaInterviewState.published,
          createdAtLabel: '۱۴۰۵/۰۶/۰۵',
          appointmentLabel: 'چهارشنبه، ۱۶:۰۰',
          note: 'مصاحبه انجام و در شبکه افراد منتشر شد.',
        ),
      ];

  // ---------------------------------------------------------------------------
  // آموزش مسئولان دفتر
  // ---------------------------------------------------------------------------
  static List<OfficeTrainingModule> trainings() => const [
        OfficeTrainingModule(
          id: 'ot-1',
          title: 'نوبت‌دهی و مدیریت مراجعات مردمی',
          category: 'خدمات دفتر',
          summary: 'ساماندهی درخواست‌های حضوری، تلفنی و برخط مردم و اولویت‌بندی فوری‌ها.',
          steps: [
            'همه درخواست‌ها را در اپ پارلینک ثبت کنید تا کد رهگیری صادر شود.',
            'فوری‌ها (سلامت، سرپناه، معیشت اضطراری) را همان روز به نماینده اطلاع دهید.',
            'هفته‌ای یک‌بار گزارش مراجعات را برای جلسه هفتگی آماده کنید.',
          ],
          durationMin: 20,
          media: [
            TrainingMedia(type: TrainingMediaType.image, label: 'راهنمای-نوبت‌دهی.jpg'),
            TrainingMedia(type: TrainingMediaType.video, label: 'آموزش-ثبت-درخواست.mp4'),
          ],
        ),
        OfficeTrainingModule(
          id: 'ot-2',
          title: 'ثبت و پیگیری درخواست حمایتی در اپ',
          category: 'اپ پارلینک',
          summary: 'ثبت درخواست اسکان و وام برای شهروندان و پیگیری وضعیت با کد رهگیری.',
          steps: [
            'از بخش «درخواست‌های حمایتی» منبع مناسب (اسکان/وام) را انتخاب کنید.',
            'فرم خوداظهاری را با شهروند کامل کنید؛ بررسی اعتباری خودکار انجام می‌شود.',
            'پس از ارسال، وضعیت را از تب «پیگیری‌ها» دنبال کنید.',
          ],
          durationMin: 15,
          media: [
            TrainingMedia(type: TrainingMediaType.image, label: 'فرم-خوداظهاری.png'),
          ],
        ),
        OfficeTrainingModule(
          id: 'ot-3',
          title: 'ارتباط با رسانه‌ها و مصاحبه',
          category: 'رسانه',
          summary: 'رزرو مصاحبه برای رسانه‌های تأییدشده و هماهنگی دیدار حضوری/تلفنی/برخط/مکتوب.',
          steps: [
            'رسانه ابتدا در اپ ثبت‌نام و تأیید می‌شود.',
            'درخواست مصاحبه به صندوق رسانه‌ها می‌آید؛ نوع مصاحبه و موضوع مشخص است.',
            'پس از تأیید نماینده، زمان را ثبت کنید؛ انتشار پس از تأیید انجام می‌شود.',
          ],
          durationMin: 25,
        ),
        OfficeTrainingModule(
          id: 'ot-4',
          title: 'گزارش‌گیری از مرکز پژوهش‌ها',
          category: 'پژوهش',
          summary: 'دریافت گزارش‌های حوزه تخصصی نماینده و آماده‌سازی خلاصه برای جلسات.',
          steps: [
            'حوزه تخصصی نماینده در اپ ثبت شده باشد.',
            'گزارش‌های جدید مرکز پژوهش‌ها در بخش «حوزه من» نمایش داده می‌شود.',
            'خلاصه هر گزارش را برای نطق میان‌دره یا جلسات کمیسیون آماده کنید.',
          ],
          durationMin: 15,
        ),
        OfficeTrainingModule(
          id: 'ot-5',
          title: 'نگهداری سوابق و محرمانگی',
          category: 'امور اداری',
          summary: 'اصول نگهداری پرونده شهروندان و حفظ حریم خصوصی داده‌ها.',
          steps: [
            'اطلاعات هویتی و مالی شهروندان فقط در سامانه ثبت شود.',
            'خروجی کاغذی پرونده‌ها ممنوع است.',
            'دسترسی‌ها فقط برای افراد مجاز دفتر تعریف شود.',
          ],
          durationMin: 10,
        ),
      ];

  // ---------------------------------------------------------------------------
  // شبکه نمایندگان — سه اتاق گروهی
  // ---------------------------------------------------------------------------
  static List<RepNetworkRoom> networkRooms({
    required String district,
    required String province,
  }) =>
      [
        RepNetworkRoom(
          id: 'rn-district',
          scope: RepNetworkScope.district,
          title: 'هم‌حوزه‌ای‌ها',
          subtitle: district,
          memberCount: 3,
          unread: 2,
          lastPreview: 'برای بازدید مشترک از پروژه‌های عمرانی هماهنگ کنیم؟',
          lastTimeLabel: '۱۰:۴۲',
        ),
        RepNetworkRoom(
          id: 'rn-province',
          scope: RepNetworkScope.province,
          title: 'نمایندگان استان',
          subtitle: province,
          memberCount: 9,
          unread: 1,
          lastPreview: 'جلسه هماهنگی هفته آینده در استانداری',
          lastTimeLabel: 'دیروز',
        ),
        RepNetworkRoom(
          id: 'rn-national',
          scope: RepNetworkScope.national,
          title: 'کل نمایندگان',
          subtitle: 'سراسر ایران',
          memberCount: 290,
          unread: 0,
          lastPreview: 'متن پیشنهادی نطق میان‌دستور درباره انرژی را گذاشتم.',
          lastTimeLabel: '۲ روز پیش',
        ),
      ];

  static List<RepNetworkMessage> networkMessages({
    required String district,
    required String province,
  }) =>
      [
        // هم‌حوزه
        RepNetworkMessage(
          id: 'rnm-d1',
          roomId: 'rn-district',
          authorId: 'rep-peer-1',
          authorName: 'دکتر رضا نوری',
          authorDistrict: district,
          kind: RepNetworkMessageKind.text,
          body:
              'سلام همکاران. برای بازدید مشترک از پروژه‌های عمرانی حوزه هماهنگ کنیم؟',
          timeLabel: '۱۰:۱۸',
          isMine: false,
        ),
        RepNetworkMessage(
          id: 'rnm-d2',
          roomId: 'rn-district',
          authorId: 'rep-peer-2',
          authorName: 'مهندس سارا کاظمی',
          authorDistrict: district,
          kind: RepNetworkMessageKind.text,
          body: 'من موافقم. سه‌شنبه عصر آزاد هستم.',
          timeLabel: '۱۰:۲۶',
          isMine: false,
          replyTo: const RepNetworkReplyPreview(
            id: 'rnm-d1',
            authorName: 'دکتر رضا نوری',
            snippet: 'برای بازدید مشترک از پروژه‌های عمرانی…',
          ),
        ),
        RepNetworkMessage(
          id: 'rnm-d3',
          roomId: 'rn-district',
          authorId: 'me',
          authorName: 'من',
          authorDistrict: district,
          kind: RepNetworkMessageKind.image,
          body: 'نقشه مسیر پیشنهادی',
          mediaAsset: 'assets/majlis_photo.png',
          timeLabel: '۱۰:۳۵',
          isMine: true,
          receipt: RepMessageReceipt.seen,
          seenByCount: 2,
          seenByNames: const ['دکتر رضا نوری', 'مهندس سارا کاظمی'],
        ),
        RepNetworkMessage(
          id: 'rnm-d4',
          roomId: 'rn-district',
          authorId: 'rep-peer-1',
          authorName: 'دکتر رضا نوری',
          authorDistrict: district,
          kind: RepNetworkMessageKind.text,
          body: 'عالی بود. مسیر را تأیید می‌کنم.',
          timeLabel: '۱۰:۴۲',
          isMine: false,
        ),
        // استان
        RepNetworkMessage(
          id: 'rnm-p1',
          roomId: 'rn-province',
          authorId: 'rep-prov-1',
          authorName: 'حجت‌الاسلام موسوی',
          authorDistrict: 'قائنات',
          kind: RepNetworkMessageKind.text,
          body:
              'همکاران $province؛ جلسه هماهنگی هفته آینده در استانداری برگزار می‌شود.',
          timeLabel: 'دیروز ۱۴:۱۰',
          isMine: false,
        ),
        RepNetworkMessage(
          id: 'rnm-p2',
          roomId: 'rn-province',
          authorId: 'me',
          authorName: 'من',
          authorDistrict: district,
          kind: RepNetworkMessageKind.video,
          body: 'خلاصه گزارش سفر استانی',
          mediaAsset: 'assets/majlis_photo.png',
          timeLabel: 'دیروز ۱۵:۰۲',
          isMine: true,
          receipt: RepMessageReceipt.delivered,
          seenByCount: 3,
          seenByNames: const [
            'حجت‌الاسلام موسوی',
            'نماینده فردوس',
            'نماینده طبس',
          ],
        ),
        RepNetworkMessage(
          id: 'rnm-p3',
          roomId: 'rn-province',
          authorId: 'rep-prov-2',
          authorName: 'نماینده فردوس',
          authorDistrict: 'فردوس',
          kind: RepNetworkMessageKind.text,
          body: 'گزارش را دیدم؛ روی بند بودجه آب روستایی تمرکز کنیم.',
          timeLabel: 'دیروز ۱۶:۲۰',
          isMine: false,
        ),
        // ملی
        RepNetworkMessage(
          id: 'rnm-n1',
          roomId: 'rn-national',
          authorId: 'rep-nat-1',
          authorName: 'نماینده مردم تبریز',
          authorDistrict: 'تبریز',
          kind: RepNetworkMessageKind.text,
          body:
              'متن پیشنهادی نطق میان‌دستور درباره انرژی را اینجا می‌گذارم تا همه نظراتشان را بگویند.',
          timeLabel: '۲ روز پیش',
          isMine: false,
        ),
        RepNetworkMessage(
          id: 'rnm-n2',
          roomId: 'rn-national',
          authorId: 'rep-nat-2',
          authorName: 'نماینده مردم شیراز',
          authorDistrict: 'شیراز',
          kind: RepNetworkMessageKind.image,
          body: 'اینفوگرافیک مصرف برق',
          mediaAsset: 'assets/majlis_photo.png',
          timeLabel: '۲ روز پیش',
          isMine: false,
        ),
        RepNetworkMessage(
          id: 'rnm-n3',
          roomId: 'rn-national',
          authorId: 'me',
          authorName: 'من',
          authorDistrict: district,
          kind: RepNetworkMessageKind.text,
          body: 'پیشنهاد خوب است؛ بند مربوط به نیروگاه‌های کوچک را تقویت کنیم.',
          timeLabel: '۲ روز پیش',
          isMine: true,
          receipt: RepMessageReceipt.seen,
          seenByCount: 18,
          seenByNames: const [],
          replyTo: const RepNetworkReplyPreview(
            id: 'rnm-n1',
            authorName: 'نماینده مردم تبریز',
            snippet: 'متن پیشنهادی نطق میان‌دستور…',
          ),
        ),
      ];

  // ---------------------------------------------------------------------------
  // دستگاه‌های اجرایی
  // ---------------------------------------------------------------------------
  static List<ExecutiveAgency> executiveAgencies() => const [
        ExecutiveAgency(
          id: 'ea-1',
          name: 'وزارت کشور',
          shortName: 'کشور',
          category: 'ministry',
          description: 'امور داخلی، استانداری‌ها، شوراها و امنیت داخلی.',
          phone: '۰۲۱-۶۶۴۰۹۰۱۰',
          email: 'info@moi.ir',
          website: 'https://www.moi.ir',
          address: 'تهران، خیابان فاطمی',
          contactPerson: 'دفتر روابط عمومی',
        ),
        ExecutiveAgency(
          id: 'ea-2',
          name: 'وزارت راه و شهرسازی',
          shortName: 'راه',
          category: 'ministry',
          description: 'حمل‌ونقل، راه‌ها، مسکن و شهرسازی.',
          phone: '۰۲۱-۶۶۱۵۸۰۰۰',
          email: 'info@mrud.ir',
          website: 'https://www.mrud.ir',
          address: 'تهران، میدان آرژانتین',
          contactPerson: 'دفتر ارتباطات مردمی',
        ),
        ExecutiveAgency(
          id: 'ea-3',
          name: 'وزارت نیرو',
          shortName: 'نیرو',
          category: 'ministry',
          description: 'برق، آب و انرژی‌های تجدیدپذیر.',
          phone: '۰۲۱-۸۱۶۰۶۰۰۰',
          email: 'info@moe.gov.ir',
          website: 'https://www.moe.gov.ir',
          address: 'تهران، خیابان فلسطین',
          contactPerson: 'مرکز ارتباطات',
        ),
        ExecutiveAgency(
          id: 'ea-4',
          name: 'وزارت بهداشت، درمان و آموزش پزشکی',
          shortName: 'بهداشت',
          category: 'ministry',
          description: 'سلامت عمومی، درمان و آموزش پزشکی.',
          phone: '۰۲۱-۸۱۴۵۰۰۰۰',
          email: 'info@behdasht.gov.ir',
          website: 'https://behdasht.gov.ir',
          address: 'تهران، خیابان حافظ',
          contactPerson: 'سامانه ۱۹۰ / روابط عمومی',
        ),
        ExecutiveAgency(
          id: 'ea-5',
          name: 'وزارت آموزش و پرورش',
          shortName: 'آموزش',
          category: 'ministry',
          description: 'مدارس، معلمان و برنامه‌های آموزشی.',
          phone: '۰۲۱-۸۲۲۸۰۰۰۰',
          email: 'info@medu.ir',
          website: 'https://www.medu.ir',
          address: 'تهران، خیابان ایرانشهر',
          contactPerson: 'دفتر پاسخگویی',
        ),
        ExecutiveAgency(
          id: 'ea-6',
          name: 'وزارت تعاون، کار و رفاه اجتماعی',
          shortName: 'کار',
          category: 'ministry',
          description: 'اشتغال، بیمه و رفاه اجتماعی.',
          phone: '۰۲۱-۸۱۲۳۰۰۰۰',
          email: 'info@mcls.gov.ir',
          website: 'https://www.mcls.gov.ir',
          address: 'تهران، خیابان آزادی',
          contactPerson: 'مرکز ارتباطات مردمی',
        ),
        ExecutiveAgency(
          id: 'ea-7',
          name: 'سازمان برنامه و بودجه کشور',
          shortName: 'برنامه',
          category: 'organization',
          description: 'بودجه‌ریزی، برنامه‌ریزی ملی و نظارت بر طرح‌ها.',
          phone: '۰۲۱-۳۳۳۵۵۰۰۰',
          email: 'info@mporg.ir',
          website: 'https://www.mporg.ir',
          address: 'تهران، خیابان بهشتی',
          contactPerson: 'دفتر ریاست',
        ),
        ExecutiveAgency(
          id: 'ea-8',
          name: 'سازمان حفاظت محیط زیست',
          shortName: 'محیط زیست',
          category: 'organization',
          description: 'حفاظت از محیط زیست و نظارت بر آلاینده‌ها.',
          phone: '۰۲۱-۸۸۲۳۳۰۰۱',
          email: 'info@doe.ir',
          website: 'https://www.doe.ir',
          address: 'تهران، پارک پردیسان',
          contactPerson: 'روابط عمومی',
        ),
        ExecutiveAgency(
          id: 'ea-9',
          name: 'شهرداری تهران',
          shortName: 'شهرداری',
          category: 'municipal',
          description: 'خدمات شهری، حمل‌ونقل و پروژه‌های عمرانی شهر تهران.',
          phone: '۱۳۷',
          email: 'info@tehran.ir',
          website: 'https://www.tehran.ir',
          address: 'تهران، بهشت',
          province: 'تهران',
          contactPerson: 'سامانه ۱۳۷',
        ),
        ExecutiveAgency(
          id: 'ea-10',
          name: 'استانداری تهران',
          shortName: 'استانداری',
          category: 'provincial',
          description: 'هماهنگی دستگاه‌های اجرایی استان تهران.',
          phone: '۰۲۱-۸۸۹۰۱۰۰۰',
          email: 'info@ostan-th.ir',
          website: 'https://www.ostan-th.ir',
          address: 'تهران، خیابان فلسطین',
          province: 'تهران',
          contactPerson: 'دفتر استاندار',
        ),
      ];

  // ---------------------------------------------------------------------------
  // ارتباط با مرکز پژوهش‌ها
  // ---------------------------------------------------------------------------
  static List<ResearchCenterFeedback> researchFeedback() => const [
        ResearchCenterFeedback(
          id: 'rcf-demo-1',
          kind: ResearchFeedbackKind.suggestion,
          domainKey: 'energy',
          subject: 'نیاز به گزارش مقایسه‌ای تعرفه‌های برق روستایی',
          body:
              'پیشنهاد می‌شود مرکز پژوهش‌ها گزارشی درباره اثر اصلاح تعرفه برق روستایی '
              'بر معیشت دهک‌های پایین تهیه کند تا در کمیسیون انرژی قابل استناد باشد.',
          createdAtLabel: '۳ روز پیش',
          statusLabel: 'جدید',
        ),
        ResearchCenterFeedback(
          id: 'rcf-demo-2',
          kind: ResearchFeedbackKind.criticism,
          domainKey: 'economy',
          subject: 'تأخیر در به‌روزرسانی گزارش تعهدات ارزی',
          body:
              'گزارش قبلی مرکز درباره تعهدات ارزی بیش از یک سال به‌روز نشده و '
              'نمایندگان حوزه‌های صنعتی به داده‌های تازه نیاز دارند.',
          createdAtLabel: '۱ هفته پیش',
          statusLabel: 'دیده‌شده',
        ),
      ];
}
