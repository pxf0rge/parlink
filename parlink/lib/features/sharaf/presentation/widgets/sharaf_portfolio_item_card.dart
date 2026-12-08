import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/theme/app_colors.dart';

class SharafPortfolioItemCard extends StatelessWidget {
  final Map<String, dynamic> work;

  const SharafPortfolioItemCard({
    super.key,
    required this.work,
  });

  @override
  Widget build(BuildContext context) {
    final title = work['title']?.toString() ?? 'نمونه‌کار تخصصی';
    final workType = work['work_type']?.toString() ?? 'پروژه';
    final summary = work['summary']?.toString() ?? '';
    final result = work['result']?.toString() ?? '';
    final contribution = work['role_contribution']?.toString() ?? '';
    final audience = work['audience']?.toString() ?? 'all';

    final audienceLabel = switch (audience) {
      'rep' => 'مختص نمایندگان',
      'peer' => 'اعضای شبکه',
      'private' => 'شخصی',
      _ => 'عمومی',
    };

    final audienceColor = switch (audience) {
      'rep' => const Color(0xFF2563EB),
      'peer' => const Color(0xFF059669),
      'private' => const Color(0xFF6B7280),
      _ => const Color(0xFF0D9488),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border.withAlpha(140)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEEF2FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  workType,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF4F46E5),
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: audienceColor.withAlpha(20),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  audienceLabel,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: audienceColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          if (summary.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              summary,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11,
                height: 1.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (result.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Iconsax.chart_2_copy, size: 14, color: Color(0xFF059669)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'دستاورد: $result',
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF047857),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (contribution.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'نقش شما: $contribution',
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 10,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
