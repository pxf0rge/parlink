import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/theme/app_colors.dart';

class SharafParliamentPipelineDiagram extends StatelessWidget {
  final List<dynamic> steps;

  const SharafParliamentPipelineDiagram({
    super.key,
    required this.steps,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border.withAlpha(140)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Iconsax.hierarchy_3_copy, size: 20, color: AppColors.primaryDark),
              SizedBox(width: 8),
              Text(
                'خط لوله ۵ مرحله‌ای بسته‌های سیاستی مجلس',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: steps.length,
            itemBuilder: (context, index) {
              final s = steps[index] as Map<String, dynamic>;
              final stepNum = s['step'] ?? (index + 1);
              final title = s['title']?.toString() ?? 'مرحله $stepNum';
              final status = s['status']?.toString() ?? 'waiting'; // 'completed', 'in_progress', 'waiting'

              final isCompleted = status == 'completed';
              final isInProgress = status == 'in_progress';
              final isLast = index == steps.length - 1;

              final dotColor = isCompleted
                  ? const Color(0xFF059669)
                  : (isInProgress ? const Color(0xFF2563EB) : const Color(0xFFD1D5DB));
              final dotIcon = isCompleted
                  ? Iconsax.tick_circle_copy
                  : (isInProgress ? Iconsax.refresh_copy : Iconsax.record_copy);

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: dotColor.withAlpha(30),
                          shape: BoxShape.circle,
                          border: Border.all(color: dotColor, width: 2),
                        ),
                        child: Icon(dotIcon, size: 14, color: dotColor),
                      ),
                      if (!isLast)
                        Container(
                          width: 2,
                          height: 36,
                          color: isCompleted ? const Color(0xFF059669) : const Color(0xFFE5E7EB),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 12,
                              fontWeight: isCompleted || isInProgress ? FontWeight.w800 : FontWeight.w600,
                              color: isCompleted || isInProgress ? AppColors.textPrimary : AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isCompleted
                                ? 'تکمیل و تصویب شده'
                                : (isInProgress ? 'در دست اقدام و بررسی' : 'در انتظار مراحل پیشین'),
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 10,
                              color: dotColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
