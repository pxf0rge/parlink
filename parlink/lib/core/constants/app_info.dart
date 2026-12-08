import 'package:parlink/core/utils/persian_digits.dart';

/// Keep in sync with `pubspec.yaml` → `version: x.y.z+build`.
abstract final class AppInfo {
  static const String appNameFa = 'پارلینک';
  static const String version = '1.0.0';
  static const String buildNumber = '1';
  static const String taglineFa = 'ساخته‌شده برای مشارکت مدنی';

  static String get versionLabelFa =>
      'نسخه ${toPersianDigits(version)} (${toPersianDigits(buildNumber)})';
}
