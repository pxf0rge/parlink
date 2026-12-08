import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/domain/enums.dart';

class ChipColors {
  final Color foreground;
  final Color background;

  const ChipColors(this.foreground, this.background);

  static const primary = ChipColors(AppColors.primaryDark, Color(0xFFE3F5F2));
  static const info = ChipColors(Color(0xFF1B6FC2), Color(0xFFE3EEFB));
  static const amber = ChipColors(Color(0xFF9A6A00), Color(0xFFFDF1DA));
  static const green = ChipColors(Color(0xFF2E7D4F), Color(0xFFE9F6EE));
  static const purple = ChipColors(Color(0xFF7A4FB8), Color(0xFFF2EAFB));
  static const red = ChipColors(Color(0xFFC24E44), Color(0xFFFCEBEA));
  static const neutral = ChipColors(AppColors.textSecondary, Color(0xFFEFF2F3));
}

ChipColors requestStatusColors(RequestStatus status) {
  return switch (status) {
    RequestStatus.pending => ChipColors.amber,
    RequestStatus.reviewing => ChipColors.info,
    RequestStatus.following => ChipColors.purple,
    RequestStatus.responded => ChipColors.green,
    RequestStatus.closed => ChipColors.neutral,
  };
}

ChipColors suggestionStatusColors(SuggestionStatus status) {
  return switch (status) {
    SuggestionStatus.fresh => ChipColors.amber,
    SuggestionStatus.reviewing => ChipColors.info,
    SuggestionStatus.accepted => ChipColors.green,
    SuggestionStatus.rejected => ChipColors.red,
    SuggestionStatus.done => ChipColors.primary,
  };
}

ChipColors promiseStatusColors(PromiseStatus status) {
  return switch (status) {
    PromiseStatus.planned => ChipColors.amber,
    PromiseStatus.inProgress => ChipColors.info,
    PromiseStatus.delayed => ChipColors.red,
    PromiseStatus.done => ChipColors.green,
  };
}

/// چیپ نرم با رنگ برند — معادل برچسب‌های Citizen.
class StatusChip extends StatelessWidget {
  const StatusChip({
    required this.label,
    required this.colors,
    this.icon,
    super.key,
  });

  final String label;
  final ChipColors colors;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: colors.foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: colors.foreground,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

/// چیپ دسته‌بندی ساده.
class CategoryChip extends StatelessWidget {
  const CategoryChip({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.backgroundAccent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w600,
              fontSize: 10.5,
            ),
      ),
    );
  }
}
