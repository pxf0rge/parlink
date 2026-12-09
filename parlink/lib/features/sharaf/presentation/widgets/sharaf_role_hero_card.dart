import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/sharaf/domain/entities/sharaf_role.dart';

/// کارت بنر نقش (role-banner) کاملاً منطبق با تصویر کاربر و دموی زنده سامانه شرف
/// https://parlinkapp.ir/sharaf/app/
class SharafRoleHeroCard extends StatelessWidget {
  final SharafRole role;
  final VoidCallback onActionPressed;

  const SharafRoleHeroCard({
    super.key,
    required this.role,
    required this.onActionPressed,
  });

  @override
  Widget build(BuildContext context) {
    final title = role.leadFa.isNotEmpty ? role.leadFa : 'پژوهش شما، بخشی از یک راه‌حل';
    final desc = role.bannerFa.isNotEmpty
        ? role.bannerFa
        : (role.descFa.isNotEmpty ? role.descFa : 'پژوهش را به گفتگوی تصمیم‌ساز وصل کنید.');
    final cta = role.ctaFa.isNotEmpty ? role.ctaFa : 'پژوهشم کجا به کار می‌آید؟';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppColors.backgroundAccent,
            AppColors.background,
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.22), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.8,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  desc,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 10,
                    color: Color(0xFF5A6570),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 6),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onActionPressed,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFDDE3E6).withValues(alpha: 0.6)),
                      ),
                      child: Text(
                        '← $cta',
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF00A898),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Image.asset(
            role.imageAsset,
            width: 58,
            height: 58,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: role.accentColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(role.icon, color: role.accentColor, size: 28),
            ),
          ),
        ],
      ),
    );
  }
}
