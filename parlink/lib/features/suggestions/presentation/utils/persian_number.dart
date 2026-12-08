String toPersianNumber(int value) {
  const persianDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
  return value.toString().split('').map((char) {
    final number = int.tryParse(char);
    return number == null ? char : persianDigits[number];
  }).join();
}
