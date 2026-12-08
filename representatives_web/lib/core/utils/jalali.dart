import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/utils/persian_digits.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';

/// Persian (Jalali) calendar helpers — same usage as the Citizen app.
abstract final class JalaliDates {
  static Future<DateTime?> pick({
    required BuildContext context,
    DateTime? initial,
    DateTime? first,
    DateTime? last,
    String helpText = 'انتخاب تاریخ',
  }) async {
    final now = DateTime.now();
    final picked = await showPersianDatePicker(
      context: context,
      initialDate: Jalali.fromDateTime(initial ?? now),
      firstDate: Jalali.fromDateTime(first ?? DateTime(2020, 3, 21)),
      lastDate: Jalali.fromDateTime(last ?? DateTime(now.year + 2, 3, 20)),
      helpText: helpText,
    );
    return picked?.toDateTime();
  }

  /// e.g. «۱۴۰۵/۰۶/۱۲»
  static String formatDate(DateTime gregorian) {
    final jalali = Jalali.fromDateTime(gregorian);
    final month = jalali.month.toString().padLeft(2, '0');
    final day = jalali.day.toString().padLeft(2, '0');
    return toPersianDigits('${jalali.year}/$month/$day');
  }

  /// e.g. «۱۴:۳۰»
  static String formatTime(DateTime gregorian) {
    final hour = gregorian.hour.toString().padLeft(2, '0');
    final minute = gregorian.minute.toString().padLeft(2, '0');
    return toPersianDigits('$hour:$minute');
  }

  /// e.g. «۱۴۰۵/۰۶/۱۲، ۱۴:۳۰»
  static String formatDateTime(DateTime gregorian) {
    return '${formatDate(gregorian)}، ${formatTime(gregorian)}';
  }

  /// Current Persian date label for user-generated mock events.
  static String nowLabel() => formatDateTime(DateTime.now());
}
