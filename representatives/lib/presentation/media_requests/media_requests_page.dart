import 'package:flutter/material.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/utils/persian_digits.dart';
import 'package:parlink_representatives/core/widgets/common.dart';
import 'package:parlink_representatives/domain/models/media_interview.dart';
import 'package:parlink_representatives/domain/store/mock_store.dart';

/// «صندوق رسانه‌ها» — رسانه‌های تأییدشده از اپ شهروندان درخواست مصاحبه
/// (حضوری/تلفنی/برخط/مکتوب) می‌دهند؛ پس از تأیید شما، رسانه می‌تواند
/// مصاحبه را منتشر کند.
class MediaRequestsPage extends StatelessWidget {
  const MediaRequestsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = MockStore.instance;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        title: const Text('درخواست‌های رسانه‌ها'),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final requests = store.mediaInterviews;
          if (requests.isEmpty) {
            return const EmptyState(
              icon: Icons.mic_none_rounded,
              title: 'درخواستی نیست',
              subtitle: 'درخواست‌های مصاحبه رسانه‌های تأییدشده اینجا می‌آید.',
            );
          }
          final openCount = requests.where((m) => m.status.isOpen).length;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    Text(
                      '${toPersianNumber(requests.length)} درخواست',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    if (openCount > 0) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF9A6A00).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${toPersianNumber(openCount)} در انتظار بررسی',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: const Color(0xFF9A6A00),
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              for (final req in requests)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: MediaRequestCard(request: req),
                ),
            ],
          );
        },
      ),
    );
  }
}

Color _mediaStatusColor(MediaInterviewState status) => switch (status) {
      MediaInterviewState.pending => const Color(0xFF9A6A00),
      MediaInterviewState.approved => const Color(0xFF2E7D4F),
      MediaInterviewState.scheduled => AppColors.secondary,
      MediaInterviewState.published => AppColors.primary,
      MediaInterviewState.rejected => AppColors.error,
    };

class MediaRequestCard extends StatelessWidget {
  const MediaRequestCard({super.key, required this.request});

  final MediaInterviewIncoming request;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final statusColor = _mediaStatusColor(request.status);

    return GroupCard(
      padding: const EdgeInsets.all(14),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => MediaRequestDetailPage(requestId: request.id),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFF0F766E).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.mic_rounded,
                  color: Color(0xFF0F766E),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.mediaName,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${request.mediaTypeLabel} · مصاحبه ${request.kind.label}',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  request.status.label,
                  style: textTheme.labelSmall?.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            request.subject,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textPrimary,
              height: 1.6,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (request.questions.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              request.questions,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                height: 1.6,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 15,
                color: AppColors.textMuted,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  request.appointmentLabel.isNotEmpty
                      ? 'زمان: ${request.appointmentLabel}'
                      : 'زمان پیشنهادی: ${request.preferredLabel.isEmpty ? '—' : request.preferredLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                request.createdAtLabel,
                style:
                    textTheme.labelSmall?.copyWith(color: AppColors.textMuted),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.chevron_left_rounded,
                size: 18,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// صفحه جزئیات کامل درخواست مصاحبه رسانه + پنل حرفه‌ای تأیید، زمان‌بندی و رد.
class MediaRequestDetailPage extends StatefulWidget {
  const MediaRequestDetailPage({required this.requestId, super.key});

  final String requestId;

  @override
  State<MediaRequestDetailPage> createState() => _MediaRequestDetailPageState();
}

class _MediaRequestDetailPageState extends State<MediaRequestDetailPage> {
  bool _busy = false;

  Future<void> _approve(MediaInterviewIncoming request) async {
    setState(() => _busy = true);
    final ok = await MockStore.instance.approveMediaInterview(request.id);
    if (!mounted) return;
    setState(() => _busy = false);
    showToast(
      context,
      ok
          ? 'درخواست تأیید شد؛ رسانه می‌تواند مصاحبه را هماهنگ کند.'
          : 'ثبت تأیید ناموفق بود. دوباره تلاش کنید.',
    );
  }

  Future<void> _schedule(MediaInterviewIncoming request) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => _MediaScheduleSheet(
        initialValue: request.appointmentLabel.isNotEmpty
            ? request.appointmentLabel
            : request.preferredLabel,
      ),
    );
    if (picked == null || picked.trim().isEmpty || !mounted) return;
    setState(() => _busy = true);
    final ok = await MockStore.instance.approveMediaInterview(
      request.id,
      appointmentLabel: picked.trim(),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    showToast(
      context,
      ok ? 'زمان مصاحبه ثبت و به رسانه اعلام شد.' : 'ثبت زمان ناموفق بود.',
    );
  }

  Future<void> _reject(MediaInterviewIncoming request) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => const _MediaRejectDialog(),
    );
    if (reason == null || reason.trim().isEmpty || !mounted) return;
    setState(() => _busy = true);
    final ok = await MockStore.instance.rejectMediaInterview(
      request.id,
      note: reason.trim(),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    showToast(
      context,
      ok ? 'درخواست با ذکر دلیل رد شد.' : 'رد درخواست ناموفق بود.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = MockStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final request = store.mediaInterviews
            .where((m) => m.id == widget.requestId)
            .firstOrNull;
        if (request == null) {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(title: const Text('جزئیات درخواست رسانه')),
            body: const EmptyState(
              icon: Icons.mic_off_outlined,
              title: 'درخواست یافت نشد',
              subtitle: 'ممکن است این درخواست حذف یا به‌روزرسانی شده باشد.',
            ),
          );
        }

        final textTheme = Theme.of(context).textTheme;
        final statusColor = _mediaStatusColor(request.status);
        final canScheduleOrReject = request.status.isOpen ||
            request.status == MediaInterviewState.approved ||
            request.status == MediaInterviewState.scheduled;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            foregroundColor: AppColors.textPrimary,
            title: const Text('جزئیات درخواست رسانه'),
          ),
          bottomNavigationBar: canScheduleOrReject
              ? SafeArea(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      border: Border(top: BorderSide(color: AppColors.border)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (request.status.isOpen) ...[
                          Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 46,
                                  child: FilledButton.icon(
                                    onPressed:
                                        _busy ? null : () => _approve(request),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.check_circle_outline_rounded,
                                      size: 18,
                                    ),
                                    label: const Text(
                                      'تأیید درخواست',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: SizedBox(
                                  height: 46,
                                  child: FilledButton.tonalIcon(
                                    onPressed:
                                        _busy ? null : () => _schedule(request),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.secondary
                                          .withValues(alpha: 0.14),
                                      foregroundColor: AppColors.secondary,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.event_available_rounded,
                                      size: 18,
                                    ),
                                    label: const Text(
                                      'تعیین زمان',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            height: 42,
                            child: OutlinedButton.icon(
                              onPressed:
                                  _busy ? null : () => _reject(request),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.error,
                                side: const BorderSide(color: AppColors.error),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              icon: const Icon(Icons.cancel_outlined, size: 18),
                              label: const Text(
                                'رد درخواست با ذکر دلیل',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ] else ...[
                          Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: 46,
                                  child: FilledButton.icon(
                                    onPressed:
                                        _busy ? null : () => _schedule(request),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.secondary,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    icon: const Icon(
                                      Icons.edit_calendar_rounded,
                                      size: 18,
                                    ),
                                    label: const Text(
                                      'تغییر زمان مصاحبه',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: SizedBox(
                                  height: 46,
                                  child: OutlinedButton.icon(
                                    onPressed:
                                        _busy ? null : () => _reject(request),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: AppColors.error,
                                      side: const BorderSide(
                                          color: AppColors.error),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    icon: const Icon(Icons.cancel_outlined,
                                        size: 18),
                                    label: const Text(
                                      'لغو و رد',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w800),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              : null,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              GroupCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F766E)
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: const Icon(
                            Icons.mic_rounded,
                            color: Color(0xFF0F766E),
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                request.mediaName,
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${request.mediaTypeLabel} · ثبت ${request.createdAtLabel}',
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _DetailBadge(
                          icon: Icons.circle,
                          iconSize: 8,
                          label: request.status.label,
                          color: statusColor,
                        ),
                        _DetailBadge(
                          icon: Icons.record_voice_over_outlined,
                          iconSize: 15,
                          label: 'نوع مصاحبه: ${request.kind.label}',
                          color: const Color(0xFF0F766E),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'موضوع مصاحبه',
                      style: textTheme.labelMedium?.copyWith(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SelectableText(
                      request.subject,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.6,
                      ),
                    ),
                    if (request.questions.isNotEmpty) ...[
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Divider(height: 1, color: AppColors.divider),
                      ),
                      Text(
                        'محورها و پرسش‌های رسانه',
                        style: textTheme.labelMedium?.copyWith(
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      SelectableText(
                        request.questions,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.75,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'زمان‌بندی و هماهنگی',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _ScheduleRow(
                      icon: Icons.schedule_rounded,
                      color: AppColors.textSecondary,
                      label: 'زمان پیشنهادی رسانه',
                      value: request.preferredLabel.isEmpty
                          ? 'تعیین نشده'
                          : request.preferredLabel,
                    ),
                    if (request.appointmentLabel.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      _ScheduleRow(
                        icon: Icons.event_available_rounded,
                        color: const Color(0xFF2E7D4F),
                        label: 'زمان تاییدشده دفتر',
                        value: request.appointmentLabel,
                        highlight: true,
                      ),
                    ],
                  ],
                ),
              ),
              if (request.note.isNotEmpty) ...[
                const SizedBox(height: 12),
                InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            request.status == MediaInterviewState.rejected
                                ? Icons.info_outline_rounded
                                : Icons.notes_rounded,
                            size: 18,
                            color: request.status == MediaInterviewState.rejected
                                ? AppColors.error
                                : AppColors.primary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            request.status == MediaInterviewState.rejected
                                ? 'دلیل رد درخواست'
                                : 'یادداشت دفتر',
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color:
                                  request.status == MediaInterviewState.rejected
                                      ? AppColors.error
                                      : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        request.note,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.7,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _DetailBadge extends StatelessWidget {
  const _DetailBadge({
    required this.icon,
    required this.iconSize,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final double iconSize;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: iconSize, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleRow extends StatelessWidget {
  const _ScheduleRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highlight
            ? const Color(0xFF2E7D4F).withValues(alpha: 0.08)
            : AppColors.backgroundAccent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: textTheme.bodyMedium?.copyWith(
                    color: highlight ? const Color(0xFF2E7D4F) : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MediaScheduleSheet extends StatefulWidget {
  const _MediaScheduleSheet({required this.initialValue});

  final String initialValue;

  @override
  State<_MediaScheduleSheet> createState() => _MediaScheduleSheetState();
}

class _MediaScheduleSheetState extends State<_MediaScheduleSheet> {
  late final TextEditingController _controller;

  static const _presets = <String>[
    'فردا ساعت ۱۰:۰۰',
    'فردا ساعت ۱۶:۰۰',
    'چهارشنبه ساعت ۱۱:۰۰',
    'شنبه آینده ساعت ۰۹:۳۰',
  ];

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'تعیین یا تغییر زمان مصاحبه',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            'یکی از زمان‌های پیشنهادی را انتخاب کنید یا زمان دقیق را بنویسید:',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _presets.map((preset) {
              return ActionChip(
                label: Text(preset),
                backgroundColor: AppColors.backgroundAccent,
                side: const BorderSide(color: AppColors.border),
                onPressed: () {
                  _controller.text = preset;
                  _controller.selection = TextSelection.fromPosition(
                    TextPosition(offset: preset.length),
                  );
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'زمان مصاحبه',
              hintText: 'مثلاً: سه‌شنبه ۲۴ شهریور ساعت ۱۰:۳۰ — دفتر تهران',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('انصراف'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: () {
                    final text = _controller.text.trim();
                    if (text.isEmpty) return;
                    Navigator.pop(context, text);
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'ثبت زمان و تأیید',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MediaRejectDialog extends StatefulWidget {
  const _MediaRejectDialog();

  @override
  State<_MediaRejectDialog> createState() => _MediaRejectDialogState();
}

class _MediaRejectDialogState extends State<_MediaRejectDialog> {
  final _controller = TextEditingController();
  bool _showError = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('رد درخواست مصاحبه'),
      content: TextField(
        controller: _controller,
        maxLines: 3,
        autofocus: true,
        onChanged: (_) {
          if (_showError) setState(() => _showError = false);
        },
        decoration: InputDecoration(
          hintText: 'دلیل رد یا عدم امکان مصاحبه را بنویسید…',
          errorText: _showError ? 'نوشتن دلیل رد الزامی است' : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('انصراف'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          onPressed: () {
            final text = _controller.text.trim();
            if (text.isEmpty) {
              setState(() => _showError = true);
              return;
            }
            Navigator.pop(context, text);
          },
          child: const Text('ثبت رد درخواست'),
        ),
      ],
    );
  }
}
