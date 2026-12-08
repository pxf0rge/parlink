import 'package:flutter/material.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';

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
      initialDate: Jalali.fromDateTime(initial ?? DateTime(now.year - 25, now.month, now.day)),
      firstDate: Jalali.fromDateTime(first ?? DateTime(1921, 3, 21)),
      lastDate: Jalali.fromDateTime(last ?? now),
      helpText: helpText,
    );
    return picked?.toDateTime();
  }

  static String format(DateTime gregorian) {
    final jalali = Jalali.fromDateTime(gregorian);
    final month = jalali.month.toString().padLeft(2, '0');
    final day = jalali.day.toString().padLeft(2, '0');
    return toPersianDigits('${jalali.year}/$month/$day');
  }

  static String toApiDate(DateTime gregorian) {
    final year = gregorian.year.toString().padLeft(4, '0');
    final month = gregorian.month.toString().padLeft(2, '0');
    final day = gregorian.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
