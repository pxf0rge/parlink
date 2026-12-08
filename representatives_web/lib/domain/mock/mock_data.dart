import 'package:parlink_representatives_web/domain/enums.dart';
import 'package:parlink_representatives_web/domain/models/activity.dart';
import 'package:parlink_representatives_web/domain/models/app_notification.dart';
import 'package:parlink_representatives_web/domain/models/citizen_request.dart';
import 'package:parlink_representatives_web/domain/models/citizens.dart';
import 'package:parlink_representatives_web/domain/models/message.dart';
import 'package:parlink_representatives_web/domain/models/promise.dart';
import 'package:parlink_representatives_web/domain/models/representative.dart';
import 'package:parlink_representatives_web/domain/models/suggestion.dart';

/// همه داده‌های نمایشی محلی — بدون هیچ وابستگی به بک‌اند.
abstract final class MockData {
  // ---------------------------------------------------------------------------
  // نماینده
  // ---------------------------------------------------------------------------
  static const representative = Representative(
    fullName: 'دکتر محمد احمدی',
    position: 'نماینده مردم بیرجند، درمیان و خوسف در مجلس شورای اسلامی',
    district: 'بیرجند، درمیان و خوسف',
    province: 'خراسان جنوبی',
    city: 'بیرجند',
    period: 'دوازدهمین دوره مجلس شورای اسلامی',
    committees: ['کمیسیون عمران', 'کمیسیون اصل نود'],
    bio:
        'دکترای برنامه‌ریزی شهری و عضو هیئت علمی دانشگاه بیرجند. '
        'تمرکز اصلی فعالیت‌ها بر زیرساخت‌های شهری، اشتغال جوانان و رسیدگی به '
        'مشکلات روستاهای محروم حوزه انتخابیه است.',
    phone: '09151234567',
    email: 'm.ahmadi@parlink.ir',
    officeAddress: 'بیرجند، خیابان منتظری، مجتمع اداری، طبقه دوم',
    partyLabel: 'مستقل',
  );

  // ---------------------------------------------------------------------------
  // شهروندان
  // ---------------------------------------------------------------------------
  static const citizens = <Citizen>[
    Citizen(
      id: 'c1',
      fullName: 'علی رضایی',
      city: 'بیرجند',
      phoneMasked: '۰۹۱۵••• ۴۵۲۱',
      bio: 'ساکن محله مهرشهر',
    ),
    Citizen(
      id: 'c2',
      fullName: 'مریم حسینی',
      city: 'قائن',
      phoneMasked: '۰۹۳۵••• ۱۸۷۶',
      bio: 'فعال حوزه آموزش',
    ),
    Citizen(
      id: 'c3',
      fullName: 'حسین محمدی',
      city: 'خوسف',
      phoneMasked: '۰۹۱۵••• ۷۷۳۴',
      bio: 'کشاورز',
    ),
    Citizen(
      id: 'c4',
      fullName: 'زهرا کریمی',
      city: 'درمیان',
      phoneMasked: '۰۹۳۷••• ۲۲۹۱',
      bio: 'پرستار',
    ),
    Citizen(
      id: 'c5',
      fullName: 'رضا ناصری',
      city: 'بیرجند',
      phoneMasked: '۰۹۱۵••• ۹۰۸۸',
      bio: 'مهندس عمران',
    ),
    Citizen(
      id: 'c6',
      fullName: 'فاطمه موسوی',
      city: 'سربیشه',
      phoneMasked: '۰۹۳۵••• ۶۶۱۵',
      bio: 'معلم',
    ),
    Citizen(
      id: 'c7',
      fullName: 'مهدی اکبری',
      city: 'بیرجند',
      phoneMasked: '۰۹۱۵••• ۳۳۱۲',
      bio: 'فعال اقتصادی',
    ),
    Citizen(
      id: 'c8',
      fullName: 'سمیه شریفی',
      city: 'بشرویه',
      phoneMasked: '۰۹۳۷••• ۵۴۰۹',
      bio: 'دانشجوی دکتری',
    ),
    Citizen(
      id: 'c9',
      fullName: 'امیر قاسمی',
      city: 'بیرجند',
      phoneMasked: '۰۹۱۵••• ۱۱۷۵',
      bio: 'خبرنگار محلی',
    ),
  ];

  // ---------------------------------------------------------------------------
  // درخواست‌های شهروندان
  // ---------------------------------------------------------------------------
  static List<CitizenRequest> requests() => [
        CitizenRequest(
          id: 'REQ-1042',
          citizen: citizens[0],
          title: 'درخواست پیگیری وضعیت پروژه عمرانی خیابان مهرشهر',
          description:
              'پروژه آسفالت‌ریزی و جدول‌گذاری خیابان شهید بهشتی (مهرشهر) بیش از '
              'هشت ماه است که نیمه‌کاره رها شده. اهالی محل با وجود بارندگی‌های '
              'اخیر با مشکل جدی رفت‌وآمد و آب‌گرفتگی مواجه هستند. تقاضا دارم '
              'وضعیت پیمانکار و زمان‌بندی اتمام پروژه پیگیری شود.',
          category: 'عمرانی',
          location: 'بیرجند، مهرشهر، خیابان شهید بهشتی',
          dateLabel: '۱۴۰۵/۰۶/۰۸',
          timeAgo: '۳ روز پیش',
          status: RequestStatus.pending,
          attachments: const [
            Attachment(name: 'تصویر محل پروژه.jpg', sizeLabel: '۱٫۴ مگابایت'),
          ],
          timeline: const [
            TimelineEvent(
              title: 'ثبت درخواست',
              dateLabel: '۱۴۰۵/۰۶/۰۸',
              description: 'ثبت از طریق اپلیکیشن پارلینک',
              kind: TimelineKind.created,
            ),
          ],
        ),
        CitizenRequest(
          id: 'REQ-1041',
          citizen: citizens[2],
          title: 'پیگیری رفع مشکل آب کشاورزی روستای محمدیه',
          description:
              'باغداران و کشاورزان روستای محمدیه از کاهش شدید دبی قنات و قطعی '
              'مکرر آب چاه کشاورزی خبر می‌دهند. در فصل برداشت هستیم و این وضعیت '
              'خسارت سنگینی به محصولات وارد کرده است. خواهش می‌کنم موضوع از طریق '
              'اداره امور آب پیگیری شود.',
          category: 'آب و کشاورزی',
          location: 'خوسف، روستای محمدیه',
          dateLabel: '۱۴۰۵/۰۶/۰۶',
          timeAgo: '۵ روز پیش',
          status: RequestStatus.reviewing,
          timeline: const [
            TimelineEvent(
              title: 'ثبت درخواست',
              dateLabel: '۱۴۰۵/۰۶/۰۶',
              description: 'ثبت از طریق اپلیکیشن پارلینک',
              kind: TimelineKind.created,
            ),
            TimelineEvent(
              title: 'شروع بررسی توسط دفتر',
              dateLabel: '۱۴۰۵/۰۶/۰۷',
              description: 'کارشناسی اولیه و مکاتبه با امور آب استان',
              kind: TimelineKind.status,
            ),
          ],
        ),
        CitizenRequest(
          id: 'REQ-1040',
          citizen: citizens[4],
          title: 'اعتراض به تعطیلی بلاتکلیف پروژه مسکن ملی',
          description:
              'متقاضیان مسکن ملی در بیرجند با وجود پرداخت آورده اولیه و طی شدن '
              'مراحل قرعه‌کشی، خبر مشخصی از وضعیت زمین و شروع ساخت ندارند. '
              'حدود ۴۰۰ خانوار در این وضعیت بلاتکلیف‌اند و تقاضای پیگیری داریم.',
          category: 'مسکن',
          location: 'بیرجند، شهرک مسکن ملی',
          dateLabel: '۱۴۰۵/۰۶/۰۴',
          timeAgo: 'یک هفته پیش',
          status: RequestStatus.following,
          timeline: const [
            TimelineEvent(
              title: 'ثبت درخواست',
              dateLabel: '۱۴۰۵/۰۶/۰۴',
              description: 'ثبت از طریق اپلیکیشن پارلینک',
              kind: TimelineKind.created,
            ),
            TimelineEvent(
              title: 'ارجاع به اداره راه و شهرسازی',
              dateLabel: '۱۴۰۵/۰۶/۰۵',
              kind: TimelineKind.referral,
            ),
            TimelineEvent(
              title: 'در دست پیگیری دفتر',
              dateLabel: '۱۴۰۵/۰۶/۰۸',
              description: 'جلسه با مدیرکل راه و شهرسازی',
              kind: TimelineKind.status,
            ),
          ],
        ),
        CitizenRequest(
          id: 'REQ-1039',
          citizen: citizens[1],
          title: 'پیگیری تجهیز مدارس روستایی به سیستم گرمایشی',
          description:
              'چند مدرسه روستایی در بخش مرکزی قائن هنوز از بخاری نفتی استفاده '
              'می‌کنند. با شروع سال تحصیلی، خطرات ایمنی و مشکلات تأمین سوخت '
              'نگران‌کننده است. تقاضای تسریع در اجرای طرح استانداردسازی '
              'سیستم گرمایشی را داریم.',
          category: 'آموزش',
          location: 'قائن، بخش مرکزی',
          dateLabel: '۱۴۰۵/۰۵/۲۹',
          timeAgo: '۲ هفته پیش',
          status: RequestStatus.responded,
          attachments: const [
            Attachment(name: 'فهرست مدارس.pdf', sizeLabel: '۲۸۰ کیلوبایت', icon: 1),
          ],
          timeline: const [
            TimelineEvent(
              title: 'ثبت درخواست',
              dateLabel: '۱۴۰۵/۰۵/۲۹',
              kind: TimelineKind.created,
            ),
            TimelineEvent(
              title: 'شروع بررسی توسط دفتر',
              dateLabel: '۱۴۰۵/۰۶/۰۱',
              kind: TimelineKind.status,
            ),
            TimelineEvent(
              title: 'ارسال پاسخ به شهروند',
              dateLabel: '۱۴۰۵/۰۶/۰۳',
              kind: TimelineKind.response,
            ),
          ],
          responses: const [
            ResponseEntry(
              text:
                  'سلام خانم حسینی عزیز؛ موضوع از طریق اداره کل نوسازی مدارس '
                  'استان پیگیری و قول مساعد برای اجرای طرح در دو مدرسه دارای '
                  'اولویت داده شد. گزارش تکمیلی ارسال می‌شود.',
              dateLabel: '۱۴۰۵/۰۶/۰۳',
              author: 'دکتر محمد احمدی',
            ),
          ],
        ),
        CitizenRequest(
          id: 'REQ-1038',
          citizen: citizens[6],
          title: 'درخواست حمایت از راه‌اندازی واحد تولیدی نساجی',
          description:
              'به‌عنوان فعال اقتصادی، طرح راه‌اندازی واحد تولید پوشاک با ظرفیت '
              'اشتغال‌زایی ۱۲۰ نفر را دارم. برای دریافت تسهیلات تبصره ۱۸ و '
              'زمین صنعتی نیاز به همراهی و معرفی به دستگاه‌های اجرایی دارم.',
          category: 'اشتغال',
          location: 'بیرجند، شهرک صنعتی',
          dateLabel: '۱۴۰۵/۰۵/۲۵',
          timeAgo: '۳ هفته پیش',
          status: RequestStatus.responded,
          notes: const [
            NoteEntry(
              text: 'طرح اقتصادی قوی است — جلسه حضوری با متقاضی در دفتر انجام شد.',
              dateLabel: '۱۴۰۵/۰۵/۲۸',
            ),
          ],
          timeline: const [
            TimelineEvent(
              title: 'ثبت درخواست',
              dateLabel: '۱۴۰۵/۰۵/۲۵',
              kind: TimelineKind.created,
            ),
            TimelineEvent(
              title: 'جلسه حضوری در دفتر',
              dateLabel: '۱۴۰۵/۰۵/۲۸',
              description: 'بررسی طرح و مستندات',
              kind: TimelineKind.status,
            ),
            TimelineEvent(
              title: 'ارجاع به شهرک‌های صنعتی',
              dateLabel: '۱۴۰۵/۰۵/۳۰',
              kind: TimelineKind.referral,
            ),
            TimelineEvent(
              title: 'ارسال پاسخ به شهروند',
              dateLabel: '۱۴۰۵/۰۶/۰۲',
              kind: TimelineKind.response,
            ),
          ],
          responses: const [
            ResponseEntry(
              text:
                  'سلام آقای اکبری؛ معرفی‌نامه رسمی به شرکت شهرک‌های صنعتی و '
                  'بانک عامل صادر شد. لطفاً برای هماهنگی بیشتر با دفتر تماس بگیرید.',
              dateLabel: '۱۴۰۵/۰۶/۰۲',
            ),
          ],
        ),
        CitizenRequest(
          id: 'REQ-1037',
          citizen: citizens[5],
          title: 'پیگیری نوبت‌دهی مرکز بهداشت سربیشه',
          description:
              'مرکز بهداشت شهرستان سربیشه در برخی خدمات مانند واکسیناسیون و '
              'آزمایش، با کمبود نیرو و نوبت‌های طولانی مواجه است. به‌ویژه '
              'روستاهای دور دست امکان استفاده از خدمات مرکزی را ندارند.',
          category: 'سلامت',
          location: 'سربیشه',
          dateLabel: '۱۴۰۵/۰۵/۱۸',
          timeAgo: 'یک ماه پیش',
          status: RequestStatus.closed,
          timeline: const [
            TimelineEvent(
              title: 'ثبت درخواست',
              dateLabel: '۱۴۰۵/۰۵/۱۸',
              kind: TimelineKind.created,
            ),
            TimelineEvent(
              title: 'پیگیری با دانشگاه علوم پزشکی',
              dateLabel: '۱۴۰۵/۰۵/۲۱',
              kind: TimelineKind.status,
            ),
            TimelineEvent(
              title: 'ارسال پاسخ و بستن درخواست',
              dateLabel: '۱۴۰۵/۰۵/۲۴',
              kind: TimelineKind.response,
            ),
          ],
          responses: const [
            ResponseEntry(
              text:
                  'سلام خانم موسوی؛ با هماهنگی انجام‌شده، اعزام تیم سیار سلامت '
                  'به روستاهای بخش مرکزی از ماه آینده آغاز می‌شود. در صورت '
                  'تداوم مشکل، مجدداً در خدمتیم.',
              dateLabel: '۱۴۰۵/۰۵/۲۴',
            ),
          ],
        ),
        CitizenRequest(
          id: 'REQ-1036',
          citizen: citizens[7],
          title: 'پیشنهاد بررسی وضعیت روشنایی بلوارهای شهر',
          description:
              'بیشتر بلوارهای اصلی بشرویه در برخی مقاطع فاقد روشنایی هستند و '
              'این موضوع تصادفات شبانه را افزایش داده است. درخواست بررسی و '
              'تخصیص اعتبار برای اصلاح روشنایی معابر اصلی دارم.',
          category: 'عمرانی',
          location: 'بشرویه',
          dateLabel: '۱۴۰۵/۰۵/۱۲',
          timeAgo: 'یک ماه پیش',
          status: RequestStatus.reviewing,
          timeline: const [
            TimelineEvent(
              title: 'ثبت درخواست',
              dateLabel: '۱۴۰۵/۰۵/۱۲',
              kind: TimelineKind.created,
            ),
            TimelineEvent(
              title: 'شروع بررسی توسط دفتر',
              dateLabel: '۱۴۰۵/۰۵/۱۵',
              kind: TimelineKind.status,
            ),
          ],
        ),
        CitizenRequest(
          id: 'REQ-1035',
          citizen: citizens[3],
          title: 'پیگیری استخدام نیروی بومی در بیمارستان درمیان',
          description:
              'با توجه به راه‌اندازی بخش‌های جدید بیمارستان ولی‌عصر درمیان، '
              'کمبود پرستار و نیروی بومی احساس می‌شود. تقاضای پیگیری جذب نیروی '
              'بومی از طریق آزمون اختصاصی را دارم.',
          category: 'سلامت',
          location: 'درمیان',
          dateLabel: '۱۴۰۵/۰۵/۰۵',
          timeAgo: 'یک ماه پیش',
          status: RequestStatus.following,
          timeline: const [
            TimelineEvent(
              title: 'ثبت درخواست',
              dateLabel: '۱۴۰۵/۰۵/۰۵',
              kind: TimelineKind.created,
            ),
            TimelineEvent(
              title: 'ارجاع به دانشگاه علوم پزشکی',
              dateLabel: '۱۴۰۵/۰۵/۰۸',
              kind: TimelineKind.referral,
            ),
            TimelineEvent(
              title: 'در دست پیگیری دفتر',
              dateLabel: '۱۴۰۵/۰۵/۲۰',
              description: 'مکاتبه با وزارت بهداشت',
              kind: TimelineKind.status,
            ),
          ],
        ),
        CitizenRequest(
          id: 'REQ-1034',
          citizen: citizens[8],
          title: 'درخواست دسترسی به مصوبات سفر هیئت دولت',
          description:
              'به‌عنوان خبرنگار محلی، برای اطلاع‌رسانی دقیق به مردم، خواهان '
              'دسترسی شفاف به مصوبات سفر اخیر هیئت دولت به خراسان جنوبی و '
              'زمان‌بندی اجرای آن‌ها هستم.',
          category: 'شفافیت',
          location: 'بیرجند',
          dateLabel: '۱۴۰۵/۰۴/۲۸',
          timeAgo: '۶ هفته پیش',
          status: RequestStatus.closed,
          timeline: const [
            TimelineEvent(
              title: 'ثبت درخواست',
              dateLabel: '۱۴۰۵/۰۴/۲۸',
              kind: TimelineKind.created,
            ),
            TimelineEvent(
              title: 'ارسال پاسخ و بستن درخواست',
              dateLabel: '۱۴۰۵/۰۵/۰۲',
              kind: TimelineKind.response,
            ),
          ],
          responses: const [
            ResponseEntry(
              text:
                  'سلام آقای قاسمی؛ فهرست کامل مصوبات و جدول زمان‌بندی اجرا از '
                  'طریق دفتر در اختیار رسانه‌های محلی قرار گرفت. خوشحال می‌شویم '
                  'در نشست خبری ماه آینده نیز حضور داشته باشید.',
              dateLabel: '۱۴۰۵/۰۵/۰۲',
            ),
          ],
        ),
        CitizenRequest(
          id: 'REQ-1033',
          citizen: citizens[0],
          title: 'پیگیری وضعیت بیکاری فارغ‌التحصیلان دانشگاهی',
          description:
              'جمعی از فارغ‌التحصیلان بیکار بیرجند به‌ویژه در رشته‌های فنی و '
              'مهندسی درخواست دارند زمینه اشتغال آن‌ها از طریق ارتباط با '
              'صنایع استان پیگیری شود.',
          category: 'اشتغال',
          location: 'بیرجند',
          dateLabel: '۱۴۰۵/۰۴/۱۵',
          timeAgo: '۲ ماه پیش',
          status: RequestStatus.responded,
          notes: const [
            NoteEntry(text: 'پیشنهاد برگزاری نمایشگاه کار در دانشگاه بیرجند', dateLabel: '۱۴۰۵/۰۴/۲۰'),
          ],
          timeline: const [
            TimelineEvent(
              title: 'ثبت درخواست',
              dateLabel: '۱۴۰۵/۰۴/۱۵',
              kind: TimelineKind.created,
            ),
            TimelineEvent(
              title: 'جلسه با صنایع و پارک علم و فناوری',
              dateLabel: '۱۴۰۵/۰۴/۱۸',
              kind: TimelineKind.status,
            ),
            TimelineEvent(
              title: 'ارسال پاسخ به شهروند',
              dateLabel: '۱۴۰۵/۰۴/۲۲',
              kind: TimelineKind.response,
            ),
          ],
          responses: const [
            ResponseEntry(
              text:
                  'سلام آقای رضایی؛ پیگیری موضوع آغاز شده و برنامه نمایشگاه '
                  'کار با مشارکت دانشگاه در دستور کار است. جزئیات متعاقباً '
                  'اطلاع‌رسانی می‌شود.',
              dateLabel: '۱۴۰۵/۰۴/۲۲',
            ),
          ],
        ),
      ];

  // ---------------------------------------------------------------------------
  // پیشنهادهای مردمی
  // ---------------------------------------------------------------------------
  static List<Suggestion> suggestions() => [
        Suggestion(
          id: 'SUG-231',
          citizen: citizens[0],
          title: 'ایجاد مسیر دوچرخه‌سواری در بلوارهای اصلی شهر',
          description:
              'با توجه به فرهنگ دوچرخه‌سواری در بیرجند و استقبال جوانان، '
              'پیشنهاد می‌شود مسیر ایمن دوچرخه در بلوارهای اصلی مانند بلوار '
              'شهید چمران و پلیس راه ایجاد شود. این اقدام هم به کاهش ترافیک '
              'کمک می‌کند و هم به سلامت شهروندان. مسیر پیشنهادی باید از '
              'پارک‌های محله‌ای عبور کند تا امنیت بیشتری داشته باشد.',
          category: 'حمل‌ونقل شهری',
          dateLabel: '۱۴۰۵/۰۶/۰۷',
          timeAgo: '۴ روز پیش',
          votes: 128,
          status: SuggestionStatus.fresh,
          supporters: const [
            Citizen(id: 'c1', fullName: 'علی رضایی', city: 'بیرجند'),
            Citizen(id: 'c5', fullName: 'رضا ناصری', city: 'بیرجند'),
            Citizen(id: 'c9', fullName: 'امیر قاسمی', city: 'بیرجند'),
            Citizen(id: 'c6', fullName: 'فاطمه موسوی', city: 'سربیشه'),
          ],
          comments: const [
            SuggestionComment(
              author: 'رضا ناصری',
              text: 'عالیه؛ کاش بلوار ابوریحان هم اضافه بشه.',
              dateLabel: '۱۴۰۵/۰۶/۰۷',
            ),
            SuggestionComment(
              author: 'سمیه شریفی',
              text: 'در شهرهای مشابه هم اجرا شده و موفق بوده.',
              dateLabel: '۱۴۰۵/۰۶/۰۸',
            ),
          ],
        ),
        Suggestion(
          id: 'SUG-230',
          citizen: citizens[2],
          title: 'توسعه شبکه آبیاری نوین در دشت خوسف',
          description:
              'با توجه به بحران آب، پیشنهاد می‌شود با تخصیص اعتبار دولتی، '
              'اجرای سامانه آبیاری قطره‌ای و کم‌فشار در باغات زرشک و عناب خوسف '
              'تسریع شود و سهم کشاورزان از هزینه اجرا کاهش یابد.',
          category: 'آب و کشاورزی',
          dateLabel: '۱۴۰۵/۰۶/۰۱',
          timeAgo: '۱۰ روز پیش',
          votes: 87,
          status: SuggestionStatus.reviewing,
          supporters: const [
            Citizen(id: 'c3', fullName: 'حسین محمدی', city: 'خوسف'),
            Citizen(id: 'c1', fullName: 'علی رضایی', city: 'بیرجند'),
          ],
          comments: const [
            SuggestionComment(
              author: 'حسین محمدی',
              text: 'بیشتر باغات ما هنوز غرقابی آبیاری می‌شوند.',
              dateLabel: '۱۴۰۵/۰۶/۰۲',
            ),
          ],
        ),
        Suggestion(
          id: 'SUG-229',
          citizen: citizens[6],
          title: 'راه‌اندازی بازارچه دائمی صنایع دستی و محصولات محلی',
          description:
              'پیشنهاد ایجاد بازارچه دائمی در ورودی شهر برای عرضه مستقیم '
              'صنایع دستی، زرشک، عناب و زعفران استان؛ علاوه بر رونق گردشگری، '
              'اشتغال بانوان روستایی را نیز به همراه دارد.',
          category: 'اقتصادی',
          dateLabel: '۱۴۰۵/۰۵/۲۴',
          timeAgo: '۲ هفته پیش',
          votes: 64,
          status: SuggestionStatus.accepted,
          supporters: const [
            Citizen(id: 'c7', fullName: 'مهدی اکبری', city: 'بیرجند'),
            Citizen(id: 'c4', fullName: 'زهرا کریمی', city: 'درمیان'),
          ],
          comments: const [
            SuggestionComment(
              author: 'زهرا کریمی',
              text: 'امکان عرضه محصولات بانوان روستایی هم فراهم بشه.',
              dateLabel: '۱۴۰۵/۰۵/۲۵',
            ),
          ],
        ),
        Suggestion(
          id: 'SUG-228',
          citizen: citizens[5],
          title: 'افزایش سرویس مدارس روستایی در سربیشه',
          description:
              'در برخی روستاهای سربیشه، دانش‌آموزان برای رسیدن به مدرسه مسیر '
              'طولانی را پیاده طی می‌کنند. پیشنهاد افزایش ناوگان سرویس و '
              'بهبود وضعیت راه‌های روستایی است.',
          category: 'آموزش',
          dateLabel: '۱۴۰۵/۰۵/۱۷',
          timeAgo: '۳ هفته پیش',
          votes: 41,
          status: SuggestionStatus.reviewing,
        ),
        Suggestion(
          id: 'SUG-227',
          citizen: citizens[8],
          title: 'پخش زنده جلسات علنی مجلس از شبکه‌های استانی',
          description:
              'برای افزایش اعتماد عمومی، پیشنهاد می‌شود پخش زنده جلسات مرتبط '
              'با استان (از جمله رأی‌گیری‌ها) از صداوسیمای خراسان جنوبی '
              'انجام شود و خلاصه مصوبات به زبان ساده منتشر گردد.',
          category: 'شفافیت',
          dateLabel: '۱۴۰۵/۰۵/۱۰',
          timeAgo: 'یک ماه پیش',
          votes: 210,
          status: SuggestionStatus.accepted,
          supporters: const [
            Citizen(id: 'c9', fullName: 'امیر قاسمی', city: 'بیرجند'),
            Citizen(id: 'c1', fullName: 'علی رضایی', city: 'بیرجند'),
            Citizen(id: 'c5', fullName: 'رضا ناصری', city: 'بیرجند'),
          ],
          comments: const [
            SuggestionComment(
              author: 'امیر قاسمی',
              text: 'مذاکره با صداوسیما انجام شده، پیگیری‌ها ادامه دارد.',
              dateLabel: '۱۴۰۵/۰۵/۱۸',
            ),
          ],
        ),
        Suggestion(
          id: 'SUG-226',
          citizen: citizens[1],
          title: 'احداث کتابخانه عمومی در شهر قائن',
          description:
              'شهر قائن با وجود جمعیت دانشجویی بالا، کتابخانه عمومی مناسبی '
              'ندارد. پیشنهاد احداث کتابخانه مرکزی با سالن مطالعه شبانه‌روزی '
              'در زمین پیشنهادی شهرداری است.',
          category: 'فرهنگی',
          dateLabel: '۱۴۰۵/۰۴/۲۶',
          timeAgo: '۶ هفته پیش',
          votes: 33,
          status: SuggestionStatus.rejected,
          comments: const [
            SuggestionComment(
              author: 'مریم حسینی',
              text: 'اگر اعتبار باشد، بهترین سرمایه‌گذاری فرهنگی است.',
              dateLabel: '۱۴۰۵/۰۴/۲۷',
            ),
          ],
        ),
        Suggestion(
          id: 'SUG-225',
          citizen: citizens[3],
          title: 'ایستگاه شارژ خودرو برقی در محور بیرجند-قائن',
          description:
              'با توجه به افزایش خودروهای برقی، پیشنهاد ایجاد ایستگاه شارژ در '
              'مسیرهای اصلی بین‌شهری استان، به‌ویژه محور بیرجند-قائن ارائه '
              'می‌شود.',
          category: 'حمل‌ونقل شهری',
          dateLabel: '۱۴۰۵/۰۴/۱۲',
          timeAgo: '۲ ماه پیش',
          votes: 19,
          status: SuggestionStatus.done,
        ),
      ];

  // ---------------------------------------------------------------------------
  // گفتگوها
  // ---------------------------------------------------------------------------
  static List<Conversation> conversations() => [
        Conversation(
          id: 'CH-1',
          citizen: citizens[0],
          lastMessage: 'ممنون از پیگیری؛ منتظر خبر خوب هستیم.',
          timeLabel: '۱۰:۲۴ امروز',
          unread: 2,
          lastMessageFromRep: false,
          lastMessageSeen: false,
          messages: const [
            ChatMessage(
              text: 'سلام آقای دکتر؛ بابت پیگیری پروژه مهرشهر مزاحم شدم.',
              timeLabel: '۰۹:۱۲ امروز',
              fromRep: false,
              isSeen: true,
            ),
            ChatMessage(
              text: 'سلام آقای رضایی عزیز؛ موضوع را در جلسه امروز با شهرداری مطرح کردم.',
              timeLabel: '۰۹:۴۰ امروز',
              fromRep: true,
              isSeen: true,
            ),
            ChatMessage(
              text: 'قرار شد پیمانکار تا پایان هفته به محل برگردد.',
              timeLabel: '۰۹:۴۱ امروز',
              fromRep: true,
              isSeen: true,
            ),
            ChatMessage(
              text: 'ممنون از پیگیری؛ منتظر خبر خوب هستیم.',
              timeLabel: '۱۰:۲۴ امروز',
              fromRep: false,
              isSeen: false,
            ),
          ],
        ),
        Conversation(
          id: 'CH-2',
          citizen: citizens[4],
          lastMessage: 'وضعیت متقاضیان مسکن ملی را پیگیری می‌کنم.',
          timeLabel: 'دیروز',
          unread: 0,
          lastMessageFromRep: true,
          lastMessageSeen: true,
          messages: const [
            ChatMessage(
              text: 'سلام؛ پیگیری وضعیت مسکن ملی به کجا رسید؟',
              timeLabel: 'دیروز، ۱۷:۰۵',
              fromRep: false,
              isSeen: true,
            ),
            ChatMessage(
              text: 'سلام آقای ناصری؛ جلسه با اداره راه و شهرسازی برگزار شد.',
              timeLabel: 'دیروز، ۱۷:۳۰',
              fromRep: true,
              isSeen: true,
            ),
            ChatMessage(
              text: 'وضعیت متقاضیان مسکن ملی را پیگیری می‌کنم.',
              timeLabel: 'دیروز، ۱۷:۳۱',
              fromRep: true,
              isSeen: true,
            ),
          ],
        ),
        Conversation(
          id: 'CH-3',
          citizen: citizens[2],
          lastMessage: 'راستی کارشناس آب هم امروز به روستا می‌آید.',
          timeLabel: 'دیروز',
          unread: 0,
          lastMessageFromRep: true,
          lastMessageSeen: false,
          messages: const [
            ChatMessage(
              text: 'سلام. جواب نامه اداره آب نرسیده؟',
              timeLabel: 'دیروز، ۱۱:۲۰',
              fromRep: false,
              isSeen: true,
            ),
            ChatMessage(
              text: 'سلام آقای محمدی؛ هنوز اعلام نشده، پیگیری می‌کنم.',
              timeLabel: 'دیروز، ۱۱:۴۵',
              fromRep: true,
              isSeen: false,
            ),
            ChatMessage(
              text: 'راستی کارشناس آب هم امروز به روستا می‌آید.',
              timeLabel: 'دیروز، ۱۱:۴۶',
              fromRep: true,
              isSeen: false,
            ),
          ],
        ),
        Conversation(
          id: 'CH-4',
          citizen: citizens[5],
          lastMessage: 'سلام. تشکر از ارسال گزارش.',
          timeLabel: 'دوشنبه',
          unread: 0,
          lastMessageFromRep: false,
          lastMessageSeen: true,
          messages: const [
            ChatMessage(
              text: 'سلام خانم موسوی؛ گزارش تیم سیار سلامت برای سربیشه آماده شد.',
              timeLabel: 'دوشنبه، ۰۹:۰۰',
              fromRep: true,
              isSeen: true,
            ),
            ChatMessage(
              text: 'سلام. تشکر از ارسال گزارش.',
              timeLabel: 'دوشنبه، ۰۹:۳۰',
              fromRep: false,
              isSeen: true,
            ),
          ],
        ),
        Conversation(
          id: 'CH-5',
          citizen: citizens[6],
          lastMessage: 'سلام آقای اکبری؛ فردا ساعت ۱۰ در دفتر منتظر شما هستیم.',
          timeLabel: 'یکشنبه',
          unread: 0,
          lastMessageFromRep: true,
          lastMessageSeen: true,
          messages: const [
            ChatMessage(
              text: 'سلام. برای هماهنگی معرفی‌نامه وقت می‌خواهم.',
              timeLabel: 'یکشنبه، ۱۳:۱۰',
              fromRep: false,
              isSeen: true,
            ),
            ChatMessage(
              text: 'سلام آقای اکبری؛ فردا ساعت ۱۰ در دفتر منتظر شما هستیم.',
              timeLabel: 'یکشنبه، ۱۳:۳۵',
              fromRep: true,
              isSeen: true,
            ),
          ],
        ),
        Conversation(
          id: 'CH-6',
          citizen: citizens[1],
          lastMessage: 'بله، مدارس روستای خضری دشتک اولویت دارند.',
          timeLabel: 'هفته پیش',
          unread: 1,
          lastMessageFromRep: false,
          lastMessageSeen: false,
          messages: const [
            ChatMessage(
              text: 'سلام؛ برای مدارس جدیداً مدارس روستایی قائن هم اقدام می‌شود؟',
              timeLabel: 'هفته پیش',
              fromRep: false,
              isSeen: true,
            ),
            ChatMessage(
              text: 'سلام خانم حسینی؛ در حال جذب اعتبار برای دو مدرسه هستیم.',
              timeLabel: 'هفته پیش',
              fromRep: true,
              isSeen: true,
            ),
            ChatMessage(
              text: 'بله، مدارس روستای خضری دشتک اولویت دارند.',
              timeLabel: 'هفته پیش',
              fromRep: false,
              isSeen: false,
            ),
          ],
        ),
      ];

  // ---------------------------------------------------------------------------
  // فعالیت‌ها
  // ---------------------------------------------------------------------------
  static List<Activity> activities() => [
        Activity(
          id: 'ACT-18',
          category: ActivityCategory.meetings,
          title: 'دیدار مردمی با اهالی محله مهرشهر',
          dateLabel: '۱۴۰۵/۰۶/۱۰',
          timeLabel: 'ساعت ۱۸:۰۰',
          location: 'مسجد جامع مهرشهر، بیرجند',
          description:
              'دیدار چهره‌به‌چهره با اهالی محله و بررسی مشکلات آسفالت معابر، '
              'روشنایی و جمع‌آوری آب‌های سطحی. حدود ۱۲۰ نفر از ساکنان محله '
              'شرکت کردند و ۱۸ درخواست ثبت شد.',
          imageKey: '',
          imageCount: 4,
        ),
        Activity(
          id: 'ACT-17',
          category: ActivityCategory.visits,
          title: 'بازدید از پروژه آبرسانی روستاهای بخش مرکزی درمیان',
          dateLabel: '۱۴۰۵/۰۶/۰۸',
          timeLabel: 'ساعت ۰۹:۰۰',
          location: 'درمیان',
          description:
              'بازدید میدانی از روند اجرای پروژه آبرسانی به ۶ روستای بخش مرکزی '
              'درمیان و نشست با پیمانکار و دهیاران منطقه درباره رفع موانع '
              'تأمین لوله و تجهیزات.',
          imageKey: 'majlis',
          imageCount: 6,
        ),
        Activity(
          id: 'ACT-16',
          category: ActivityCategory.sessions,
          title: 'جلسه کمیسیون عمران درباره طرح‌های راه استان',
          dateLabel: '۱۴۰۵/۰۶/۰۶',
          timeLabel: 'ساعت ۱۰:۳۰',
          location: 'کمیسیون عمران، مجلس شورای اسلامی',
          description:
              'بررسی طرح‌های پیشنهادی راه‌سازی استان خراسان جنوبی و پیگیری '
              'تخصیص اعتبار برای محور بیرجند-قائن در جلسه کمیسیون عمران.',
        ),
        Activity(
          id: 'ACT-15',
          category: ActivityCategory.speeches,
          title: 'سخنرانی در نشست اقتصاد مقاومتی دانشگاه بیرجند',
          dateLabel: '۱۴۰۵/۰۶/۰۲',
          timeLabel: 'ساعت ۱۱:۰۰',
          location: 'تالار علامه فرزان، دانشگاه بیرجند',
          description:
              'سخنرانی با موضوع ظرفیت‌های سرمایه‌گذاری استان و نقش بخش خصوصی '
              'در توسعه جنوب خراسان و پاسخ به پرسش‌های دانشجویان.',
        ),
        Activity(
          id: 'ACT-14',
          category: ActivityCategory.parliamentary,
          title: 'حضور در جلسه علنی و رأی‌گیری درباره بودجه',
          dateLabel: '۱۴۰۵/۰۵/۲۹',
          timeLabel: 'ساعت ۰۸:۰۰',
          location: 'صحن علنی مجلس شورای اسلامی',
          description:
              'حضور و سخنرانی در دفاع از اعتبارات طرح‌های استان در بررسی '
              'بخش‌های عمرانی بودجه. رأی موافق به کلیات.',
          imageKey: 'majlis',
          imageCount: 3,
        ),
        Activity(
          id: 'ACT-13',
          category: ActivityCategory.constituency,
          title: 'پیگیری اختصاص زمین به جوانان شهرک صنعتی',
          dateLabel: '۱۴۰۵/۰۵/۲۲',
          timeLabel: 'ساعت ۱۴:۰۰',
          location: 'شرکت شهرک‌های صنعتی استان',
          description:
              'نشست با مدیرعامل شهرک‌های صنعتی برای تسریع واگذاری زمین به '
              'طرح‌های تولیدی دارای مجوز و رفع موانع زیرساختی.',
        ),
        Activity(
          id: 'ACT-12',
          category: ActivityCategory.meetings,
          title: 'ملاقات مردمی هفتگی دفتر',
          dateLabel: '۱۴۰۵/۰۵/۱۸',
          timeLabel: 'ساعت ۱۰:۰۰',
          location: 'دفتر ارتباط مردمی، بیرجند',
          description:
              'ملاقات چهره‌به‌چهره با ۳۴ نفر از شهروندان؛ عمده موضوعات شامل '
              'مسکن، اشتغال و خدمات درمانی بود.',
          imageCount: 2,
        ),
        Activity(
          id: 'ACT-11',
          category: ActivityCategory.sessions,
          title: 'جلسه شورای اداری خراسان جنوبی',
          dateLabel: '۱۴۰۵/۰۵/۱۲',
          timeLabel: 'ساعت ۰۹:۳۰',
          location: 'استانداری خراسان جنوبی',
          description:
              'بررسی آخرین وضعیت طرح‌های عمرانی نیمه‌تمام استان و هماهنگی '
              'بین‌دستگاهی برای شتاب‌بخشی به پروژه‌های دارای اولویت.',
        ),
        Activity(
          id: 'ACT-10',
          category: ActivityCategory.visits,
          title: 'بازدید از مناطق سیل‌زده بشرویه',
          dateLabel: '۱۴۰۵/۰۵/۰۶',
          timeLabel: 'ساعت ۱۵:۰۰',
          location: 'بشرویه',
          description:
              'بازدید میدانی از خسارت‌های سیل اخیر در روستاهای شهرستان و '
              'پیگیری تخصیص اعتبار برای جبران خسارت واحدهای مسکونی و راه‌های '
              'روستایی.',
          imageKey: '',
          imageCount: 5,
        ),
      ];

  // ---------------------------------------------------------------------------
  // وعده‌ها
  // ---------------------------------------------------------------------------
  static List<Promise> promises() => [
        Promise(
          id: 'PR-4',
          title: 'تکمیل پروژه توسعه شبکه آب روستایی',
          description:
              'تکمیل و بهره‌برداری از شبکه آبرسانی ۱۲ روستای محروم بخش‌های '
              'درمیان و خوسف تا پایان دوره نمایندگی، به‌گونه‌ای که پوشش آب '
              'شرب سالم در این روستاها به ۱۰۰ درصد برسد.',
          category: 'آب و فاضلاب',
          madeDateLabel: '۱۴۰۳/۰۴/۰۵',
          dueDateLabel: '۱۴۰۵/۱۲/۳۰',
          progress: 65,
          status: PromiseStatus.inProgress,
          updates: const [
            ProgressUpdate(
              title: 'آغاز فاز دوم',
              description: 'شبکه داخلی ۴ روستای جدید آغاز شد.',
              dateLabel: '۱۴۰۵/۰۴/۱۵',
              progressAfter: 65,
            ),
            ProgressUpdate(
              title: 'اتمام فاز اول',
              description: 'خط انتقال اصلی ۲۸ کیلومتری تکمیل و آزمایش شد.',
              dateLabel: '۱۴۰۵/۰۲/۱۰',
              progressAfter: 48,
            ),
            ProgressUpdate(
              title: 'شروع عملیات اجرایی',
              description: 'پیمانکار پروژه مشخص و عملیات آغاز شد.',
              dateLabel: '۱۴۰۴/۰۸/۲۰',
              progressAfter: 20,
            ),
          ],
          related: const [
            'بازدید از پروژه آبرسانی روستاهای درمیان',
            'جلسه با شرکت آب منطقه‌ای استان',
          ],
        ),
        Promise(
          id: 'PR-3',
          title: 'تأمین زمین و آغاز ساخت مسکن برای ۸۰۰ خانوار',
          description:
              'پیگیری تأمین زمین و تسهیلات برای ساخت مسکن اقشار کم‌درآمد و '
              'جوانان در شهرستان‌های حوزه انتخابیه تا پایان سال ۱۴۰۵.',
          category: 'مسکن',
          madeDateLabel: '۱۴۰۳/۰۴/۰۵',
          dueDateLabel: '۱۴۰۵/۰۹/۳۰',
          progress: 35,
          status: PromiseStatus.inProgress,
          updates: const [
            ProgressUpdate(
              title: 'تأمین زمین ۲۰ هکتاری',
              description: 'زمین شهرک مسکن ملی در بیرجند تأمین شد.',
              dateLabel: '۱۴۰۵/۰۳/۱۲',
              progressAfter: 35,
            ),
            ProgressUpdate(
              title: 'تفاهم با بانک مسکن',
              description: 'تفاهم‌نامه اولیه تسهیلات امضا شد.',
              dateLabel: '۱۴۰۴/۱۱/۰۵',
              progressAfter: 22,
            ),
          ],
          related: const [
            'نشست با اداره راه و شهرسازی',
            'پیگیری وضعیت متقاضیان مسکن ملی',
          ],
        ),
        Promise(
          id: 'PR-2',
          title: 'راه‌اندازی مرکز تخصصی درمان سرطان در بیرجند',
          description:
              'راه‌اندازی و تجهیز مرکز تخصصی تشخیص و درمان سرطان با مشارکت '
              'وزارت بهداشت و خیرین سلامت، برای کاهش نیاز به سفر بیماران به '
              'مراکز استان‌های دیگر.',
          category: 'سلامت',
          madeDateLabel: '۱۴۰۳/۰۴/۰۵',
          dueDateLabel: '۱۴۰۵/۰۶/۳۰',
          progress: 100,
          status: PromiseStatus.done,
          updates: const [
            ProgressUpdate(
              title: 'افتتاح رسمی مرکز',
              description: 'مرکز با حضور مسئولان وزارت بهداشت افتتاح شد.',
              dateLabel: '۱۴۰۵/۰۵/۲۸',
              progressAfter: 100,
            ),
            ProgressUpdate(
              title: 'تکمیل تجهیزات',
              description: 'دستگاه‌های رادیوتراپی و شیمی‌درمانی نصب شد.',
              dateLabel: '۱۴۰۵/۰۲/۱۵',
              progressAfter: 85,
            ),
          ],
          related: const [
            'جلسه با دانشگاه علوم پزشکی استان',
            'افتتاح مرکز درمان سرطان',
          ],
        ),
        Promise(
          id: 'PR-1',
          title: 'ایجاد ۲ هزار فرصت شغلی در حوزه انتخابیه',
          description:
              'کمک به ایجاد ۲ هزار فرصت شغلی پایدار از طریق حمایت از واحدهای '
              'تولیدی، جذب سرمایه‌گذاری و توسعه صنایع تبدیلی کشاورزی در طول '
              'دوره نمایندگی.',
          category: 'اشتغال',
          madeDateLabel: '۱۴۰۳/۰۴/۰۵',
          dueDateLabel: '۱۴۰۵/۱۲/۳۰',
          progress: 55,
          status: PromiseStatus.inProgress,
          updates: const [
            ProgressUpdate(
              title: 'ثبت ۱۱۰۰ فرصت شغلی',
              description: 'پایش اشتغال واحدهای صنعتی و خدماتی استان.',
              dateLabel: '۱۴۰۵/۰۴/۲۸',
              progressAfter: 55,
            ),
            ProgressUpdate(
              title: 'راه‌اندازی ۳ واحد تولیدی',
              description: 'واحدهای نساجی، فرآوری زرشک و معدنی شروع به کار کردند.',
              dateLabel: '۱۴۰۵/۰۱/۲۰',
              progressAfter: 45,
            ),
          ],
          related: const [
            'نشست اقتصاد مقاومتی دانشگاه بیرجند',
            'پیگیری اختصاص زمین به جوانان شهرک صنعتی',
          ],
        ),
      ];

  // ---------------------------------------------------------------------------
  // اعلان‌ها
  // ---------------------------------------------------------------------------
  static List<AppNotification> notifications() => [
        const AppNotification(
          id: 'N-1',
          category: NotificationCategory.citizens,
          title: 'درخواست جدید ثبت شد',
          body: 'علی رضایی: پیگیری وضعیت پروژه عمرانی خیابان مهرشهر',
          timeLabel: '۳ روز پیش',
          refKind: 'request',
          refId: 'REQ-1042',
        ),
        const AppNotification(
          id: 'N-2',
          category: NotificationCategory.messages,
          title: 'پیام جدید از علی رضایی',
          body: 'ممنون از پیگیری؛ منتظر خبر خوب هستیم.',
          timeLabel: '۱۰:۲۴ امروز',
          refKind: 'conversation',
          refId: 'CH-1',
        ),
        const AppNotification(
          id: 'N-3',
          category: NotificationCategory.citizens,
          title: 'پیشنهاد مردمی جدید',
          body: 'علی رضایی: ایجاد مسیر دوچرخه‌سواری در بلوارهای اصلی شهر',
          timeLabel: '۴ روز پیش',
          refKind: 'suggestion',
          refId: 'SUG-231',
        ),
        const AppNotification(
          id: 'N-4',
          category: NotificationCategory.messages,
          title: 'پیام جدید از حسین محمدی',
          body: 'سلام. جواب نامه اداره آب نرسیده؟',
          timeLabel: 'دیروز',
          refKind: 'conversation',
          refId: 'CH-3',
        ),
        const AppNotification(
          id: 'N-6',
          category: NotificationCategory.citizens,
          title: 'درخواست به پاسخ نیاز دارد',
          body: 'رضا ناصری: اعتراض به وضعیت پروژه مسکن ملی (در حال پیگیری)',
          timeLabel: '۲ روز پیش',
          read: true,
          refKind: 'request',
          refId: 'REQ-1040',
        ),
        const AppNotification(
          id: 'N-7',
          category: NotificationCategory.system,
          title: 'گزارش هفتگی عملکرد',
          body: 'گزارش عملکرد هفتگی حوزه انتخابیه آماده مشاهده است.',
          timeLabel: '۲ روز پیش',
        ),
        const AppNotification(
          id: 'N-8',
          category: NotificationCategory.activities,
          title: 'یادآوری ثبت فعالیت',
          body: 'بازدید هفته گذشته هنوز در گزارش فعالیت‌ها ثبت نشده است.',
          timeLabel: 'دیروز',
          refKind: 'activity',
          refId: 'ACT-17',
        ),
        const AppNotification(
          id: 'N-10',
          category: NotificationCategory.citizens,
          title: 'پیشنهاد پذیرفته شد',
          body: 'راه‌اندازی بازارچه دائمی صنایع دستی — وضعیت: پذیرفته شده',
          timeLabel: '۳ روز پیش',
          read: true,
          refKind: 'suggestion',
          refId: 'SUG-229',
        ),
        const AppNotification(
          id: 'N-11',
          category: NotificationCategory.messages,
          title: 'پیام جدید از مریم حسینی',
          body: 'بله، مدارس روستای خضری دشتک اولویت دارند.',
          timeLabel: 'هفته پیش',
          read: true,
          refKind: 'conversation',
          refId: 'CH-6',
        ),
        const AppNotification(
          id: 'N-12',
          category: NotificationCategory.activities,
          title: 'گزارش پیشرفت وعده',
          body: 'تکمیل پروژه توسعه شبکه آب روستایی به ۶۵٪ رسید.',
          timeLabel: '۲ هفته پیش',
          read: true,
          refKind: 'promise',
          refId: 'PR-4',
        ),
      ];
}
