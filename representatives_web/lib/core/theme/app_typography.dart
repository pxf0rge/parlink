import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/constants/app_assets.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';

/// Vazirmatn text theme — identical to the Citizen app.
abstract final class AppTypography {
  static TextTheme get textTheme {
    const base = TextStyle(
      fontFamily: AppAssets.fontVazirmatn,
      color: AppColors.textPrimary,
      height: 1.55,
      letterSpacing: -0.1,
    );

    return TextTheme(
      displayLarge: base.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.25,
      ),
      displayMedium: base.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.3,
      ),
      displaySmall: base.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 1.35,
      ),
      headlineLarge: base.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 1.35,
      ),
      headlineMedium: base.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 1.4,
      ),
      headlineSmall: base.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 1.4,
      ),
      titleLarge: base.copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        height: 1.45,
      ),
      titleMedium: base.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        height: 1.45,
      ),
      titleSmall: base.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.45,
      ),
      bodyLarge: base.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.7,
      ),
      bodyMedium: base.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.65,
      ),
      bodySmall: base.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
        height: 1.6,
      ),
      labelLarge: base.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        height: 1.35,
      ),
      labelMedium: base.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
        height: 1.35,
      ),
      labelSmall: base.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
        height: 1.35,
      ),
    );
  }
}
