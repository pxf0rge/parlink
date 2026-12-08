import 'package:parlink/features/media/domain/media_models.dart';

/// داده نمایشی بخش رسانه — رسانه‌های تأییدشده و محتوای آن‌ها.
abstract final class MediaMockData {
  static List<MediaOrganization> verifiedMedia() => const [
        MediaOrganization(
          id: 'media-1',
          name: 'پایگاه خبری شهر فردا',
          type: MediaType.webNews,
          province: 'خراسان جنوبی',
          city: 'بیرجند',
          managerName: 'علی توکلی',
          licenseNumber: '۸۴۵۱۲',
          licenseIssuer: 'هیئت نظارت بر مطبوعات',
          licenseExpiryLabel: '۱۴۰۶/۰۹/۰۱',
          description:
              'پایگاه خبری محلی فعال در حوزه شهری، عمرانی و اجتماعی استان '
              'خراسان جنوبی؛ پوشش مستمر طرح‌های توسعه شهری و پیگیری مطالبات مردمی.',
          logoColorIndex: 1,
          verified: true,
          postsCount: 2,
        ),
        MediaOrganization(
          id: 'media-2',
          name: 'روزنامه امید خراسان جنوبی',
          type: MediaType.newspaper,
          province: 'خراسان جنوبی',
          city: 'بیرجند',
          managerName: 'سارا محمدی',
          licenseNumber: '۱۹۴۵۶',
          licenseIssuer: 'وزارت فرهنگ و ارشاد اسلامی',
          licenseExpiryLabel: '۱۴۰۷/۰۲/۱۵',
          description:
              'روزنامه محلی با رویکرد اجتماعی-اقتصادی؛ گزارش‌های میدانی از '
              'وضعیت آموزش، بهداشت و معیشت مردم استان.',
          logoColorIndex: 3,
          verified: true,
          postsCount: 2,
        ),
      ];

  static List<MediaPost> posts() => const [
        MediaPost(
          id: 'post-1',
          mediaId: 'media-1',
          mediaName: 'پایگاه خبری شهر فردا',
          body:
              'گزارش میدانی از وضعیت پروژه راه‌سازی منطقه: پیشرفت فیزیکی به '
              '۷۵٪ رسیده و طبق اعلام پیمانکار، بخش اصلی مسیر تا پایان پاییز '
              'آماده بهره‌برداری خواهد بود. ناظران محلی اما نسبت به کیفیت '
              'آسفالت در برخی مقاطع ابراز نگرانی کرده‌اند.',
          dateLabel: '۱۴۰۵/۰۶/۱۰',
          city: 'بیرجند',
          likes: 87,
        ),
        MediaPost(
          id: 'post-2',
          mediaId: 'media-2',
          mediaName: 'روزنامه امید خراسان جنوبی',
          body:
              'بازسازی ۱۲ مدرسه فرسوده در شهرستان‌های سربیشه و درمیان به پایان '
              'رسید؛ با این حساب ۳۸۰ دانش‌آموز از ابتدای سال تحصیلی در کلاس‌های '
              'استاندارد درس می‌خوانند.',
          dateLabel: '۱۴۰۵/۰۶/۰۸',
          city: 'سربیشه',
          likes: 64,
        ),
        MediaPost(
          id: 'post-3',
          mediaId: 'media-1',
          mediaName: 'پایگاه خبری شهر فردا',
          body:
              'پیگیری اعتبارات آبیاری نوین در باغات عناب: جلسه مشترک نماینده '
              'استان با سازمان جهاد کشاورزی برگزار شد و مقرر گردید سهم آورده '
              'کشاورزان کاهش یابد.',
          dateLabel: '۱۴۰۵/۰۶/۰۵',
          city: 'خوسف',
          likes: 41,
        ),
        MediaPost(
          id: 'post-4',
          mediaId: 'media-2',
          mediaName: 'روزنامه امید خراسان جنوبی',
          body:
              'گزارش تصویری: استقبال شهروندان از نمایشگاه صنایع دستی و محصولات '
              'محلی در مرکز شهر؛ غرفه‌داران خواستار دائمی شدن بازارچه شدند.',
          dateLabel: '۱۴۰۵/۰۶/۰۱',
          city: 'بیرجند',
          likes: 28,
        ),
      ];
}
