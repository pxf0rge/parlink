String toPersianDigits(String value) {
  const persian = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  return value.split('').map((char) {
    final digit = int.tryParse(char);
    return digit == null ? char : persian[digit];
  }).join();
}

String toPersianNumber(int value) => toPersianDigits(value.toString());

class PersianDigits {
  static String toPersian(dynamic val) {
    if (val == null) return '';
    return toPersianDigits(val.toString());
  }
}
