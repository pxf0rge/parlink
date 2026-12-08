import 'package:flutter/material.dart';

/// پالت برند پارلینک — هماهنگ با اپلیکیشن اندروید.
abstract final class AppColors {
  static const Color primary = Color(0xFF00A898);
  static const Color primaryDark = Color(0xFF008F82);
  static const Color primaryLight = Color(0xFF4DC9BB);
  static const Color secondary = Color(0xFF0080D8);
  static const Color background = Color(0xFFF5F8F8);
  static const Color backgroundAccent = Color(0xFFE6F5F3);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF5A6570);
  static const Color textMuted = Color(0xFF8A939C);
  static const Color divider = Color(0xFFE6EBEE);
  static const Color border = Color(0xFFDDE3E6);
  static const Color accent = Color(0xFFE8A317);

  static const Color moduleSky = Color(0xFF0284C7);
  static const Color moduleIndigo = Color(0xFF4F46E5);
  static const Color moduleViolet = Color(0xFF8B5CF6);
  static const Color moduleTeal = Color(0xFF0D9488);
  static const Color moduleGreen = Color(0xFF059669);
  static const Color moduleOrange = Color(0xFFEA580C);
  static const Color moduleAmber = Color(0xFFD97706);
  static const Color moduleRose = Color(0xFFE11D48);
  static const Color moduleBlue = Color(0xFF2563EB);

  static const Color success = moduleGreen;
  static const Color warning = moduleAmber;
  static const Color error = moduleRose;

  static const List<Color> brandGradient = [
    primaryLight,
    primary,
    secondary,
  ];
}

abstract final class AppTheme {
  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        secondary: AppColors.secondary,
        surface: AppColors.surface,
      ),
      scaffoldBackgroundColor: AppColors.background,
      fontFamily: 'Vazirmatn',
      splashFactory: InkSparkle.splashFactory,
    );
    return base.copyWith(
      cardTheme: CardThemeData(
        elevation: 0,
        color: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        centerTitle: false,
      ),
    );
  }
}
