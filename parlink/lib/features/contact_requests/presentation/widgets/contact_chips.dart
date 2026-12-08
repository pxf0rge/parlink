import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/contact_requests/domain/contact_request.dart';

class ChipStyle {
  const ChipStyle(this.foreground, this.background);

  final Color foreground;
  final Color background;
}

ChipStyle contactPriorityStyle(ContactPriority priority) {
  return switch (priority) {
    ContactPriority.normal =>
      const ChipStyle(AppColors.textSecondary, Color(0xFFEFF2F3)),
    ContactPriority.important =>
      const ChipStyle(Color(0xFF9A6A00), Color(0xFFFDF1DA)),
    ContactPriority.urgent =>
      const ChipStyle(Color(0xFFC24E44), Color(0xFFFCEBEA)),
  };
}

ChipStyle contactStatusStyle(ContactRequestStatus status) {
  return switch (status) {
    ContactRequestStatus.pendingReview =>
      const ChipStyle(Color(0xFF9A6A00), Color(0xFFFDF1DA)),
    ContactRequestStatus.underReview =>
      const ChipStyle(Color(0xFF1B6FC2), Color(0xFFE3EEFB)),
    ContactRequestStatus.accepted =>
      const ChipStyle(Color(0xFF2E7D4F), Color(0xFFE9F6EE)),
    ContactRequestStatus.needsInfo =>
      const ChipStyle(Color(0xFF7A4FB8), Color(0xFFF2EAFB)),
    ContactRequestStatus.rejected =>
      const ChipStyle(Color(0xFFC24E44), Color(0xFFFCEBEA)),
    ContactRequestStatus.done =>
      const ChipStyle(AppColors.textSecondary, Color(0xFFEFF2F3)),
  };
}

class ContactChip extends StatelessWidget {
  const ContactChip({
    required this.label,
    required this.style,
    this.icon,
    super.key,
  });

  final String label;
  final ChipStyle style;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: style.foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: style.foreground,
                  fontWeight: FontWeight.w700,
                  fontSize: 11.5,
                ),
          ),
        ],
      ),
    );
  }
}
