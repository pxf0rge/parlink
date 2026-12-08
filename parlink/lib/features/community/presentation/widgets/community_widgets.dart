import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/features/community/domain/community_models.dart';
import 'package:parlink/features/suggestions/domain/suggestion_priority.dart';

/// رنگ‌های سطح‌های حمایت مردمی.
class PriorityStyle {
  const PriorityStyle(this.foreground, this.background);

  final Color foreground;
  final Color background;

  static PriorityStyle of(SuggestionPriority priority) {
    return switch (priority) {
      SuggestionPriority.normal =>
        const PriorityStyle(AppColors.textSecondary, Color(0xFFEFF2F3)),
      SuggestionPriority.attention =>
        const PriorityStyle(Color(0xFF9A6A00), Color(0xFFFDF1DA)),
      SuggestionPriority.broad =>
        const PriorityStyle(Color(0xFF1B6FC2), Color(0xFFE3EEFB)),
      SuggestionPriority.demand =>
        const PriorityStyle(Color(0xFFB4342C), Color(0xFFFCEBEA)),
    };
  }
}

/// نشان «حمایت مردمی» — نمونه: 🔥 مورد توجه مردم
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
    final style = PriorityStyle.of(priority);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: style.background,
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
                  color: style.foreground,
                  fontWeight: FontWeight.w800,
                  fontSize: 11.5,
                ),
          ),
        ],
      ),
    );
  }
}

/// نوار پیشرفت به سمت سطح بعدی حمایت مردمی.
class SupportMeter extends StatelessWidget {
  const SupportMeter({
    required this.supportCount,
    this.compact = false,
    super.key,
  });

  final int supportCount;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final priority = SuggestionPriorityRules.getSuggestionPriority(supportCount);
    final next = SuggestionPriorityRules.nextThreshold(supportCount);
    final progress =
        SuggestionPriorityRules.progressToNextLevel(supportCount);
    final remaining = SuggestionPriorityRules.supportersRemainingToNextLevel(
      supportCount,
    );
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: AppColors.moduleOrange.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.volunteer_activism_outlined,
                size: 17,
                color: AppColors.moduleOrange,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                compact
                    ? '${toPersianNumber(supportCount)} نفر حمایت کرده‌اند'
                    : 'حمایت مردمی',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (!compact)
              Text(
                toPersianNumber(supportCount),
                style: textTheme.titleLarge?.copyWith(
                  color: AppColors.moduleOrange,
                  fontWeight: FontWeight.w800,
                ),
              ),
          ],
        ),
        SizedBox(height: compact ? 8 : 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: compact ? 6 : 8,
            backgroundColor: AppColors.moduleOrange.withValues(alpha: 0.12),
            color: AppColors.moduleOrange,
          ),
        ),
        if (next != null) ...[
          SizedBox(height: compact ? 6 : 8),
          Text(
            '${toPersianNumber(supportCount)} / ${toPersianNumber(next)} حمایت'
            ' · ${toPersianNumber(remaining)} حمایت دیگر تا «${SuggestionPriorityRules.getSuggestionPriority(next).label}»',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ] else ...[
          SizedBox(height: compact ? 6 : 8),
          Text(
            '${toPersianNumber(supportCount)} / ${toPersianNumber(SuggestionPriorityRules.demandThreshold)}+ حمایت — این پیشنهاد به یک مطالبه مهم مردم تبدیل شده است.',
            style: textTheme.bodySmall?.copyWith(
              color: const Color(0xFFB4342C),
              fontWeight: FontWeight.w700,
              height: 1.5,
            ),
          ),
        ],
        if (priority != SuggestionPriority.normal && next != null) ...[
          SizedBox(height: compact ? 6 : 8),
          Text(
            '✓ ${SuggestionPriorityRules.celebrationNote(supportCount)}',
            style: textTheme.bodySmall?.copyWith(
              color: PriorityStyle.of(priority).foreground,
              fontWeight: FontWeight.w700,
              height: 1.5,
            ),
          ),
        ],
      ],
    );
  }
}

/// دکمه حمایت — هم‌خانواده با دکمه‌های موجود Citizen.
class SupportButton extends StatelessWidget {
  const SupportButton({
    required this.supported,
    required this.supportCount,
    required this.onPressed,
    this.expanded = false,
    super.key,
  });

  final bool supported;
  final int supportCount;
  final VoidCallback onPressed;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final foreground =
        supported ? AppColors.moduleOrange : AppColors.moduleOrange;
    final child = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: expanded ? MainAxisAlignment.center : MainAxisAlignment.start,
      children: [
        Icon(
          supported
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          size: 18,
          color: foreground,
        ),
        const SizedBox(width: 6),
        Text(
          supported ? 'حمایت کردید' : 'حمایت می‌کنم',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
        ),
        if (supportCount > 0) ...[
          const SizedBox(width: 4),
          Text(
            toPersianNumber(supportCount),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ],
    );

    return Material(
      color: supported
          ? AppColors.moduleOrange.withValues(alpha: 0.14)
          : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(
          color: supported
              ? AppColors.moduleOrange.withValues(alpha: 0.4)
              : AppColors.moduleOrange.withValues(alpha: 0.55),
        ),
      ),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: child,
        ),
      ),
    );
  }
}

/// کارت پیشنهاد در فهرست «پیشنهادهای مردمی».
class CommunitySuggestionCard extends StatelessWidget {
  const CommunitySuggestionCard({
    required this.suggestion,
    required this.onTap,
    required this.onSupport,
    this.matchingTopic,
    super.key,
  });

  final CommunitySuggestion suggestion;
  final VoidCallback onTap;
  final VoidCallback onSupport;
  final String? matchingTopic;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final priority =
        SuggestionPriorityRules.getSuggestionPriority(suggestion.supportCount);

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: matchingTopic != null
                  ? const Color(0xFFFDBA74)
                  : AppColors.border,
              width: matchingTopic != null ? 1.2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (matchingTopic != null) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 7),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFFDBA74), width: 0.8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star_rounded, size: 14, color: Color(0xFFC2410C)),
                      const SizedBox(width: 4),
                      Text(
                        'منطبق با موضوعات شما ($matchingTopic)',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFC2410C),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      suggestion.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.4,
                        fontSize: 15.5,
                      ),
                    ),
                  ),
                  if (priority != SuggestionPriority.normal) ...[
                    const SizedBox(width: 8),
                    SupportPriorityBadge(supportCount: suggestion.supportCount),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              Text(
                [
                  suggestion.category,
                  suggestion.authorCity,
                  suggestion.dateLabel,
                ].where((s) => s.trim().isNotEmpty).join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelMedium?.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                suggestion.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    suggestion.supportedByMe
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    size: 16,
                    color: AppColors.moduleOrange,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${toPersianNumber(suggestion.supportCount)} حمایت',
                    style: textTheme.labelMedium?.copyWith(
                      color: AppColors.moduleOrange,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (suggestion.statusLabel.isNotEmpty) ...[
                    const SizedBox(width: 10),
                    Container(
                      width: 4,
                      height: 4,
                      decoration: const BoxDecoration(
                        color: AppColors.textMuted,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        suggestion.statusLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelMedium?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                  const Spacer(),
                  _SupportChip(
                    supported: suggestion.supportedByMe,
                    onPressed: onSupport,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SupportChip extends StatelessWidget {
  const _SupportChip({
    required this.supported,
    required this.onPressed,
  });

  final bool supported;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: supported
          ? AppColors.moduleOrange.withValues(alpha: 0.14)
          : AppColors.background,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: AppColors.moduleOrange.withValues(alpha: 0.45),
            ),
          ),
          child: Text(
            supported ? 'حمایت کردید' : 'حمایت',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppColors.moduleOrange,
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                ),
          ),
        ),
      ),
    );
  }
}
