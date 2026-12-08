import 'package:flutter/material.dart';
import 'package:parlink/core/datetime/jalali_dates.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/app_cached_image.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/features/representatives/data/representatives_repository.dart';
import 'package:parlink/features/representatives/domain/models/rep_post.dart';
import 'package:parlink/features/representatives/domain/models/rich_body.dart';
import 'package:parlink/features/representatives/presentation/pages/rep_activity_report_detail_page.dart';

/// فهرست گزارش‌ها و فعالیت‌های واقعی نماینده.
class RepresentativeActivityReportsPage extends StatefulWidget {
  const RepresentativeActivityReportsPage({
    required this.representativeName,
    this.repUserId,
    super.key,
  });

  final String representativeName;
  final int? repUserId;

  @override
  State<RepresentativeActivityReportsPage> createState() =>
      _RepresentativeActivityReportsPageState();
}

class _RepresentativeActivityReportsPageState
    extends State<RepresentativeActivityReportsPage>
    with SingleTickerProviderStateMixin {
  final _repo = RepresentativesRepository();
  late final TabController _tabs;
  List<RepPost> _activities = const [];
  List<RepPost> _reports = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this);
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging) setState(() {});
    });
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final id = widget.repUserId;
    if (id == null || id <= 0) {
      setState(() {
        _loading = false;
        _error = 'این نماینده هنوز صفحه فعال در پارلینک ندارد.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _repo.fetchActivityReports(id);
      if (!mounted) return;
      setState(() {
        _activities = data.activities;
        _reports = data.reports;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'بارگذاری گزارش‌ها ناموفق بود.';
        _loading = false;
      });
    }
  }

  void _open(RepPost post) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RepActivityReportDetailPage(post: post),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverAppBar(
            pinned: true,
            expandedHeight: 148,
            backgroundColor: AppColors.background,
            foregroundColor: AppColors.primaryDark,
            flexibleSpace: FlexibleSpaceBar(
              background: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [
                      Color(0xFFD9F0ED),
                      AppColors.background,
                      Color(0xFFE8F1FA),
                    ],
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 52, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'گزارش فعالیت‌ها و جلسات',
                          style: textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w900,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.representativeName,
                          style: textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: _SegmentedTabs(
                controller: _tabs,
                activitiesCount: _activities.length,
                reportsCount: _reports.length,
              ),
            ),
          ),
        ],
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _ErrorState(
                    message: _error!,
                    onRetry: widget.repUserId != null ? _load : null,
                  )
                : TabBarView(
                    controller: _tabs,
                    children: [
                      _ReportList(
                        items: _activities,
                        emptyTitle: 'هنوز فعالیتی نیست',
                        emptySubtitle:
                            'بازدیدها، جلسات و نشست‌های نماینده اینجا می‌آید.',
                        accent: AppColors.moduleTeal,
                        icon: ParlinkIcons.calendar,
                        channelLabel: 'فعالیت',
                        onOpen: _open,
                        onRefresh: _load,
                      ),
                      _ReportList(
                        items: _reports,
                        emptyTitle: 'هنوز گزارشی نیست',
                        emptySubtitle:
                            'صورتجلسات و گزارش‌های عملکرد اینجا نمایش داده می‌شود.',
                        accent: AppColors.accent,
                        icon: ParlinkIcons.chart,
                        channelLabel: 'گزارش',
                        onOpen: _open,
                        onRefresh: _load,
                      ),
                    ],
                  ),
      ),
    );
  }
}

class _SegmentedTabs extends StatelessWidget {
  const _SegmentedTabs({
    required this.controller,
    required this.activitiesCount,
    required this.reportsCount,
  });

  final TabController controller;
  final int activitiesCount;
  final int reportsCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border.withValues(alpha: 0.8)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegTab(
              label: 'فعالیت‌ها',
              count: activitiesCount,
              selected: controller.index == 0,
              accent: AppColors.moduleTeal,
              icon: ParlinkIcons.calendar,
              onTap: () => controller.animateTo(0),
            ),
          ),
          Expanded(
            child: _SegTab(
              label: 'گزارش‌ها',
              count: reportsCount,
              selected: controller.index == 1,
              accent: AppColors.accent,
              icon: ParlinkIcons.chart,
              onTap: () => controller.animateTo(1),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegTab extends StatelessWidget {
  const _SegTab({
    required this.label,
    required this.count,
    required this.selected,
    required this.accent,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final Color accent;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? accent.withValues(alpha: 0.14) : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: selected
                ? Border.all(color: accent.withValues(alpha: 0.35))
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? accent : AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: selected ? accent : AppColors.textSecondary,
                    ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: selected
                      ? accent.withValues(alpha: 0.18)
                      : AppColors.backgroundAccent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  toPersianNumber(count),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: selected ? accent : AppColors.textMuted,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, this.onRetry});

  final String message;
  final Future<void> Function()? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.moduleRose.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                color: AppColors.moduleRose,
                size: 30,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onRetry, child: const Text('تلاش مجدد')),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReportList extends StatelessWidget {
  const _ReportList({
    required this.items,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.accent,
    required this.icon,
    required this.channelLabel,
    required this.onOpen,
    required this.onRefresh,
  });

  final List<RepPost> items;
  final String emptyTitle;
  final String emptySubtitle;
  final Color accent;
  final IconData icon;
  final String channelLabel;
  final ValueChanged<RepPost> onOpen;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(24, 56, 24, 32),
          children: [
            Center(
              child: Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      accent.withValues(alpha: 0.18),
                      accent.withValues(alpha: 0.06),
                    ],
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 36, color: accent),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              emptyTitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              emptySubtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textMuted,
                    height: 1.55,
                  ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = items[index];
          return _ActivityReportCard(
            post: item,
            accent: accent,
            icon: icon,
            channelLabel: channelLabel,
            onTap: () => onOpen(item),
          );
        },
      ),
    );
  }
}

class _ActivityReportCard extends StatelessWidget {
  const _ActivityReportCard({
    required this.post,
    required this.accent,
    required this.icon,
    required this.channelLabel,
    required this.onTap,
  });

  final RepPost post;
  final Color accent;
  final IconData icon;
  final String channelLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final title = (post.title ?? '').trim().isNotEmpty
        ? post.title!.trim()
        : 'بدون عنوان';
    final preview = RichBodyCodec.plainPreview(post.body, max: 110);
    final imageUrl = RichBodyCodec.firstImageUrl(post.body) ?? post.mediaUrl;
    final images = RichBodyCodec.imageCount(post.body);
    final topic = (post.topic ?? '').trim();
    final dateLabel = _formatDate(post.createdAt);

    return SurfaceCard(
      glass: false,
      padding: EdgeInsets.zero,
      radius: 20,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (imageUrl != null && imageUrl.trim().isNotEmpty)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AppCachedNetworkImage(
                      imageUrl: imageUrl,
                      fit: BoxFit.cover,
                      errorWidget: Container(
                        color: accent.withValues(alpha: 0.1),
                        alignment: Alignment.center,
                        child: Icon(icon, color: accent, size: 32),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      right: 10,
                      child: _Chip(
                        label: channelLabel,
                        color: accent,
                        filled: true,
                      ),
                    ),
                    if (images > 1)
                      Positioned(
                        bottom: 10,
                        left: 10,
                        child: _Chip(
                          label:
                              '${toPersianNumber(images)} تصویر',
                          color: Colors.black87,
                          filled: true,
                          lightText: true,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              14,
              imageUrl != null ? 12 : 14,
              14,
              14,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (imageUrl == null || imageUrl.trim().isEmpty) ...[
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          accent.withValues(alpha: 0.2),
                          accent.withValues(alpha: 0.08),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: accent, size: 22),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (imageUrl == null || imageUrl.trim().isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: _Chip(label: channelLabel, color: accent),
                        ),
                      Text(
                        title,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          height: 1.35,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (preview.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          preview,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          if (topic.isNotEmpty) ...[
                            Flexible(
                              child: _Chip(label: topic, color: accent),
                            ),
                            const SizedBox(width: 8),
                          ],
                          if (dateLabel != null)
                            Text(
                              dateLabel,
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          const Spacer(),
                          Icon(
                            Icons.chevron_left_rounded,
                            size: 20,
                            color: accent.withValues(alpha: 0.7),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String? _formatDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return toPersianDigits(raw);
    final local = parsed.toLocal();
    final now = DateTime.now();
    final diff = now.difference(local);
    if (diff.inMinutes < 60) {
      final m = diff.inMinutes.clamp(1, 59);
      return '${toPersianNumber(m)} دقیقه پیش';
    }
    if (diff.inHours < 24) {
      return '${toPersianNumber(diff.inHours)} ساعت پیش';
    }
    if (diff.inDays < 7) {
      return '${toPersianNumber(diff.inDays)} روز پیش';
    }
    return JalaliDates.format(local);
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.color,
    this.filled = false,
    this.lightText = false,
  });

  final String label;
  final Color color;
  final bool filled;
  final bool lightText;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: filled
            ? (lightText ? Colors.black.withValues(alpha: 0.55) : color)
            : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: filled || lightText
                  ? Colors.white
                  : color,
              fontWeight: FontWeight.w800,
            ),
      ),
    );
  }
}
