import 'package:flutter/material.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';

abstract final class LawGameTheme {
  static ThemeData light() {
    const base = ColorScheme.light(
      primary: LawGameColors.accent,
      onPrimary: Colors.white,
      secondary: LawGameColors.teal,
      onSecondary: Colors.white,
      surface: LawGameColors.card,
      onSurface: LawGameColors.textPrimary,
      error: LawGameColors.danger,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: 'Vazirmatn',
      colorScheme: base,
      scaffoldBackgroundColor: LawGameColors.voidDeep,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: LawGameColors.textPrimary,
        centerTitle: true,
      ),
      textTheme: const TextTheme(
        displaySmall: TextStyle(
          color: LawGameColors.textPrimary,
          fontWeight: FontWeight.w800,
          fontSize: 28,
          height: 1.25,
        ),
        headlineSmall: TextStyle(
          color: LawGameColors.textPrimary,
          fontWeight: FontWeight.w800,
          fontSize: 22,
          height: 1.3,
        ),
        titleLarge: TextStyle(
          color: LawGameColors.textPrimary,
          fontWeight: FontWeight.w800,
          fontSize: 18,
        ),
        titleMedium: TextStyle(
          color: LawGameColors.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
        bodyLarge: TextStyle(
          color: LawGameColors.textSecondary,
          fontSize: 15,
          height: 1.55,
        ),
        bodyMedium: TextStyle(
          color: LawGameColors.textSecondary,
          fontSize: 13.5,
          height: 1.5,
        ),
        labelLarge: TextStyle(
          color: LawGameColors.textPrimary,
          fontWeight: FontWeight.w800,
          fontSize: 14,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: LawGameColors.accent,
        linearTrackColor: Color(0x33B45309),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: LawGameColors.card,
        contentTextStyle: const TextStyle(color: LawGameColors.textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  /// سازگاری با فراخوانی‌های قبلی.
  static ThemeData dark() => light();
}
