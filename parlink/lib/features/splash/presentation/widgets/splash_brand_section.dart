import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/brand_logo.dart';

class SplashBrandSection extends StatelessWidget {
  const SplashBrandSection({
    required this.logoOpacity,
    required this.contentSlide,
    super.key,
  });

  final Animation<double> logoOpacity;
  final Animation<double> contentSlide;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AnimatedBuilder(
      animation: Listenable.merge([logoOpacity, contentSlide]),
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(0, contentSlide.value),
          child: Opacity(
            opacity: logoOpacity.value,
            child: child,
          ),
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.92),
              borderRadius: BorderRadius.circular(32),
              border: Border.all(
                color: AppColors.primary.withValues(alpha: 0.12),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryDark.withValues(alpha: 0.10),
                  blurRadius: 28,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: const BrandLogo.dark(height: 112),
          ),
          const SizedBox(height: 24),
          Text(
            'app_name'.tr(),
            textAlign: TextAlign.center,
            style: textTheme.headlineMedium?.copyWith(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 36),
            child: Text(
              'app_slogan'.tr(),
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textSecondary,
                height: 1.65,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
