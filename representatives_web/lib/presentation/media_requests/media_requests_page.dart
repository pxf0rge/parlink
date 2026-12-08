import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/widgets/common.dart';
import 'package:parlink_representatives_web/domain/models/media_interview.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';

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
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: MediaRequestCard(request: requests[index]),
              );
            },
          );
        },
      ),
    );
  }
}

class MediaRequestCard extends StatelessWidget {
  const MediaRequestCard({super.key, required this.request});

  final MediaInterviewIncoming request;

  Color get _statusColor => switch (request.status) {
        MediaInterviewState.pending => const Color(0xFF9A6A00),
        MediaInterviewState.approved => const Color(0xFF2E7D4F),
        MediaInterviewState.scheduled => AppColors.secondary,
        MediaInterviewState.published => AppColors.primary,
        MediaInterviewState.rejected => AppColors.error,
      };

  Future<void> _act(BuildContext context) async {
    if (!request.status.isOpen) return;
    final store = MockStore.instance;
    final value = await showOptionSheet<Object>(
      context,
      title: request.mediaName,
      options: [
        const SheetOption(
          label: 'تأیید درخواست',
          subtitle: 'رسانه مجاز به انتشار مصاحبه می‌شود',
          icon: Icons.check_circle_outline_rounded,
          value: 'approve',
        ),
        const SheetOption(
          label: 'تأیید و ثبت زمان مصاحبه',
          icon: Icons.event_available_rounded,
          value: 'schedule',
        ),
        const SheetOption(
          label: 'رد با دلیل',
          icon: Icons.cancel_outlined,
          destructive: true,
          value: 'reject',
        ),
      ],
    );
    if (!context.mounted || value == null) return;

    switch (value) {
      case 'approve':
        final ok = await store.approveMediaInterview(request.id);
        if (!context.mounted) return;
        showToast(
          context,
          ok
              ? 'درخواست تأیید شد؛ رسانه می‌تواند مصاحبه را منتشر کند.'
              : 'ثبت تأیید ناموفق بود. دوباره تلاش کنید.',
        );
      case 'schedule':
        final picked = await _pickAppointment(context);
        if (picked == null || picked.trim().isEmpty || !context.mounted) return;
        final ok = await store.approveMediaInterview(
          request.id,
          appointmentLabel: picked,
        );
        if (!context.mounted) return;
        showToast(
          context,
          ok ? 'زمان مصاحبه ثبت شد.' : 'ثبت زمان ناموفق بود. دوباره تلاش کنید.',
        );
      case 'reject':
        final reason = await _pickRejectReason(context);
        if (reason == null || !context.mounted) return;
        final ok = await store.rejectMediaInterview(request.id, note: reason);
        if (!context.mounted) return;
        showToast(
          context,
          ok
              ? 'درخواست با ذکر دلیل رد شد.'
              : 'رد درخواست ناموفق بود. دوباره تلاش کنید.',
        );
    }
  }

  Future<String?> _pickRejectReason(BuildContext context) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('دلیل رد درخواست'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'دلیل رد را بنویسید…',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isEmpty) return;
              Navigator.pop(context, text);
            },
            child: const Text('رد درخواست'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<String?> _pickAppointment(BuildContext context) async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('زمان مصاحبه'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'مثلاً: چهارشنبه، ۱۶:۰۰',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text),
            child: const Text('ثبت'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return GroupCard(
      padding: const EdgeInsets.all(14),
      onTap: request.status.isOpen ? () => _act(context) : null,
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
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  request.status.label,
                  style: textTheme.labelSmall?.copyWith(
                    color: _statusColor,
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
              color: AppColors.textSecondary,
              height: 1.6,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (request.questions.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              request.questions,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                height: 1.6,
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.schedule_rounded, size: 15, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Text(
                request.appointmentLabel.isNotEmpty
                    ? 'زمان: ${request.appointmentLabel}'
                    : 'زمان پیشنهادی رسانه: ${request.preferredLabel.isEmpty ? '—' : request.preferredLabel}',
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const Spacer(),
              Text(
                request.createdAtLabel,
                style: textTheme.labelSmall?.copyWith(color: AppColors.textMuted),
              ),
            ],
          ),
          if (request.note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              request.note,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textMuted,
                height: 1.6,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
