/// ابزارهای عمومی — ارقام فارسی، تاریخ شمسی و کمک‌های کوچک.
library;

const String _persianDigits = '۰۱۲۳۴۵۶۷۸۹';
const String _arabicDigits = '٠١٢٣٤٥٦٧٨٩';

String toPersianDigits(String value) {
  var out = value;
  for (var i = 0; i < 10; i++) {
    out = out.replaceAll('$i', _persianDigits[i]);
  }
  return out;
}

String toPersianNumber(int value) => toPersianDigits('$value');

/// تبدیل ارقام فارسی/عربی به انگلیسی (برای ورودی عددی).
int parsePersianInt(String raw) {
  var normalized = raw.trim();
  for (var i = 0; i < 10; i++) {
    normalized = normalized.replaceAll(_persianDigits[i], '$i');
    normalized = normalized.replaceAll(_arabicDigits[i], '$i');
  }
  return int.tryParse(normalized.replaceAll(RegExp(r'[^\d-]'), '')) ?? 0;
}

String asString(Object? value, [String fallback = '']) =>
    value?.toString() ?? fallback;

/// تبدیل تاریخ میلادی به شمسی (الگوریتم استاندارد) و قالب «۱۴۰۵/۰۶/۱۸».
String jalaliDate(DateTime date) {
  const gDm = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
  var gy = date.year;
  final gm = date.month;
  final gd = date.day;

  var jy = 0;
  if (gy > 1600) {
    jy = 979;
    gy -= 1600;
  } else {
    gy -= 621;
  }
  final gy2 = gm > 2 ? gy + 1 : gy;
  var days = (365 * gy) +
      ((gy2 + 3) ~/ 4) -
      ((gy2 + 99) ~/ 100) +
      ((gy2 + 399) ~/ 400) -
      80 +
      gd +
      gDm[gm - 1];

  jy += 33 * (days ~/ 12053);
  days %= 12053;
  jy += 4 * (days ~/ 1461);
  days %= 1461;
  if (days > 365) {
    jy += (days - 1) ~/ 365;
    days = (days - 1) % 365;
  }
  final jm = days < 186 ? 1 + days ~/ 31 : 7 + (days - 186) ~/ 30;
  final jd = 1 + (days < 186 ? days % 31 : (days - 186) % 30);

  return '${toPersianNumber(jy)}/${toPersianDigits('$jm'.padLeft(2, '0'))}/${toPersianDigits('$jd'.padLeft(2, '0'))}';
}

/// تاریخ شمسی از رشته خام سرور (created_at و…).
String formatServerDate(Object? raw) {
  final parsed = DateTime.tryParse(
    asString(raw).replaceFirst(' ', 'T'),
  );
  return parsed == null ? '—' : jalaliDate(parsed);
}

String timeAgo(DateTime date) {
  final diff = DateTime.now().difference(date);
  if (diff.inMinutes < 60) return 'چند لحظه پیش';
  if (diff.inHours < 24) return '${toPersianNumber(diff.inHours)} ساعت پیش';
  if (diff.inDays < 30) return '${toPersianNumber(diff.inDays)} روز پیش';
  if (diff.inDays < 365) return '${toPersianNumber(diff.inDays ~/ 30)} ماه پیش';
  return '${toPersianNumber(diff.inDays ~/ 365)} سال پیش';
}

DateTime? parseServerDate(Object? raw) =>
    DateTime.tryParse(asString(raw).replaceFirst(' ', 'T'));

/// نام روز هفته به فارسی
String persianWeekdayName(int weekday) {
  return switch (weekday) {
    DateTime.saturday => 'شنبه',
    DateTime.sunday => 'یکشنبه',
    DateTime.monday => 'دوشنبه',
    DateTime.tuesday => 'سه‌شنبه',
    DateTime.wednesday => 'چهارشنبه',
    DateTime.thursday => 'پنجشنبه',
    DateTime.friday => 'جمعه',
    _ => '',
  };
}

/// نام ماه شمسی به فارسی
String persianMonthName(int month) {
  const months = [
    'فروردین', 'اردیبهشت', 'خرداد',
    'تیر', 'مرداد', 'شهریور',
    'مهر', 'آبان', 'آذر',
    'دی', 'بهمن', 'اسفند'
  ];
  if (month >= 1 && month <= 12) {
    return months[month - 1];
  }
  return '';
}

/// تبدیل میلادی به اجزای جلالی (سال، ماه، روز)
(int year, int month, int day) toJalaliParts(DateTime date) {
  const gDm = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
  var gy = date.year;
  final gm = date.month;
  final gd = date.day;

  var jy = 0;
  if (gy > 1600) {
    jy = 979;
    gy -= 1600;
  } else {
    gy -= 621;
  }
  final gy2 = gm > 2 ? gy + 1 : gy;
  var days = (365 * gy) +
      ((gy2 + 3) ~/ 4) -
      ((gy2 + 99) ~/ 100) +
      ((gy2 + 399) ~/ 400) -
      80 +
      gd +
      gDm[gm - 1];

  jy += 33 * (days ~/ 12053);
  days %= 12053;
  jy += 4 * (days ~/ 1461);
  days %= 1461;
  if (days > 365) {
    jy += (days - 1) ~/ 365;
    days = (days - 1) % 365;
  }
  final jm = days < 186 ? 1 + days ~/ 31 : 7 + (days - 186) ~/ 30;
  final jd = 1 + (days < 186 ? days % 31 : (days - 186) % 30);
  return (jy, jm, jd);
}

/// قالب کامل روز شمسی: «چهارشنبه، ۳۰ مهر ۱۴۰۵»
String formatJalaliDayLabel(DateTime date) {
  final (jy, jm, jd) = toJalaliParts(date);
  final wName = persianWeekdayName(date.weekday);
  final mName = persianMonthName(jm);
  return '$wName، ${toPersianDigits('$jd')} $mName ${toPersianDigits('$jy')}';
}