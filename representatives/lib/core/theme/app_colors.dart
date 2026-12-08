import 'package:flutter/material.dart';

/// Brand palette — identical to the Parlink Citizen app.
/// Extracted from `assets/icon.png`.
abstract final class AppColors {
  /// Teal from the speech-bubble outline / accent triangle.
  static const Color primary = Color(0xFF00A898);

  /// Slightly darker teal for pressed / emphasis states.
  static const Color primaryDark = Color(0xFF008F82);

  /// Soft teal wash for backgrounds and chips.
  static const Color primaryLight = Color(0xFF4DC9BB);

  /// Blue from the interlocking links in the logo.
  static const Color secondary = Color(0xFF0080D8);

  static const Color background = Color(0xFFF5F8F8);
  static const Color backgroundAccent = Color(0xFFE6F5F3);
  static const Color surface = Color(0xFFFFFFFF);

  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF5A6570);
  static const Color textMuted = Color(0xFF8A939C);

  static const Color divider = Color(0xFFE6EBEE);
  static const Color border = Color(0xFFDDE3E6);

  /// Soft accent for badges (notifications / highlights).
  static const Color accent = Color(0xFFE8A317);

  /// Semantic additions (kept soft so they blend with the brand palette).
  static const Color success = Color(0xFF2E9E5B);
  static const Color successSoft = Color(0xFFE9F6EE);
  static const Color error = Color(0xFFE53935);
  static const Color errorSoft = Color(0xFFFDECEC);

  // Module accents — same family as the Citizen app.
  static const Color moduleSky = Color(0xFF0284C7);
  static const Color moduleIndigo = Color(0xFF4F46E5);
  static const Color moduleViolet = Color(0xFF8B5CF6);
  static const Color moduleTeal = Color(0xFF0D9488);
  static const Color moduleGreen = Color(0xFF059669);
  static const Color moduleOrange = Color(0xFFEA580C);
  static const Color moduleAmber = Color(0xFFD97706);
  static const Color moduleRose = Color(0xFFE11D48);
  static const Color moduleBlue = Color(0xFF2563EB);

  static const List<Color> brandGradient = [
    primaryLight,
    primary,
    secondary,
  ];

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

  /// Rotating palette used for avatar / category tints.
  static const List<Color> softTints = [
    Color(0xFFE3F5F2), // teal
    Color(0xFFE3EEFB), // blue
    Color(0xFFFDF1DA), // amber
    Color(0xFFE9F6EE), // green
    Color(0xFFF2EAFB), // purple
    Color(0xFFFCEBEA), // coral
  ];

  static const List<Color> tintForegrounds = [
    Color(0xFF008F82),
    Color(0xFF1B6FC2),
    Color(0xFF9A6A00),
    Color(0xFF2E7D4F),
    Color(0xFF7A4FB8),
    Color(0xFFC24E44),
  ];

  static Color moduleAccentFromSeed(String seed) {
    var hash = 0;
    for (final unit in seed.codeUnits) {
      hash = (hash * 31 + unit) & 0x7FFFFFFF;
    }
    return modulePalette[hash % modulePalette.length];
  }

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
