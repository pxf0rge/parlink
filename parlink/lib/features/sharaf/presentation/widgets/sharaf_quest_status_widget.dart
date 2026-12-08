import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/theme/app_colors.dart';

class SharafQuestStatusWidget extends StatelessWidget {
  final Map<String, dynamic> gamification;
  final VoidCallback? onQuestTap;

  const SharafQuestStatusWidget({
    super.key,
    required this.gamification,
    this.onQuestTap,
  });

  @override
  Widget build(BuildContext context) {
    final quests = gamification['quests'] as List<dynamic>? ?? [];
    // Find first active incomplete quest or first quest
    Map<String, dynamic>? activeQuest;
    for (final q in quests) {
      if (q is Map<String, dynamic> && q['claimed'] != true) {
        activeQuest = q;
        break;
      }
    }

    if (activeQuest == null && quests.isNotEmpty && quests.first is Map<String, dynamic>) {
      activeQuest = quests.first as Map<String, dynamic>;
    }

    if (activeQuest == null) {
      return const SizedBox.shrink();
    }

    final title = activeQuest['title']?.toString() ?? 'مأموریت رشد نخبگی';
    final desc = activeQuest['description']?.toString() ?? 'مشارکت در مسائل راهبردی مجلس';
    final points = activeQuest['points']?.toString() ?? '10';
    final isCompleted = activeQuest['completed'] == true;
    final isClaimed = activeQuest['claimed'] == true;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFEF3C7)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF59E0B).withAlpha(15),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Iconsax.cup_copy, size: 20, color: Color(0xFFD97706)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      desc,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isCompleted
                      ? const Color(0xFFD1FAE5)
                      : const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isClaimed
                      ? 'دریافت شده'
                      : isCompleted
                          ? 'آماده دریافت'
                          : '+$points امتیاز',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isCompleted ? const Color(0xFF065F46) : const Color(0xFF92400E),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Linear progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: isCompleted || isClaimed ? 1.0 : 0.4,
              minHeight: 6,
              backgroundColor: const Color(0xFFF3F4F6),
              valueColor: AlwaysStoppedAnimation<Color>(
                isCompleted || isClaimed ? const Color(0xFF10B981) : const Color(0xFFF59E0B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
