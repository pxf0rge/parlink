import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/constants/app_assets.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/utils/persian_digits.dart';
import 'package:parlink_representatives_web/core/widgets/common.dart';
import 'package:parlink_representatives_web/core/widgets/status_chip.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';

class ActivityDetailPage extends StatelessWidget {
  const ActivityDetailPage({super.key, required this.activityId});

  final String activityId;

  @override
  Widget build(BuildContext context) {
    final activity = MockStore.instance.activityById(activityId);
    if (activity == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('فعالیت')),
        body: const EmptyState(
          icon: Icons.event_note_rounded,
          title: 'فعالیت یافت نشد',
          subtitle: 'این فعالیت در داده‌های نمایشی وجود ندارد.',
        ),
      );
    }

    final style = activityCategoryStyle(activity.category);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('جزئیات فعالیت'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          // Hero
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [
                  style.color.withValues(alpha: 0.16),
                  style.color.withValues(alpha: 0.05),
                  Colors.white,
                ],
              ),
              border: Border.all(color: style.color.withValues(alpha: 0.18)),
            ),
            child: Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: style.bg,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Icon(style.icon, color: style.color, size: 30),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activity.category.label,
                        style: textTheme.titleMedium?.copyWith(
                          color: style.color,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        activity.dateLabel,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                StatusChip(
                  label: 'ثبت‌شده',
                  colors: ChipColors.primary,
                  icon: Icons.check_rounded,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activity.title,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 6),
                CategoryChip(label: activity.category.label),
                const SizedBox(height: 14),
                const Divider(height: 1, color: AppColors.divider),
                const SizedBox(height: 12),
                _DetailMeta(
                  icon: Icons.calendar_month_outlined,
                  label: 'تاریخ',
                  value: activity.dateLabel,
                ),
                if (activity.timeLabel.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _DetailMeta(
                    icon: Icons.schedule_rounded,
                    label: 'زمان',
                    value: activity.timeLabel,
                  ),
                ],
                if (activity.location.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _DetailMeta(
                    icon: Icons.location_on_outlined,
                    label: 'مکان',
                    value: activity.location,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'توضیحات',
                  style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  activity.description,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.9,
                  ),
                ),
              ],
            ),
          ),
          if (activity.imageCount > 0) ...[
            const SizedBox(height: 14),
            InfoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'تصاویر (${toPersianNumber(activity.imageCount)})',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 96,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: activity.imageCount.clamp(1, 6),
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        if (activity.imageKey == 'majlis' && index == 0) {
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.asset(
                              AppAssets.majlisPhoto,
                              width: 128,
                              fit: BoxFit.cover,
                            ),
                          );
                        }
                        return _PlaceholderImage(index: index);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailMeta extends StatelessWidget {
  const _DetailMeta({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: AppColors.backgroundAccent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 17, color: AppColors.primaryDark),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 10.5,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlaceholderImage extends StatelessWidget {
  const _PlaceholderImage({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    const icons = [
      Icons.photo_camera_outlined,
      Icons.landscape_outlined,
      Icons.groups_outlined,
      Icons.location_city_outlined,
      Icons.emoji_events_outlined,
      Icons.business_outlined,
    ];
    return Container(
      width: 128,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryLight.withValues(alpha: 0.16),
            AppColors.secondary.withValues(alpha: 0.1),
          ],
        ),
      ),
      child: Icon(
        icons[index % icons.length],
        color: AppColors.primary.withValues(alpha: 0.6),
        size: 30,
      ),
    );
  }
}
