import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/widgets/common.dart';
import 'package:parlink_representatives_web/core/widgets/parl_avatar.dart';
import 'package:parlink_representatives_web/core/widgets/status_chip.dart';
import 'package:parlink_representatives_web/domain/models/rep_contact_request.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';
import 'package:parlink_representatives_web/presentation/contact_requests/contact_chips.dart';

/// جزئیات درخواست ارتباط + اقدام‌های دفتر نماینده (محلی).
class RepContactRequestDetailPage extends StatelessWidget {
  const RepContactRequestDetailPage({required this.requestId, super.key});

  final String requestId;

  Future<void> _accept(BuildContext context, RepContactRequest request) async {
    MockStore.instance.updateContactRequest(
      request.id,
      status: ContactActionStatus.accepted,
      note: 'درخواست پذیرفته شد؛ برای هماهنگی زمان با شهروند تماس گرفته می‌شود.',
    );
    showToast(context, 'درخواست پذیرفته شد.');
  }

  Future<void> _reject(BuildContext context, RepContactRequest request) async {
    final confirmed = await confirmDialog(
      context,
      title: 'رد درخواست',
      message: 'آیا از رد این درخواست ارتباط مطمئن هستید؟ نتیجه به شهروند اعلام می‌شود.',
      confirmLabel: 'رد درخواست',
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;
    MockStore.instance.updateContactRequest(
      request.id,
      status: ContactActionStatus.rejected,
      note: 'درخواست رد شد و نتیجه به شهروند اطلاع‌رسانی گردید.',
    );
    showToast(context, 'درخواست رد شد.');
  }

  Future<void> _askMoreInfo(
    BuildContext context,
    RepContactRequest request,
  ) async {
    final reason = await showOptionSheet<String>(
      context,
      title: 'درخواست اطلاعات بیشتر',
      options: const [
        SheetOption(
          label: 'شماره پرونده / کد ملی شهروند',
          icon: Icons.badge_outlined,
        ),
        SheetOption(
          label: 'مدارک و مستندات تکمیلی',
          icon: Icons.attach_file_rounded,
        ),
        SheetOption(
          label: 'توضیحات بیشتر درباره موضوع',
          icon: Icons.notes_rounded,
        ),
      ],
    );
    if (reason == null || !context.mounted) return;
    MockStore.instance.updateContactRequest(
      request.id,
      status: ContactActionStatus.needsInfo,
      note: 'درخواست اطلاعات بیشتر: $reason',
    );
    showToast(context, 'پیام درخواست اطلاعات برای شهروند ارسال شد.');
  }

  Future<void> _scheduleTime(
    BuildContext context,
    RepContactRequest request,
  ) async {
    final selected = await showOptionSheet<String>(
      context,
      title: 'تعیین زمان ارتباط',
      options: const [
        SheetOption(
          label: 'فردا ساعت ۱۰ صبح',
          icon: Icons.schedule_rounded,
          subtitle: 'ملاقات در دفتر ملاقات‌های مردمی',
        ),
        SheetOption(
          label: 'سه‌شنبه ۱۴۰۵/۰۶/۱۸ ساعت ۹ صبح',
          icon: Icons.event_rounded,
          subtitle: 'ملاقات در دفتر ملاقات‌های مردمی',
        ),
        SheetOption(
          label: 'شنبه ۱۴۰۵/۰۶/۲۲ ساعت ۱۱ صبح',
          icon: Icons.event_rounded,
          subtitle: 'ملاقات در دفتر ملاقات‌های مردمی',
        ),
      ],
    );
    if (selected == null || !context.mounted) return;
    MockStore.instance.updateContactRequest(
      request.id,
      status: ContactActionStatus.scheduled,
      scheduledTimeLabel: selected,
      note: 'زمان ارتباط تعیین و به شهروند اعلام شد: $selected',
    );
    showToast(context, 'زمان ارتباط برای شهروند ارسال شد.');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: MockStore.instance,
      builder: (context, _) {
        final request = MockStore.instance.contactRequestById(requestId);
        if (request == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('درخواست ارتباط')),
            body: const EmptyState(
              icon: Icons.contact_phone_outlined,
              title: 'درخواست یافت نشد',
              subtitle: 'این درخواست در داده‌های نمایشی وجود ندارد.',
            ),
          );
        }

        final textTheme = Theme.of(context).textTheme;
        final priorityColors = contactPriorityColors(request.priority);
        final statusColors = contactStatusColors(request.status);
        final open = request.status.isOpen;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            foregroundColor: AppColors.textPrimary,
            title: Text(request.trackingNumber),
          ),
          bottomNavigationBar: open
              ? SafeArea(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      border: Border(top: BorderSide(color: AppColors.border)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 46,
                                child: FilledButton.icon(
                                  onPressed: () => _accept(context, request),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.check_rounded,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    'پذیرش',
                                    style: TextStyle(fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: SizedBox(
                                height: 46,
                                child: OutlinedButton.icon(
                                  onPressed: () => _reject(context, request),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.error,
                                    side: const BorderSide(
                                      color: AppColors.error,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                  label: const Text(
                                    'رد درخواست',
                                    style: TextStyle(fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 42,
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      _askMoreInfo(context, request),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFF1B6FC2),
                                    side: const BorderSide(
                                      color: Color(0xFF1B6FC2),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.info_outline_rounded,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'درخواست اطلاعات بیشتر',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: SizedBox(
                                height: 42,
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      _scheduleTime(context, request),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFF0F766E),
                                    side: const BorderSide(
                                      color: Color(0xFF0F766E),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.event_rounded,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'تعیین زمان ارتباط',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )
              : null,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              GroupCard(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      ParlAvatar(
                        initials: request.citizen.initials,
                        size: 50,
                        tintIndex: 2,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              request.citizen.fullName,
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'ساکن ${request.citizen.city} · ثبت ${request.dateLabel}',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusChip(
                        label: request.priority.label,
                        colors: priorityColors,
                        icon: request.priority == ContactPriority.urgent
                            ? Icons.priority_high_rounded
                            : null,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            request.subject,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        StatusChip(
                          label: request.status.label,
                          colors: statusColors,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      request.description,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.8,
                      ),
                    ),
                    if (request.citizen.phoneMasked.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(
                            Icons.phone_outlined,
                            size: 15,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            request.citizen.phoneMasked,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (request.scheduledTimeLabel != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F6EE),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF2E7D4F).withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFF2E7D4F)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.event_available_rounded,
                          color: Color(0xFF2E7D4F),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'زمان ارتباط: ${request.scheduledTimeLabel}',
                          style: textTheme.bodyMedium?.copyWith(
                            color: const Color(0xFF2E7D4F),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'اقدام‌های دفتر',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (request.notes.isEmpty)
                      Text(
                        'هنوز اقدامی روی این درخواست ثبت نشده است.',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      )
                    else
                      for (var i = 0; i < request.notes.length; i++)
                        _NoteRow(
                          note: request.notes[i],
                          isLast: i == request.notes.length - 1,
                        ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NoteRow extends StatelessWidget {
  const _NoteRow({required this.note, required this.isLast});

  final String note;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isLast ? AppColors.primary : AppColors.divider,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              note,
              style: textTheme.bodySmall?.copyWith(
                color: isLast ? AppColors.textPrimary : AppColors.textSecondary,
                fontWeight: isLast ? FontWeight.w600 : FontWeight.w400,
                height: 1.6,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
