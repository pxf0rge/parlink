import 'package:flutter/material.dart';
import 'package:parlink/core/datetime/jalali_dates.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/features/representatives/data/representatives_repository.dart';
import 'package:parlink/features/representatives/domain/models/rep_post.dart';
import 'package:parlink/features/representatives/presentation/widgets/rich_body_view.dart';

class RepActivityReportDetailPage extends StatefulWidget {
  const RepActivityReportDetailPage({required this.post, super.key});

  final RepPost post;

  @override
  State<RepActivityReportDetailPage> createState() =>
      _RepActivityReportDetailPageState();
}

class _RepActivityReportDetailPageState
    extends State<RepActivityReportDetailPage> {
  final _repo = RepresentativesRepository();
  late RepPost _post;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _post = widget.post;
  }

  Future<void> _toggleNotify() async {
    setState(() => _busy = true);
    try {
      final subscribed = await _repo.toggleFollowupSubscribe(_post.id);
      if (!mounted) return;
      setState(() {
        _post = _post.copyWith(followupSubscribed: subscribed);
        _busy = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            subscribed
                ? 'از ادامه این پیگیری باخبر می‌شوید.'
                : 'خبررسانی لغو شد.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('ثبت خبررسانی ناموفق بود.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = _post;
    final isReport = post.channel == 'report';
    final title = (post.title ?? '').trim().isNotEmpty
        ? post.title!.trim()
        : (isReport ? 'گزارش' : 'فعالیت');
    final accent = isReport ? AppColors.accent : AppColors.moduleTeal;
    final icon = isReport ? ParlinkIcons.chart : ParlinkIcons.calendar;
    final topic = (post.topic ?? '').trim();
    final dateLabel = _formatDate(post.createdAt);
    final status = post.activityStatusLabel;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 168,
            backgroundColor: AppColors.background,
            foregroundColor: AppColors.primaryDark,
            flexibleSpace: FlexibleSpaceBar(
              background: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [
                      accent.withValues(alpha: 0.24),
                      AppColors.background,
                      const Color(0xFFE3F0FA),
                    ],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 56, 20, 18),
                    child: Align(
                      alignment: Alignment.bottomRight,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(icon, size: 18, color: accent),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: accent.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  post.activityCategoryLabel,
                                  style: textTheme.labelSmall?.copyWith(
                                    color: accent,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (status.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF3CD),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    status,
                                    style: textTheme.labelSmall?.copyWith(
                                      color: const Color(0xFF8A6A00),
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            title,
                            style: textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w900,
                              color: AppColors.primaryDark,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (topic.isNotEmpty || dateLabel != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.border.withValues(alpha: 0.85),
                        ),
                      ),
                      child: Row(
                        children: [
                          if (topic.isNotEmpty)
                            Expanded(
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.sell_outlined,
                                    size: 16,
                                    color: accent,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      topic,
                                      style: textTheme.labelLarge?.copyWith(
                                        color: accent,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (dateLabel != null) ...[
                            const Icon(
                              Icons.schedule_rounded,
                              size: 15,
                              color: AppColors.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              dateLabel,
                              style: textTheme.labelMedium?.copyWith(
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.border.withValues(alpha: 0.8),
                      ),
                    ),
                    child: RichBodyView(body: post.body),
                  ),
                  if (post.timeline.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _TimelineCard(steps: post.timeline),
                  ],
                  if ((post.attachmentLabel ?? '').trim().isNotEmpty ||
                      (post.attachmentUrl ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 14),
                    _AttachmentCard(
                      label: (post.attachmentLabel ?? 'پیوست گزارش').trim(),
                      url: post.attachmentUrl,
                    ),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _toggleNotify,
                      icon: Icon(
                        post.followupSubscribed
                            ? Icons.notifications_active_rounded
                            : Icons.notifications_none_rounded,
                      ),
                      label: Text(
                        post.followupSubscribed
                            ? 'خبررسانی فعال است'
                            : 'خبرم کن',
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'از ادامهٔ این پیگیری باخبر شوید',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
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
    return JalaliDates.format(parsed.toLocal());
  }
}

class _TimelineCard extends StatelessWidget {
  const _TimelineCard({required this.steps});

  final List<Map<String, dynamic>> steps;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'روند پیگیری',
            style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < steps.length; i++) ...[
            _TimelineStep(
              title: '${steps[i]['title'] ?? steps[i]['label'] ?? ''}',
              status: '${steps[i]['status'] ?? ''}',
              isLast: i == steps.length - 1,
            ),
          ],
        ],
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  const _TimelineStep({
    required this.title,
    required this.status,
    required this.isLast,
  });

  final String title;
  final String status;
  final bool isLast;

  String get _label {
    final s = status.trim().toLowerCase();
    switch (s) {
      case 'done':
      case 'completed':
      case 'finished':
      case 'انجام شد':
        return 'انجام شد';
      case 'in_progress':
      case 'inprogress':
      case 'in progress':
      case 'progress':
      case 'doing':
      case 'در حال پیگیری':
        return 'در حال پیگیری';
      case 'waiting':
      case 'pending':
      case 'در انتظار':
      case 'در انتظار پاسخ':
        return 'در انتظار پاسخ';
      case 'held':
      case 'برگزار شد':
        return 'برگزار شد';
      case 'published':
      case 'گزارش منتشر شد':
        return 'گزارش منتشر شد';
      case 'cancelled':
      case 'canceled':
      case 'لغو شد':
        return 'لغو شد';
      case 'rejected':
      case 'رد شد':
        return 'رد شد';
      default:
        return status;
    }
  }

  Color get _color {
    final s = status.trim().toLowerCase();
    switch (s) {
      case 'done':
      case 'completed':
      case 'finished':
      case 'held':
      case 'published':
      case 'انجام شد':
      case 'برگزار شد':
      case 'گزارش منتشر شد':
        return const Color(0xFF1B8A5A);
      case 'in_progress':
      case 'inprogress':
      case 'in progress':
      case 'progress':
      case 'doing':
      case 'در حال پیگیری':
        return const Color(0xFFC9A227);
      case 'cancelled':
      case 'canceled':
      case 'rejected':
      case 'لغو شد':
      case 'رد شد':
        return const Color(0xFFDC2626);
      case 'waiting':
      case 'pending':
      case 'در انتظار':
      case 'در انتظار پاسخ':
      default:
        return const Color(0xFF8E8E93);
    }
  }

  IconData get _icon {
    final s = status.trim().toLowerCase();
    switch (s) {
      case 'done':
      case 'completed':
      case 'finished':
      case 'held':
      case 'published':
      case 'انجام شد':
      case 'برگزار شد':
      case 'گزارش منتشر شد':
        return Icons.check_circle_rounded;
      case 'in_progress':
      case 'inprogress':
      case 'in progress':
      case 'progress':
      case 'doing':
      case 'در حال پیگیری':
        return Icons.schedule_rounded;
      case 'cancelled':
      case 'canceled':
      case 'rejected':
      case 'لغو شد':
      case 'رد شد':
        return Icons.cancel_rounded;
      case 'waiting':
      case 'pending':
      case 'در انتظار':
      case 'در انتظار پاسخ':
      default:
        return Icons.hourglass_empty_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _color;
    final label = _label;
    final icon = _icon;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Icon(
                icon,
                color: color,
                size: 22,
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: AppColors.primary.withValues(alpha: 0.35),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AttachmentCard extends StatelessWidget {
  const _AttachmentCard({required this.label, this.url});

  final String label;
  final String? url;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.picture_as_pdf_outlined,
            color: AppColors.primaryDark,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if ((url ?? '').trim().isNotEmpty)
            TextButton(onPressed: () {}, child: const Text('مشاهده')),
        ],
      ),
    );
  }
}
