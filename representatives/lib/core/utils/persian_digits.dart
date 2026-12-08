String toPersianDigits(String value) {
  const persian = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  return value.split('').map((char) {
    final digit = int.tryParse(char);
    return digit == null ? char : persian[digit];
  }).join();
}

String toPersianNumber(int value) => toPersianDigits(value.toString());

/// شماره تلفن یا متن دارای ارقام را جهت جلوگیری از معکوس شدن در متون راست‌به‌چپ با کاراکترهای ایزوله LTR احاطه می‌کند.
String toPersianPhone(String phone) {
  if (phone.isEmpty) return '';
  return '\u202A${toPersianDigits(phone)}\u202C';
}

class PersianDigits {
  static String toPersian(dynamic val) {
    if (val == null) return '';
    return toPersianDigits(val.toString());
  }

  static String toPersianPhone(dynamic val) {
    if (val == null) return '';
    return toPersianPhone(val.toString());
  }
}

String toEnglishDigits(String value) {
  const persian = '۰۱۲۳۴۵۶۷۸۹';
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  final buffer = StringBuffer();
  for (final rune in value.runes) {
    final ch = String.fromCharCode(rune);
    final p = persian.indexOf(ch);
    if (p >= 0) {
      buffer.write('$p');
      continue;
    }
    final a = arabic.indexOf(ch);
    if (a >= 0) {
      buffer.write('$a');
      continue;
    }
    buffer.write(ch);
  }
  return buffer.toString();
}
