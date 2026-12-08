import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/suggestions/domain/models/suggestion_models.dart';
import 'package:parlink/features/suggestions/presentation/utils/persian_number.dart';

class PeopleNetworkSuggestionCard extends StatelessWidget {
  const PeopleNetworkSuggestionCard({
    required this.suggestion,
    required this.onSupport,
    required this.onNotUseful,
    super.key,
  });

  final Suggestion suggestion;
  final VoidCallback onSupport;
  final VoidCallback onNotUseful;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final supportPercentage = suggestion.supportPercentage;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                child: const Icon(
                  Icons.person_outline_rounded,
                  color: AppColors.primary,
                  size: 18,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  suggestion.authorName,
                  style: textTheme.bodyLarge?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _typeTitle(suggestion.suggestionType).tr(),
            style: textTheme.labelMedium?.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              const Icon(
                Icons.place_outlined,
                size: 14,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  suggestion.location.toDisplayText(),
                  style: textTheme.labelMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            suggestion.title,
            style: textTheme.bodyLarge?.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            suggestion.description,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 10),
          if (supportPercentage == null)
            Text('suggestions.feedback_empty'.tr(), style: textTheme.bodyMedium)
          else
            Text(
              'suggestions.support_percentage_value'.tr(
                args: [toPersianNumber(supportPercentage)],
              ),
              style: textTheme.bodyLarge?.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          const SizedBox(height: 4),
          Text(
            'suggestions.support_count_value'.tr(
              args: [toPersianNumber(suggestion.supportCount)],
            ),
            style: textTheme.labelMedium,
          ),
          Text(
            'suggestions.not_useful_count_value'.tr(
              args: [toPersianNumber(suggestion.notUsefulCount)],
            ),
            style: textTheme.labelMedium,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _VoteButton(
                  label: 'suggestions.feedback_support'.tr(),
                  isActive:
                      suggestion.userFeedback == SuggestionFeedback.support,
                  onTap: onSupport,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _VoteButton(
                  label: 'suggestions.feedback_not_useful'.tr(),
                  isActive:
                      suggestion.userFeedback == SuggestionFeedback.notUseful,
                  onTap: onNotUseful,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _typeTitle(SuggestionType type) {
    return switch (type) {
      SuggestionType.newLaw => 'suggestions.type_new_law',
      SuggestionType.amendLaw => 'suggestions.type_amend_law',
      SuggestionType.repealLaw => 'suggestions.type_repeal_law',
      SuggestionType.publicServiceImprovement =>
        'suggestions.type_public_service_improvement',
      SuggestionType.problemAndSolution =>
        'suggestions.type_problem_and_solution',
    };
  }
}

class _VoteButton extends StatelessWidget {
  const _VoteButton({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isActive
          ? AppColors.primary.withValues(alpha: 0.12)
          : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: isActive
              ? AppColors.primary.withValues(alpha: 0.4)
              : AppColors.divider,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: isActive ? AppColors.primaryDark : AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
