import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/theme/app_colors.dart';

class SharafMissionStepIndicator extends StatelessWidget {
  final int currentStage; // 1, 2, 3

  const SharafMissionStepIndicator({
    super.key,
    required this.currentStage,
  });

  @override
  Widget build(BuildContext context) {
    final steps = [
      (stage: 1, label: 'مشاهده میدانی', icon: Iconsax.eye_copy),
      (stage: 2, label: 'تدوین راه‌حل خلاق', icon: Iconsax.lamp_on_copy),
      (stage: 3, label: 'بازخورد مربی و مدال', icon: Iconsax.award_copy),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border.withAlpha(140)),
      ),
      child: Row(
        children: List.generate(steps.length * 2 - 1, (index) {
          if (index.isOdd) {
            final prevStage = (index ~/ 2) + 1;
            final isPassed = currentStage > prevStage;
            return Expanded(
              child: Container(
                height: 2,
                color: isPassed ? AppColors.primaryDark : AppColors.border,
              ),
            );
          }

          final stepIndex = index ~/ 2;
          final step = steps[stepIndex];
          final isActive = currentStage == step.stage;
          final isCompleted = currentStage > step.stage;

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isCompleted
                      ? const Color(0xFF059669)
                      : (isActive ? AppColors.primaryDark : const Color(0xFFF3F4F6)),
                ),
                child: Icon(
                  isCompleted ? Iconsax.tick_circle_copy : step.icon,
                  size: 16,
                  color: (isCompleted || isActive) ? Colors.white : AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                step.label,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 10,
                  fontWeight: isActive ? FontWeight.w800 : FontWeight.w500,
                  color: isActive ? AppColors.primaryDark : AppColors.textSecondary,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
