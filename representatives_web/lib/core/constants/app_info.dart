import 'package:parlink_representatives_web/core/utils/persian_digits.dart';

/// Product identity — keep in sync with `pubspec.yaml` → `version`.
abstract final class AppInfo {
  static const String appNameFa = 'پارلینک نمایندگان';
  static const String brandNameFa = 'پارلینک';
  static const String version = '0.1.0';
  static const String buildNumber = '1';
  static const String taglineFa = 'ارتباط مستقیم‌تر با مردم، تصمیم‌گیری آگاهانه‌تر';

  static String get versionLabelFa =>
      'نسخه ${toPersianDigits(version)} (${toPersianDigits(buildNumber)})';
}
