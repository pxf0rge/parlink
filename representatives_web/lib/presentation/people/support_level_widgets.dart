import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/utils/persian_digits.dart';
import 'package:parlink_representatives_web/domain/suggestion_priority.dart';

/// رنگ سطح‌های حمایت مردمی — هم‌خانواده با ChipColors های موجود.
class SupportLevelColors {
  final Color foreground;
  final Color background;

  const SupportLevelColors(this.foreground, this.background);

  static SupportLevelColors of(SuggestionPriority priority) {
    return switch (priority) {
      SuggestionPriority.normal =>
        const SupportLevelColors(AppColors.textSecondary, Color(0xFFEFF2F3)),
      SuggestionPriority.attention =>
        const SupportLevelColors(Color(0xFF9A6A00), Color(0xFFFDF1DA)),
      SuggestionPriority.broad =>
        const SupportLevelColors(Color(0xFF1B6FC2), Color(0xFFE3EEFB)),
      SuggestionPriority.demand =>
        const SupportLevelColors(Color(0xFFB4342C), Color(0xFFFCEBEA)),
    };
  }
}

/// نشان سطح حمایت مردمی — «🔥 مورد توجه مردم» و …
class SupportPriorityBadge extends StatelessWidget {
  const SupportPriorityBadge({
    required this.supportCount,
    this.showFire = true,
    super.key,
  });

  final int supportCount;
  final bool showFire;

  @override
  Widget build(BuildContext context) {
    final priority = SuggestionPriorityRules.getSuggestionPriority(supportCount);
    if (priority == SuggestionPriority.normal) return const SizedBox.shrink();
    final colors = SupportLevelColors.of(priority);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showFire) ...[
            const Icon(
              Icons.local_fire_department_rounded,
              size: 14,
              color: Color(0xFFE8622C),
            ),
            const SizedBox(width: 4),
          ],
          Text(
            priority.label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: colors.foreground,
                  fontWeight: FontWeight.w800,
                  fontSize: 11.5,
                ),
          ),
        ],
      ),
    );
  }
}

/// متر «میزان حمایت مردمی» — پیشرفت به سمت آستانه بعدی.
class SupportLevelMeter extends StatelessWidget {
  const SupportLevelMeter({
    required this.supportCount,
    this.showHeadline = true,
    super.key,
  });

  final int supportCount;
  final bool showHeadline;

  @override
  Widget build(BuildContext context) {
    final priority = SuggestionPriorityRules.getSuggestionPriority(supportCount);
    final next = SuggestionPriorityRules.nextThreshold(supportCount);
    final progress = SuggestionPriorityRules.progressToNextLevel(supportCount);
    final remaining =
        SuggestionPriorityRules.supportersRemainingToNextLevel(supportCount);
    final textTheme = Theme.of(context).textTheme;
    final colors = SupportLevelColors.of(priority);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeadline) ...[
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.volunteer_activism_outlined,
                  size: 18,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'میزان حمایت مردمی',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              SupportPriorityBadge(supportCount: supportCount),
            ],
          ),
          const SizedBox(height: 12),
        ],
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8,
            backgroundColor: AppColors.primary.withValues(alpha: 0.08),
            color: priority == SuggestionPriority.normal
                ? AppColors.primary
                : colors.foreground,
          ),
        ),
        const SizedBox(height: 8),
        if (next != null)
          Text(
            '${toPersianNumber(supportCount)} / ${toPersianNumber(next)} حمایت'
            ' · ${toPersianNumber(remaining)} حمایت دیگر تا «${SuggestionPriorityRules.getSuggestionPriority(next).label}»',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              height: 1.6,
            ),
          )
        else
          Text(
            '${toPersianNumber(supportCount)} حمایت — ${SuggestionPriorityRules.celebrationNote(supportCount)}',
            style: textTheme.bodySmall?.copyWith(
              color: colors.foreground,
              fontWeight: FontWeight.w700,
              height: 1.6,
            ),
          ),
        if (next != null && priority != SuggestionPriority.normal) ...[
          const SizedBox(height: 2),
          Text(
            '✓ ${SuggestionPriorityRules.celebrationNote(supportCount)}',
            style: textTheme.bodySmall?.copyWith(
              color: colors.foreground,
              fontWeight: FontWeight.w700,
              height: 1.6,
            ),
          ),
        ],
      ],
    );
  }
}
