import 'package:flutter/material.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/widgets/feature_image.dart';
import 'package:parlink_representatives/domain/enums.dart';

/// عنوان بخش‌ها — دقیقاً مطابق Citizen.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required this.title,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
        if (actionLabel != null)
          InkWell(
            onTap: onAction,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Text(
                actionLabel!,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
          ),
      ],
    );
  }
}

/// کارت گروه — هم‌خانواده با Citizen (_SettingsGroup).
class GroupCard extends StatelessWidget {
  const GroupCard({
    required this.child,
    this.padding = EdgeInsets.zero,
    this.onTap,
    this.semanticsIdentifier,
    this.semanticLabel,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final String? semanticsIdentifier;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final cardWidget = Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );

    if (semanticsIdentifier != null || semanticLabel != null) {
      return Semantics(
        identifier: semanticsIdentifier,
        label: semanticLabel,
        button: onTap != null,
        enabled: onTap != null,
        child: cardWidget,
      );
    }

    return cardWidget;
  }
}

/// ردیف تنظیمات/اقدام (آیکون + عنوان + زیرعنوان + فلش).
class ActionTile extends StatelessWidget {
  const ActionTile({
    required this.title,
    required this.onTap,
    this.icon,
    this.asset,
    this.subtitle,
    this.trailing,
    this.destructive = false,
    this.showDivider = true,
    this.accent,
    this.semanticsIdentifier,
    this.semanticLabel,
    super.key,
  }) : assert(icon != null || asset != null);

  final IconData? icon;
  final String? asset;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;
  final bool showDivider;
  final Color? accent;
  final String? semanticsIdentifier;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final effectiveAccent =
        destructive ? AppColors.error : (accent ?? AppColors.primary);
    final rowContent = Column(
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: effectiveAccent.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Center(
                      child: asset != null
                          ? FeatureImage(asset: asset!, size: 26)
                          : Icon(icon, color: effectiveAccent, size: 21),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: destructive
                                        ? AppColors.error
                                        : AppColors.textPrimary,
                                  ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppColors.textSecondary,
                                      height: 1.4,
                                    ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 8),
                    trailing!,
                  ],
                  if (onTap != null) ...[
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_left_rounded,
                      color: AppColors.textMuted,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          const Divider(height: 1, indent: 68, color: AppColors.divider),
      ],
    );

    if (semanticsIdentifier != null || semanticLabel != null) {
      return Semantics(
        identifier: semanticsIdentifier,
        label: semanticLabel ?? title,
        button: onTap != null,
        enabled: onTap != null,
        child: rowContent,
      );
    }

    return rowContent;
  }
}

/// حالت‌های بارگذاری/خطا/خالی برای لیست‌ها.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.07),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 34, color: AppColors.primaryLight),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.6,
                  ),
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 16),
              FilledButton.tonal(
                onPressed: onAction,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                  foregroundColor: AppColors.primaryDark,
                ),
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// دیالوگ تأیید استاندارد.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'تأیید',
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message, style: const TextStyle(height: 1.7)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('انصراف'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: TextButton.styleFrom(
            foregroundColor: destructive ? AppColors.error : AppColors.primary,
          ),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

/// شیت پایین با چند گزینه.
class SheetOption {
  const SheetOption({
    required this.label,
    this.icon,
    this.destructive = false,
    this.selected = false,
    this.value,
    this.subtitle,
  });

  final String label;
  final String? subtitle;
  final IconData? icon;
  final bool destructive;
  final bool selected;

  /// مقدار بازگشتی (پیش‌فرض: خود [label])
  final Object? value;
}

Future<T?> showOptionSheet<T>(
  BuildContext context, {
  required String title,
  required List<SheetOption> options,
}) async {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (context) {
      return SafeArea(
        child: Container(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final option in options)
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                        leading: option.icon == null
                            ? null
                            : Icon(
                                option.icon,
                                color: option.destructive
                                    ? AppColors.error
                                    : option.selected
                                        ? AppColors.primary
                                        : AppColors.textSecondary,
                              ),
                        title: Text(
                          option.label,
                          style: TextStyle(
                            color: option.destructive
                                ? AppColors.error
                                : option.selected
                                    ? AppColors.primary
                                    : AppColors.textPrimary,
                            fontWeight: option.selected
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                        subtitle: option.subtitle == null
                            ? null
                            : Text(
                                option.subtitle!,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: AppColors.textMuted),
                              ),
                        trailing: option.selected
                            ? const Icon(
                                Icons.check_rounded,
                                color: AppColors.primary,
                              )
                            : null,
                        onTap: () =>
                            Navigator.of(context).pop(option.value ?? option.label),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// رنگ/آیکون دسته‌بندی فعالیت.
({IconData icon, Color color, Color bg}) activityCategoryStyle(ActivityCategory category) {
  return switch (category) {
    ActivityCategory.parliamentary => (
        icon: Icons.account_balance_rounded,
        color: const Color(0xFF1B6FC2),
        bg: const Color(0xFFE3EEFB),
      ),
    ActivityCategory.sessions => (
        icon: Icons.event_rounded,
        color: const Color(0xFF008F82),
        bg: const Color(0xFFE3F5F2),
      ),
    ActivityCategory.visits => (
        icon: Icons.travel_explore_rounded,
        color: const Color(0xFF9A6A00),
        bg: const Color(0xFFFDF1DA),
      ),
    ActivityCategory.speeches => (
        icon: Icons.campaign_rounded,
        color: const Color(0xFF7A4FB8),
        bg: const Color(0xFFF2EAFB),
      ),
    ActivityCategory.meetings => (
        icon: Icons.groups_rounded,
        color: const Color(0xFF2E7D4F),
        bg: const Color(0xFFE9F6EE),
      ),
    ActivityCategory.constituency => (
        icon: Icons.map_rounded,
        color: const Color(0xFFC24E44),
        bg: const Color(0xFFFCEBEA),
      ),
  };
}

void showToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// قاب نرم برای محتوای متنی در صفحه جزئیات.
class InfoCard extends StatelessWidget {
  const InfoCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}
