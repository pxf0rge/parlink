import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:parlink_representatives/core/api/api_config.dart';

class ProvinceItem {
  final int id;
  final String name;

  const ProvinceItem({required this.id, required this.name});

  factory ProvinceItem.fromJson(Map<String, dynamic> j) {
    return ProvinceItem(
      id: (j['id'] as num?)?.toInt() ?? 0,
      name: (j['name'] ?? '').toString().trim(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProvinceItem && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => name;
}

class CityItem {
  final int id;
  final String name;
  final int provinceId;
  final String province;

  const CityItem({
    required this.id,
    required this.name,
    required this.provinceId,
    required this.province,
  });

  factory CityItem.fromJson(Map<String, dynamic> j) {
    return CityItem(
      id: (j['id'] as num?)?.toInt() ?? 0,
      name: (j['name'] ?? '').toString().trim(),
      provinceId: (j['provinceId'] as num?)?.toInt() ?? 0,
      province: (j['province'] ?? '').toString().trim(),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CityItem &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          provinceId == other.provinceId;

  @override
  int get hashCode => Object.hash(name, provinceId);

  @override
  String toString() => name;
}

abstract final class LocationsApi {
  static const Duration _timeout = Duration(seconds: 4);

  static Future<List<ProvinceItem>> fetchProvinces() async {
    if (!ApiConfig.inTest) {
      try {
        final uri = Uri.parse('${ApiConfig.baseUrl}/api/provinces');
        final res = await http
            .get(uri, headers: {'Accept': 'application/json; charset=utf-8'})
            .timeout(_timeout);
        if (res.statusCode == 200) {
          final decoded =
              jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
          final list = decoded['provinces'] as List<dynamic>? ?? const [];
          final items = list
              .whereType<Map<String, dynamic>>()
              .map(ProvinceItem.fromJson)
              .where((p) => p.name.isNotEmpty)
              .toList();
          if (items.isNotEmpty) return items;
        }
      } catch (_) {}
    }
    return fallbackProvinces;
  }

  static Future<List<CityItem>> fetchCities(ProvinceItem province) async {
    if (!ApiConfig.inTest) {
      try {
        final uri = Uri.parse(
          '${ApiConfig.baseUrl}/api/cities?provinceId=${province.id}',
        );
        final res = await http
            .get(uri, headers: {'Accept': 'application/json; charset=utf-8'})
            .timeout(_timeout);
        if (res.statusCode == 200) {
          final decoded =
              jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
          final list = decoded['cities'] as List<dynamic>? ?? const [];
          final items = list
              .whereType<Map<String, dynamic>>()
              .map(CityItem.fromJson)
              .where((c) => c.name.isNotEmpty)
              .toList();
          if (items.isNotEmpty) return items;
        }
      } catch (_) {}
    }
    return getFallbackCities(province);
  }

  static const List<ProvinceItem> fallbackProvinces = [
    ProvinceItem(id: 103, name: 'آذربایجان شرقی'),
    ProvinceItem(id: 104, name: 'آذربایجان غربی'),
    ProvinceItem(id: 124, name: 'اردبیل'),
    ProvinceItem(id: 110, name: 'اصفهان'),
    ProvinceItem(id: 130, name: 'البرز'),
    ProvinceItem(id: 116, name: 'ایلام'),
    ProvinceItem(id: 118, name: 'بوشهر'),
    ProvinceItem(id: 123, name: 'تهران'),
    ProvinceItem(id: 114, name: 'چهارمحال و بختیاری'),
    ProvinceItem(id: 129, name: 'خراسان جنوبی'),
    ProvinceItem(id: 109, name: 'خراسان رضوی'),
    ProvinceItem(id: 128, name: 'خراسان شمالی'),
    ProvinceItem(id: 106, name: 'خوزستان'),
    ProvinceItem(id: 119, name: 'زنجان'),
    ProvinceItem(id: 120, name: 'سمنان'),
    ProvinceItem(id: 111, name: 'سیستان و بلوچستان'),
    ProvinceItem(id: 107, name: 'فارس'),
    ProvinceItem(id: 126, name: 'قزوین'),
    ProvinceItem(id: 125, name: 'قم'),
    ProvinceItem(id: 112, name: 'کردستان'),
    ProvinceItem(id: 108, name: 'کرمان'),
    ProvinceItem(id: 105, name: 'کرمانشاه'),
    ProvinceItem(id: 117, name: 'کهگیلویه و بویراحمد'),
    ProvinceItem(id: 127, name: 'گلستان'),
    ProvinceItem(id: 101, name: 'گیلان'),
    ProvinceItem(id: 115, name: 'لرستان'),
    ProvinceItem(id: 102, name: 'مازندران'),
    ProvinceItem(id: 100, name: 'مرکزی'),
    ProvinceItem(id: 122, name: 'هرمزگان'),
    ProvinceItem(id: 113, name: 'همدان'),
    ProvinceItem(id: 121, name: 'یزد'),
  ];

  static List<CityItem> getFallbackCities(ProvinceItem province) {
    final cityNames = _fallbackMap[province.name] ?? _fallbackMap[province.id.toString()] ?? ['مرکز استان'];
    var idx = 1;
    return cityNames.map((cityName) {
      return CityItem(
        id: province.id * 1000 + (idx++),
        name: cityName,
        provinceId: province.id,
        province: province.name,
      );
    }).toList();
  }

  static const Map<String, List<String>> _fallbackMap = {
    'آذربایجان شرقی': ['تبریز', 'مراغه', 'مرند', 'میانه', 'اهر', 'بناب', 'سراب', 'آذرشهر', 'هادیشهر', 'عجب‌شیر', 'شبستر'],
    'آذربایجان غربی': ['ارومیه', 'خوی', 'بوکان', 'مهاباد', 'میاندوآب', 'سلماس', 'پیرانشهر', 'نقده', 'تکاب', 'ماکو', 'سردشت'],
    'اردبیل': ['اردبیل', 'پارس‌آباد', 'مشگین‌شهر', 'خلخال', 'گرمی', 'بیله‌سوار', 'نمین', 'سرعین'],
    'اصفهان': ['اصفهان', 'کاشان', 'خمینی‌شهر', 'نجف‌آباد', 'شاهین‌شهر', 'شهرضا', 'فولادشهر', 'لنجان', 'فلاورجان', 'مبارکه', 'گلپایگان', 'نایین'],
    'البرز': ['کرج', 'فردیس', 'کمال‌شهر', 'نظرآباد', 'محمدشهر', 'هشتگرد', 'ماهدشت', 'مشکین‌دشت', 'اشتهارد', 'چهارباغ', 'طالقان'],
    'ایلام': ['ایلام', 'دهلران', 'ایوان', 'آبدانان', 'دره‌شهر', 'مهران', 'سرابله', 'ارکواز', 'بدره'],
    'بوشهر': ['بوشهر', 'برازجان', 'بندر گناوه', 'بندر کنگان', 'خورموج', 'بندر دیلم', 'عسلویه', 'جم', 'بندر دیر', 'چغادک'],
    'تهران': ['تهران', 'اسلامشهر', 'شهریار', 'قدس', 'ملارد', 'صالحیه', 'پاکدشت', 'قرچک', 'ورامین', 'گلستان', 'ری', 'اندیشه', 'رباط‌کریم', 'پردیس', 'باقرشهر', 'دماوند', 'پیشوا', 'فیروزکوه'],
    'چهارمحال و بختیاری': ['شهرکرد', 'بروجن', 'لردگان', 'فرخ‌شهر', 'فارسان', 'هفشجان', 'جونقان', 'سامان', 'بن'],
    'خراسان جنوبی': ['بیرجند', 'قائن', 'طبس', 'فردوس', 'نهبندان', 'سرایان', 'بشرویه', 'اسدیه', 'سربیشه'],
    'خراسان رضوی': ['مشهد', 'نیشابور', 'سبزوار', 'تربت حیدریه', 'کاشمر', 'قوچان', 'تربت جام', 'تایباد', 'چناران', 'سرخس', 'گناباد', 'فریمان', 'گلبهار', 'خواف'],
    'خراسان شمالی': ['بجنورد', 'شیروان', 'اسفراین', 'آشخانه', 'جاجرم', 'گرمه', 'فاروج', 'راز'],
    'خوزستان': ['اهواز', 'دزفول', 'آبادان', 'بندر ماهشهر', 'خرمشهر', 'اندیمشک', 'ایذه', 'شوشتر', 'بهبهان', 'رامهرمز', 'شوش', 'مسجدسلیمان', 'بندر امام خمینی', 'شادگان', 'امیدیه'],
    'زنجان': ['زنجان', 'ابهر', 'خرمدره', 'قیدار', 'هیدج', 'صائین‌قلعه', 'آب‌بر', 'سلطانیه'],
    'سمنان': ['سمنان', 'شاهرود', 'دامغان', 'گرمسار', 'مهدی‌شهر', 'ایوانکی', 'سرخه', 'شهمیرزاد', 'بسطام'],
    'سیستان و بلوچستان': ['زاهدان', 'زابل', 'ایرانشهر', 'چابهار', 'سراوان', 'خاش', 'کنارک', 'نیک‌شهر', 'پیشین', 'سوران'],
    'فارس': ['شیراز', 'مرودشت', 'جهرم', 'فسا', 'کازرون', 'صدرا', 'لار', 'داراب', 'فیروزآباد', 'آباده', 'لامرد', 'نی‌ریز', 'اقلید', 'استهبان'],
    'قزوین': ['قزوین', 'الوند', 'محمدیه', 'تاکستان', 'آبیک', 'بویین‌زهرا', 'اقبالیه', 'محمودآباد نمونه', 'شریفیه'],
    'قم': ['قم', 'قنوات', 'جعفریه', 'کهک', 'دستجرد', 'سلفچگان'],
    'کردستان': ['سنندج', 'سقز', 'مریوان', 'بانه', 'قروه', 'کامیاران', 'بیجار', 'دیواندره', 'دهگلان', 'کانی‌سور'],
    'کرمان': ['کرمان', 'سیرجان', 'رفسنجان', 'جیرفت', 'بم', 'زرند', 'کهنوج', 'شهربابک', 'بافت', 'بردسیر', 'بروات', 'راور'],
    'کرمانشاه': ['کرمانشاه', 'اسلام‌آباد غرب', 'کنگاور', 'جوانرود', 'سنقر', 'هرسین', 'صحنه', 'پاوه', 'گیلانغرب', 'روانسر', 'قصرشیرین'],
    'کهگیلویه و بویراحمد': ['یاسوج', 'دوگنبدان', 'دهدشت', 'سی‌سخت', 'چرام', 'لنده', 'بهمئی', 'باشت'],
    'گلستان': ['گرگان', 'گنبد کاووس', 'علی‌آباد کتول', 'بندر ترکمن', 'آق‌قلا', 'کلاله', 'آزادشهر', 'مینودشت', 'کردکوی', 'گمیشان'],
    'گیلان': ['رشت', 'بندر انزلی', 'لاهیجان', 'لنگرود', 'تالش', 'آستارا', 'صومعه‌سرا', 'فومن', 'رودسر', 'آستانه اشرفیه', 'رودبار', 'ماسال'],
    'لرستان': ['خرم‌آباد', 'بروجرد', 'دورود', 'کوهدشت', 'الیگودرز', 'نورآباد', 'پلدختر', 'ازنا', 'الشتر', 'سراب دوره'],
    'مازندران': ['ساری', 'بابل', 'آمل', 'قائم‌شهر', 'بهشهر', 'بابلسر', 'چالوس', 'تنکابن', 'نوشهر', 'نکا', 'رامسر', 'محمودآباد', 'نور', 'فریدونکنار'],
    'مرکزی': ['اراک', 'ساوه', 'خمین', 'محلات', 'دلیجان', 'شازند', 'مامونیه', 'تفرش', 'آشتیان', 'کمیجان', 'فرمهین'],
    'هرمزگان': ['بندرعباس', 'میناب', 'قشم', 'کیش', 'بندر لنگه', 'حاجی‌آباد', 'دهبارز', 'بستک', 'بندر خمیر', 'پارسیان', 'جاسک'],
    'همدان': ['همدان', 'ملایر', 'نهاوند', 'اسدآباد', 'تویسرکان', 'بهار', 'کبودرآهنگ', 'رزن', 'لالجین', 'فامنین'],
    'یزد': ['یزد', 'میبد', 'اردکان', 'بافق', 'مهریز', 'ابرکوه', 'تفت', 'اشکذر', 'هرات', 'مروست'],
  };
}
