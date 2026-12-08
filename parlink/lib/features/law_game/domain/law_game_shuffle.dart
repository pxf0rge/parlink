import 'dart:math';

/// برمی‌گرداند کپی به‌هم‌ریخته؛ اگر بعد از shuffle با ورودی یکی شد، یک بار جابه‌جایی می‌کند
/// تا ترتیب درست seed شده در CMS بلافاصله قابل حدس نباشد.
List<T> lawGameShuffled<T>(List<T> input, {Random? random}) {
  if (input.length <= 1) return List<T>.from(input);
  final rng = random ?? Random();
  final out = List<T>.from(input);
  out.shuffle(rng);
  if (_sameOrder(out, input) && out.length > 1) {
    final a = out[0];
    out[0] = out[1];
    out[1] = a;
  }
  return out;
}

bool _sameOrder<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}
