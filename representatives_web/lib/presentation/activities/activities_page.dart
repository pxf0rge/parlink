import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/utils/persian_digits.dart';
import 'package:parlink_representatives_web/core/widgets/common.dart';
import 'package:parlink_representatives_web/core/widgets/status_chip.dart';
import 'package:parlink_representatives_web/domain/enums.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';
import 'package:parlink_representatives_web/presentation/activities/activity_detail_page.dart';
import 'package:parlink_representatives_web/presentation/activities/rep_activity_report_compose_page.dart';

class ActivitiesPage extends StatefulWidget {
  const ActivitiesPage({super.key});

  @override
  State<ActivitiesPage> createState() => _ActivitiesPageState();
}

class _ActivitiesPageState extends State<ActivitiesPage> {
  ActivityCategory? _category;
  bool _ready = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    MockStore.instance.ensureActivitiesSynced();
    await MockStore.instance.refreshActivitiesFromServer();
    if (!mounted) return;
    setState(() {
      _ready = true;
      _loading = false;
    });
  }

  Future<void> _openCompose() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const RepActivityReportComposePage(),
      ),
    );
    if (saved == true || saved == null) {
      await MockStore.instance.refreshActivitiesFromServer();
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = MockStore.instance;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('فعالیت‌ها'),
        actions: [
          IconButton(
            tooltip: 'بروزرسانی',
            onPressed: _loading
                ? null
                : () async {
                    setState(() => _loading = true);
                    await MockStore.instance.refreshActivitiesFromServer();
                    if (mounted) setState(() => _loading = false);
                  },
            icon: const Icon(Icons.refresh_rounded),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Center(
              child: Text(
                toPersianNumber(store.activityCount),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCompose,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 2,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'ثبت فعالیت',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (!_ready || _loading) {
            return const Center(child: CircularProgressIndicator());
          }
          return Column(
            children: [
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  itemCount: ActivityCategory.values.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final isAll = index == 0;
                    final category = isAll ? null : ActivityCategory.values[index - 1];
                    final isActive = category == _category;
                    final label = category?.label ?? 'همه';
                    return Material(
                      color: isActive ? AppColors.primary : AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                        side: BorderSide(
                          color: isActive
                              ? AppColors.primary
                              : AppColors.border.withValues(alpha: 0.8),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => setState(() => _category = category),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: Text(
                            label,
                            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                  color: isActive
                                      ? Colors.white
                                      : AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5,
                                ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 4),
              Expanded(child: _buildList(store)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildList(MockStore store) {
    final activities = _category == null
        ? store.activities
        : store.activities
            .where((a) => a.category == _category)
            .toList();

    if (activities.isEmpty) {
      final categoryLabel = _category?.label ?? '';
      return EmptyState(
        icon: Icons.event_busy_rounded,
        title: 'فعالیتی ثبت نشده',
        subtitle: _category == null
            ? 'هنوز فعالیتی ثبت نشده است. اولین فعالیت را ثبت کنید.'
            : 'در دسته «$categoryLabel» فعالیتی وجود ندارد.',
        actionLabel: 'ثبت فعالیت',
        onAction: _openCompose,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      itemCount: activities.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final activity = activities[index];
        return _ActivityCard(
          activity: activity,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ActivityDetailPage(activityId: activity.id),
            ),
          ),
        );
      },
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.activity, required this.onTap});

  final dynamic activity;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = activityCategoryStyle(activity.category);
    final textTheme = Theme.of(context).textTheme;

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: style.bg,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(style.icon, color: style.color, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activity.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        _Meta(
                          icon: Icons.calendar_month_outlined,
                          text: activity.dateLabel,
                        ),
                        if (activity.location.isNotEmpty)
                          _Meta(
                            icon: Icons.location_on_outlined,
                            text: activity.location,
                            maxWidth: 150,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        CategoryChip(label: activity.category.label),
                        if (activity.imageCount > 0) ...[
                          const SizedBox(width: 8),
                          Icon(
                            Icons.photo_library_outlined,
                            size: 14,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${activity.imageCount} تصویر',
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.textMuted,
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_left_rounded,
                color: AppColors.textMuted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({
    required this.icon,
    required this.text,
    this.maxWidth = 170,
  });

  final IconData icon;
  final String text;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.textMuted),
        const SizedBox(width: 4),
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
          ),
        ),
      ],
    );
  }
}
