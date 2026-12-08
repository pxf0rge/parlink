import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/semantics/app_semantics.dart';
import 'package:parlink/core/theme/app_colors.dart';

class SharafProfilePerspectiveSwitch extends StatelessWidget {
  final String currentPerspective; // 'owner', 'rep', 'peer'
  final ValueChanged<String> onPerspectiveChanged;

  const SharafProfilePerspectiveSwitch({
    super.key,
    required this.currentPerspective,
    required this.onPerspectiveChanged,
  });

  @override
  Widget build(BuildContext context) {
    final perspectives = [
      (
        id: 'owner',
        title: 'دیدگاه من (مالک)',
        desc: 'نمایش تمام محتوا و گزینه‌های مدیریت',
        icon: Iconsax.user_copy,
      ),
      (
        id: 'rep',
        title: 'دیدگاه نماینده مجلس',
        desc: 'نمایش سوابق تخصصی و پیشنهادات تصویب‌شده',
        icon: Iconsax.courthouse_copy,
      ),
      (
        id: 'peer',
        title: 'دیدگاه عضو شبکه (همتا)',
        desc: 'نمایش پروفایل عمومی با رعایت حریم خصوصی',
        icon: Iconsax.people_copy,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border.withAlpha(140)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Iconsax.eye_copy, size: 18, color: AppColors.primaryDark),
              SizedBox(width: 8),
              Text(
                'سوئیچر زاویه دید پروفایل (چندزاویه‌ای)',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: perspectives.map((p) {
              final isSelected = p.id == currentPerspective;
              return Expanded(
                child: AppSemantics(
                  identifier: SemanticsIds.profileSharafPerspective(p.id),
                  label: p.title,
                  button: true,
                  selected: isSelected,
                  child: GestureDetector(
                    onTap: () => onPerspectiveChanged(p.id),
                    child: Container(
                    margin: EdgeInsets.only(
                      left: p.id == 'peer' ? 0 : 4,
                      right: p.id == 'owner' ? 0 : 4,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primaryDark : const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? AppColors.primaryDark : AppColors.border.withAlpha(100),
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          p.icon,
                          size: 16,
                          color: isSelected ? Colors.white : AppColors.textSecondary,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          p.title,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 10,
                            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                            color: isSelected ? Colors.white : AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
