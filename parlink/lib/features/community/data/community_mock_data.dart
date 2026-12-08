import 'package:parlink/features/community/domain/community_models.dart';

/// داده نمایشی «پیشنهادهای مردمی» — منعکس‌کننده‌ی نمونه‌های دمو در هر دو اپ
/// Citizen و Representatives تا سناریوی «حمایت مردمی» یکدست دیده شود.
abstract final class CommunityMockData {
  static List<CommunitySuggestion> suggestions() => const [
        CommunitySuggestion(
          id: 'COM-101',
          title: 'توسعه حمل‌ونقل عمومی در شهر',
          description:
              'با توجه به افزایش ترافیک شهری، پیشنهاد می‌شود ناوگان اتوبوس‌رانی '
              'توسعه یابد، خطوط بی‌آرتی در مسیرهای پرتردد ایجاد شود و ایستگاه‌های '
              'موجود برای دسترسی افراد دارای معلولیت مناسب‌سازی شوند. اجرای این '
              'طرح ضمن کاهش آلودگی هوا، هزینه جابه‌جایی شهروندان را نیز کم می‌کند.',
          category: 'حمل‌ونقل شهری',
          authorName: 'علی رضایی',
          authorCity: 'بیرجند',
          dateLabel: '۱۴۰۵/۰۶/۰۳',
          timeAgo: 'یک هفته پیش',
          supportCount: 124,
          statusLabel: 'در حال بررسی',
          supporters: [
            CommunitySupporter(fullName: 'علی رضایی', city: 'بیرجند'),
            CommunitySupporter(fullName: 'مریم کریمی', city: 'بیرجند'),
            CommunitySupporter(fullName: 'رضا ناصری', city: 'بیرجند'),
            CommunitySupporter(fullName: 'فاطمه موسوی', city: 'سربیشه'),
            CommunitySupporter(fullName: 'حسین محمدی', city: 'خوسف'),
            CommunitySupporter(fullName: 'زهرا احمدی', city: 'سربیشه'),
          ],
          comments: [
            CommunityComment(
              author: 'رضا ناصری',
              text: 'کاش مسیر مرکز شهر هم به خطوط جدید اضافه شود.',
              dateLabel: '۱۴۰۵/۰۶/۰۴',
            ),
            CommunityComment(
              author: 'مریم کریمی',
              text: 'در شهرهای دیگر این کار جواب داده؛ امیدوارم پیگیری شود.',
              dateLabel: '۱۴۰۵/۰۶/۰۵',
            ),
          ],
        ),
        CommunitySuggestion(
          id: 'COM-102',
          title: 'بهبود وضعیت پارک‌های شهری',
          description:
              'پیشنهاد بازسازی و نگهداری مستمر پارک‌های محله‌ای، افزایش فضای سبز، '
              'نصب وسایل ورزشی سالم و روشنایی مناسب معابر داخل پارک‌هاست تا '
              'خانواده‌ها بتوانند با اطمینان بیشتری از این فضاها استفاده کنند.',
          category: 'فضای سبز و شهری',
          authorName: 'مریم کریمی',
          authorCity: 'بیرجند',
          dateLabel: '۱۴۰۵/۰۵/۲۸',
          timeAgo: 'دو هفته پیش',
          supportCount: 68,
          statusLabel: 'در حال بررسی',
          supporters: [
            CommunitySupporter(fullName: 'مریم کریمی', city: 'بیرجند'),
            CommunitySupporter(fullName: 'علی رضایی', city: 'بیرجند'),
            CommunitySupporter(fullName: 'مهدی اکبری', city: 'بیرجند'),
            CommunitySupporter(fullName: 'سمیه شریفی', city: 'قائن'),
          ],
          comments: [
            CommunityComment(
              author: 'سمیه شریفی',
              text: 'پارک محله ما چند ماه است که روشنایی ندارد.',
              dateLabel: '۱۴۰۵/۰۵/۲۹',
            ),
          ],
        ),
        CommunitySuggestion(
          id: 'COM-103',
          title: 'توسعه کتابخانه‌های عمومی',
          description:
              'با توجه به جمعیت دانشجویی استان، پیشنهاد احداث کتابخانه مرکزی '
              'با سالن مطالعه شبانه‌روزی و افزایش منابع تخصصی در کتابخانه‌های '
              'موجود شهرستان‌ها ارائه می‌شود.',
          category: 'فرهنگی و آموزشی',
          authorName: 'حسین محمدی',
          authorCity: 'قائن',
          dateLabel: '۱۴۰۵/۰۵/۱۹',
          timeAgo: 'سه هفته پیش',
          supportCount: 23,
          statusLabel: 'جدید',
          supporters: [
            CommunitySupporter(fullName: 'حسین محمدی', city: 'قائن'),
            CommunitySupporter(fullName: 'زهرا احمدی', city: 'سربیشه'),
            CommunitySupporter(fullName: 'رضا ناصری', city: 'بیرجند'),
          ],
        ),
        CommunitySuggestion(
          id: 'COM-104',
          title: 'افزایش بودجه مدارس مناطق کم‌برخوردار',
          description:
              'پیشنهاد اختصاص اعتبار ویژه برای تجهیز مدارس مناطق کم‌برخوردار، '
              'تعمیر ساختمان‌های فرسوده و تأمین معلم برای کلاس‌های چندپایه '
              'روستایی است تا عدالت آموزشی در استان تقویت شود.',
          category: 'آموزش',
          authorName: 'زهرا احمدی',
          authorCity: 'سربیشه',
          dateLabel: '۱۴۰۵/۰۵/۰۸',
          timeAgo: 'یک ماه پیش',
          supportCount: 9,
          statusLabel: 'جدید',
          supporters: [
            CommunitySupporter(fullName: 'زهرا احمدی', city: 'سربیشه'),
            CommunitySupporter(fullName: 'علی رضایی', city: 'بیرجند'),
          ],
          comments: [
            CommunityComment(
              author: 'علی رضایی',
              text: 'مدرسه روستای ما هنوز بخاری نفتی دارد؛ واقعاً لازم است.',
              dateLabel: '۱۴۰۵/۰۵/۱۰',
            ),
          ],
        ),
        CommunitySuggestion(
          id: 'COM-105',
          title: 'ساماندهی پیاده‌روها برای تردد ایمن',
          description:
              'در بسیاری از خیابان‌های اصلی، پیاده‌روها ناهموار و بدون شیب '
              'ورود برای ویلچر هستند. پیشنهاد اصلاح تدریجی پیاده‌روها و نصب '
              'علائم مناسب ارائه می‌شود.',
          category: 'شهرسازی',
          authorName: 'رضا ناصری',
          authorCity: 'بیرجند',
          dateLabel: '۱۴۰۵/۰۴/۲۵',
          timeAgo: 'یک ماه پیش',
          supportCount: 4,
          statusLabel: 'جدید',
        ),
        CommunitySuggestion(
          id: 'COM-106',
          title: 'افزایش ساعات کاری ادارات در تابستان',
          description:
              'برای رعایت حال شهروندان شاغل، پیشنهاد تغییر ساعت کاری برخی '
              'خدمات اداری به صبح و عصر در فصل گرم ارائه می‌شود.',
          category: 'خدمات عمومی',
          authorName: 'فاطمه موسوی',
          authorCity: 'سربیشه',
          dateLabel: '۱۴۰۵/۰۴/۰۲',
          timeAgo: 'دو ماه پیش',
          supportCount: 2,
          statusLabel: 'رد شده',
        ),
      ];
}
