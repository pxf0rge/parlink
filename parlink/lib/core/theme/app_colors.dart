import 'package:flutter/material.dart';

/// Brand palette extracted from `assets/icon.png`.
abstract final class AppColors {
  /// Teal from the speech-bubble outline / accent triangle.
  static const Color primary = Color(0xFF00A898);

  /// Slightly darker teal for pressed / emphasis states.
  static const Color primaryDark = Color(0xFF008F82);

  /// Soft teal wash for backgrounds and chips.
  static const Color primaryLight = Color(0xFF4DC9BB);

  /// Blue from the interlocking links in the logo.
  static const Color secondary = Color(0xFF0080D8);

  static const Color background = Color(0xFFECF6F5);
  static const Color backgroundAccent = Color(0xFFD9F0ED);
  static const Color surface = Color(0xF2FFFFFF);

  /// تم شیشه‌ای
  static const Color glassFill = Color(0xCCFFFFFF);
  static const Color glassBorder = Color(0x66FFFFFF);
  static const Color glassHighlight = Color(0x33FFFFFF);

  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF5A6570);
  static const Color textMuted = Color(0xFF8A939C);

  static const Color divider = Color(0xFFE6EBEE);
  static const Color border = Color(0xFFDDE3E6);

  /// Soft accent for badges (notifications / highlights).
  static const Color accent = Color(0xFFE8A317);
  static const Color error = Color(0xFFDC2626);
  static const Color danger = Color(0xFFDC2626);

  // ─────────────────────────────────────────────────────────────────────
  // رنگ‌های هر بخش (module accents) — برای این که UI تک‌رنگ نباشد هر
  // ماژول یک رنگ محوری ملایم دارد که در آیکون‌ها و چیپ‌ها استفاده می‌شود.
  // ─────────────────────────────────────────────────────────────────────
  static const Color moduleSky = Color(0xFF0284C7); // مجلس / جلسات
  static const Color moduleIndigo = Color(0xFF4F46E5); // قوانین
  static const Color moduleViolet = Color(0xFF8B5CF6); // کمیسیون‌ها / بازی
  static const Color moduleTeal = Color(0xFF0D9488); // نمایندگان / عمومی
  static const Color moduleGreen = Color(0xFF059669); // شبکه افراد
  static const Color moduleOrange = Color(0xFFEA580C); // پیشنهادهای مردمی
  static const Color moduleAmber = Color(0xFFD97706); // حمایتی
  static const Color moduleRose = Color(0xFFE11D48); // رسانه
  static const Color moduleBlue = Color(0xFF2563EB); // مصاحبه / مکاتبه

  /// پالت چرخشی برای بخش‌های بدون رنگ اختصاصی.
  static const List<Color> modulePalette = [
    primary,
    moduleSky,
    moduleIndigo,
    moduleViolet,
    moduleTeal,
    moduleGreen,
    moduleOrange,
    moduleAmber,
    moduleRose,
    moduleBlue,
  ];

  /// رنگ پایدار از روی یک کلید متنی (برای چیدمان‌های پویا).
  static Color moduleAccentFromSeed(String seed) {
    var hash = 0;
    for (final unit in seed.codeUnits) {
      hash = (hash * 31 + unit) & 0x7FFFFFFF;
    }
    return modulePalette[hash % modulePalette.length];
  }

  static const List<Color> brandGradient = [
    primaryLight,
    primary,
    secondary,
  ];

  static Color pageAccent(int index) {
    return switch (index % 6) {
      0 => primaryLight,
      1 => primary,
      2 => secondary,
      3 => primaryDark,
      4 => primaryLight,
      _ => primary,
    };
  }
}
