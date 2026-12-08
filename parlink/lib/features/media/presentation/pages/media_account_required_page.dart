import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/features/media/presentation/pages/media_registration_page.dart';

/// وقتی کاربر بدون حساب رسانه می‌خواهد ارتباط رسانه‌ای / مصاحبه بزند.
class MediaAccountRequiredPage extends StatelessWidget {
  const MediaAccountRequiredPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(context, title: 'ارتباط رسانه‌ای'),
      body: const MediaAccountRequiredBody(),
    );
  }
}

/// بدنهٔ هشدار — قابل استفاده داخل صفحات دیگر هم هست.
class MediaAccountRequiredBody extends StatelessWidget {
  const MediaAccountRequiredBody({super.key});

  void _openRegister(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const MediaRegistrationPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        SurfaceCard(
          glass: false,
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
          radius: 22,
          child: Column(
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.moduleRose.withValues(alpha: 0.2),
                      AppColors.moduleBlue.withValues(alpha: 0.12),
                    ],
                  ),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  ParlinkIcons.mic,
                  size: 34,
                  color: AppColors.moduleRose,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'شما باید اکانت رسانه‌ای داشته باشید',
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: AppColors.textPrimary,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'ارتباط رسانه‌ای و درخواست مصاحبه فقط برای حساب‌های '
                'رسانهٔ ثبت‌شده در پارلینک فعال است.',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.65,
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  onPressed: () => _openRegister(context),
                  icon: const Icon(Icons.app_registration_rounded, size: 20),
                  label: const Text('ثبت‌نام به‌عنوان رسانه'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.accent.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: AppColors.accent.withValues(alpha: 0.95),
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'فقط صاحبان رسانه باید ثبت‌نام کنند. ثبت‌نام افراد عادی '
                  'یا سوءاستفاده از هویت رسانه پذیرفته نیست و ممکن است '
                  'منجر به رد درخواست یا مسدود شدن حساب شود.',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textPrimary,
                    height: 1.6,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
