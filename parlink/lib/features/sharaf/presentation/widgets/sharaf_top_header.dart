import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/brand_logo.dart';
import 'package:parlink/core/widgets/feature_image.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_user_model.dart';
import 'package:parlink/features/sharaf/domain/entities/sharaf_role.dart';

/// هدر بالای پارلینک شرف — هماهنگ با هدر شهروند عادی (اعلان‌ها، تنظیمات و برند پارلینک).
class SharafTopHeader extends StatelessWidget {
  final SharafUserModel user;
  final SharafRole role;
  final int unreadNoticesCount;
  final VoidCallback? onNotificationsTap;
  final VoidCallback? onSettingsTap;
  final VoidCallback? onProfileTap;

  const SharafTopHeader({
    super.key,
    required this.user,
    required this.role,
    this.unreadNoticesCount = 0,
    this.onNotificationsTap,
    this.onSettingsTap,
    this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final roleJob = role.jobFa.isNotEmpty ? role.jobFa : role.titleFa;

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
        child: Row(
          children: [
            const BrandLogo.light(height: 36),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        'پارلینک',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.backgroundAccent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'شرف',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'لینکی بین شبکه فرهیختگان و پارلمان · $roleJob',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ),
            if (onSettingsTap != null) ...[
              _HeaderRoundButton(
                onTap: onSettingsTap!,
                child: const Icon(
                  Icons.settings_outlined,
                  size: 20,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(width: 8),
            ],
            _HeaderRoundButton(
              onTap: onNotificationsTap,
              badgeCount: unreadNoticesCount,
              child: const FeatureImage(
                asset: ParlinkGlyphs.notification,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeaderRoundButton extends StatelessWidget {
  const _HeaderRoundButton({
    required this.child,
    this.onTap,
    this.badgeCount = 0,
  });

  final Widget child;
  final VoidCallback? onTap;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: AppColors.surface,
          shape: const CircleBorder(
            side: BorderSide(color: AppColors.border),
          ),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 40,
              height: 40,
              child: Center(child: child),
            ),
          ),
        ),
        if (badgeCount > 0)
          Positioned(
            top: -3,
            left: -3,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: AppColors.error,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white, width: 1.4),
              ),
              child: Text(
                toPersianDigits(badgeCount > 99 ? '99+' : '$badgeCount'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
