import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/theme/app_colors.dart';

class SharafPostCard extends StatelessWidget {
  final Map<String, dynamic> post;

  const SharafPostCard({
    super.key,
    required this.post,
  });

  @override
  Widget build(BuildContext context) {
    final title = post['title']?.toString() ?? 'یادداشت تخصصی';
    final body = post['body']?.toString() ?? '';
    final format = post['format']?.toString() ?? 'یادداشت';
    final audience = post['audience']?.toString() ?? 'all';
    final likesCount = post['likes_count'] ?? 0;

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
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  format,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFB45309),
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
          const SizedBox(height: 6),
          Text(
            body,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11,
              height: 1.6,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Iconsax.heart_copy, size: 14, color: Color(0xFFEF4444)),
              const SizedBox(width: 4),
              Text(
                '$likesCount پسند',
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 10,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
