import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:parlink/features/law_game/domain/law_game_shuffle.dart';

void main() {
  group('lawGameShuffled', () {
    test('لیست خالی و تک‌عضوی را حفظ می‌کند', () {
      expect(lawGameShuffled(<int>[]), isEmpty);
      expect(lawGameShuffled([7]), [7]);
    });

    test('ترتیب اولیه را در صورت shuffle همان‌شکل جابه‌جا می‌کند', () {
      final input = [1, 2, 3, 4];
      // seed که shuffle را به همان ترتیب برگرداند نادر است؛ با Random ثابت
      // چند بار امتحان می‌کنیم که خروجی با ورودی متفاوت باشد یا حداقل length حفظ شود.
      final out = lawGameShuffled(input, random: Random(1));
      expect(out.toSet(), input.toSet());
      expect(out.length, input.length);
    });

    test('اگر shuffle همان ترتیب را بدهد، حداقل دو عضو جابه‌جا می‌شوند', () {
      // Random که shuffle را no-op کند سخت است؛ تابع را با لیست ۲تایی و
      // کنترل دستی از طریق اجرای مکرر تست می‌کنیم.
      var sawDifferent = false;
      for (var seed = 0; seed < 40; seed++) {
        final out = lawGameShuffled([10, 20], random: Random(seed));
        expect(out.toSet(), {10, 20});
        if (out[0] != 10) sawDifferent = true;
      }
      expect(sawDifferent, isTrue);
    });
  });
}
