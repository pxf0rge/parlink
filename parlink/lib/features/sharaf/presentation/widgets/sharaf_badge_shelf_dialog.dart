import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/theme/app_colors.dart';

class SharafBadgeShelfDialog extends StatelessWidget {
  final List<dynamic> badges;

  const SharafBadgeShelfDialog({
    super.key,
    required this.badges,
  });

  static Future<void> show(BuildContext context, {required List<dynamic> badges}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SharafBadgeShelfDialog(badges: badges),
    );
  }

  @override
  Widget build(BuildContext context) {
    final defaultBadges = [
      {'id': 'profile_complete', 'title_fa': 'پیشگام معرفی', 'description_fa': 'تکمیل مشخصات و معرفی حرفه‌ای', 'points': 10, 'unlocked': true},
      {'id': 'first_contribution', 'title_fa': 'مشارکت اول', 'description_fa': 'ثبت اولین پیشنهاد یا راه‌حل فنی', 'points': 20, 'unlocked': true},
      {'id': 'revision_master', 'title_fa': 'نگارش کارشناسی', 'description_fa': 'ارتقای مستند با بازخورد کارگروه', 'points': 20, 'unlocked': false},
      {'id': 'packet_contributor', 'title_fa': 'اثرگذار تقنینی', 'description_fa': 'درج پیشنهاد در بسته رسمی مجلس', 'points': 50, 'unlocked': false},
      {'id': 'civic_reporter', 'title_fa': 'دیده‌بان شفافیت', 'description_fa': 'ثبت گزارش و شواهد میدانی موثق', 'points': 15, 'unlocked': false},
      {'id': 'media_voice', 'title_fa': 'صدای رسانه', 'description_fa': 'طرح استعلام رسمی از کمیسیون مجلس', 'points': 15, 'unlocked': false},
    ];

    final displayBadges = badges.isNotEmpty ? badges : defaultBadges;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Iconsax.award_copy, color: Color(0xFFD97706), size: 24),
              SizedBox(width: 8),
              Text(
                'ویترین مدال‌ها و نشان‌های افتخار شرف',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.4,
            ),
            itemCount: displayBadges.length,
            itemBuilder: (context, index) {
              final b = displayBadges[index] as Map<String, dynamic>;
              final title = b['title_fa']?.toString() ?? 'نشان شرف';
              final desc = b['description_fa']?.toString() ?? '';
              final points = b['points'] ?? 10;
              final unlocked = b['unlocked'] == true;

              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: unlocked ? const Color(0xFFFFFBEB) : const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: unlocked ? const Color(0xFFFDE68A) : AppColors.border.withAlpha(100),
                    width: unlocked ? 1.5 : 1.0,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      children: [
                        Icon(
                          unlocked ? Iconsax.medal_star_copy : Iconsax.lock_copy,
                          size: 18,
                          color: unlocked ? const Color(0xFFD97706) : AppColors.textMuted,
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: unlocked ? const Color(0xFFF59E0B) : const Color(0xFFE5E7EB),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '+$points',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              color: unlocked ? Colors.white : AppColors.textMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: unlocked ? const Color(0xFF92400E) : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      desc,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 9,
                        color: unlocked ? const Color(0xFFB45309) : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
