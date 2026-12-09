import 'package:flutter/material.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/utils/persian_digits.dart';
import 'package:parlink_representatives/core/widgets/common.dart';
import 'package:parlink_representatives/domain/models/support_desk.dart';
import 'package:parlink_representatives/domain/store/mock_store.dart';
import 'package:parlink_representatives/presentation/housing/housing_management_page.dart';

/// «درخواست‌های حمایتی» — پس از تأیید ادمین به صف نماینده می‌آید.
/// تأیید اسکان → کاهش ظرفیت؛ رد باید با دلیل باشد.
class SupportDeskPage extends StatefulWidget {
  const SupportDeskPage({super.key});

  @override
  State<SupportDeskPage> createState() => _SupportDeskPageState();
}

class _SupportDeskPageState extends State<SupportDeskPage> {
  @override
  void initState() {
    super.initState();
    MockStore.instance.ensureSupportSynced();
  }

  @override
  Widget build(BuildContext context) {
    final store = MockStore.instance;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        title: const Text('درخواست‌های حمایتی'),
        actions: [
          IconButton(
            tooltip: 'تازه‌سازی',
            onPressed: () => store.refreshSupportFromServer(),
            icon: const Icon(Icons.refresh_rounded),
          ),
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const HousingManagementPage()),
            ),
            icon: const Icon(Icons.home_work_outlined, size: 18),
            label: const Text('مسکن‌ها'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          // فقط درخواست‌هایی که از ادمین گذشته‌اند (نه submitted خام).
          final requests = store.supportRequests
              .where((r) => r.status != SupportDeskStatus.submitted)
              .toList();
          if (requests.isEmpty) {
            return const EmptyState(
              icon: Icons.volunteer_activism_outlined,
              title: 'درخواستی برای بررسی نیست',
              subtitle:
                  'پس از تأیید ادمین، درخواست‌های اسکان و وام اینجا نمایش داده می‌شود.',
            );
          }
          return RefreshIndicator(
            onRefresh: store.refreshSupportFromServer,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: requests.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: SupportRequestCard(request: requests[index]),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class SupportRequestCard extends StatelessWidget {
  const SupportRequestCard({super.key, required this.request});

  final SupportDeskRequest request;

  Color get _statusColor => switch (request.status) {
        SupportDeskStatus.submitted => const Color(0xFF9A6A00),
        SupportDeskStatus.underReview => AppColors.secondary,
        SupportDeskStatus.approved => const Color(0xFF2E7D4F),
        SupportDeskStatus.completed => AppColors.primary,
        SupportDeskStatus.rejected => AppColors.error,
      };

  Future<void> _act(BuildContext context) async {
    if (!request.status.canRepAct &&
        request.status != SupportDeskStatus.approved) {
      showToast(context, 'این درخواست دیگر قابل تغییر نیست.');
      return;
    }

    final store = MockStore.instance;
    final value = await showOptionSheet<Object>(
      context,
      title: 'رسیدگی به درخواست ${request.trackingCode}',
      options: [
        if (request.status.canRepAct) ...[
          SheetOption(
            label: 'تأیید و معرفی به منبع',
            subtitle: request.category == SupportDeskCategory.accommodation
                ? '${toPersianNumber(request.peopleCount)} نفر از ظرفیت خالی کم می‌شود'
                : 'شهروند برای استفاده از منبع معرفی می‌شود',
            icon: Icons.check_circle_outline_rounded,
            value: 'approve',
          ),
          const SheetOption(
            label: 'رد درخواست با دلیل',
            icon: Icons.cancel_outlined,
            destructive: true,
            value: 'reject',
          ),
        ],
        if (request.status == SupportDeskStatus.approved)
          const SheetOption(
            label: 'علامت‌گذاری به‌عنوان انجام‌شده',
            icon: Icons.task_alt_rounded,
            value: 'complete',
          ),
      ],
    );

    if (!context.mounted || value == null) return;

    switch (value) {
      case 'approve':
        final ok = await store.reviewSupportRequest(
          request.id,
          SupportDeskStatus.approved,
          note: 'تأیید شد؛ برای استفاده از منبع معرفی گردید.',
        );
        if (!context.mounted) return;
        showToast(
          context,
          ok
              ? 'درخواست تأیید شد و ظرفیت به‌روز گردید.'
              : 'ثبت تأیید ناموفق بود.',
        );
      case 'complete':
        final ok = await store.reviewSupportRequest(
          request.id,
          SupportDeskStatus.completed,
        );
        if (!context.mounted) return;
        showToast(
          context,
          ok ? 'به‌عنوان انجام‌شده ثبت شد.' : 'ثبت وضعیت ناموفق بود.',
        );
      case 'reject':
        final reason = await _askRejectReason(context);
        if (reason == null || !context.mounted) return;
        final ok = await store.reviewSupportRequest(
          request.id,
          SupportDeskStatus.rejected,
          note: reason,
        );
        if (!context.mounted) return;
        showToast(
          context,
          ok ? 'درخواست با ذکر دلیل رد شد.' : 'ثبت رد ناموفق بود.',
        );
    }
  }

  Future<String?> _askRejectReason(BuildContext context) {
    return showDialog<String>(
      context: context,
      builder: (context) => const _RejectReasonDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return GroupCard(
      padding: const EdgeInsets.all(14),
      onTap: () => _act(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: (request.category == SupportDeskCategory.accommodation
                          ? const Color(0xFF0F766E)
                          : const Color(0xFF9A6A00))
                      .withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  request.category == SupportDeskCategory.accommodation
                      ? Icons.night_shelter_rounded
                      : Icons.account_balance_rounded,
                  color: request.category == SupportDeskCategory.accommodation
                      ? const Color(0xFF0F766E)
                      : const Color(0xFF9A6A00),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.citizenName,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${request.category.label} · ${request.city} · کد ${request.trackingCode}',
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
            'منبع: ${request.resourceTitle}',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              height: 1.6,
            ),
          ),
          if (request.category == SupportDeskCategory.accommodation &&
              request.peopleCount > 0)
            Text(
              'تعداد نفرات: ${toPersianNumber(request.peopleCount)} نفر',
              style: textTheme.labelSmall?.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w800,
              ),
            ),
          Text(
            'فرم شهروند: ${request.formDataSummary}',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              height: 1.6,
            ),
          ),
          if (request.creditScore != null) ...[
            const SizedBox(height: 4),
            Text(
              'رتبه اعتباری بررسی‌شده: ${toPersianNumber(request.creditScore!)}',
              style: textTheme.labelSmall?.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
          if (request.adminNote.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFE8A317).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: const Color(0xFFE8A317).withValues(alpha: 0.25),
                ),
              ),
              child: Text(
                'یادداشت ادمین: ${request.adminNote}',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
              ),
            ),
          ],
          if (request.note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.backgroundAccent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'پاسخ شما: ${request.note}',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
              ),
            ),
          ],
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              request.createdAtLabel,
              style: textTheme.labelSmall?.copyWith(color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _RejectReasonDialog extends StatefulWidget {
  const _RejectReasonDialog();

  @override
  State<_RejectReasonDialog> createState() => _RejectReasonDialogState();
}

class _RejectReasonDialogState extends State<_RejectReasonDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('دلیل رد درخواست'),
      content: TextField(
        controller: _controller,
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
            final text = _controller.text.trim();
            if (text.isEmpty) return;
            Navigator.pop(context, text);
          },
          child: const Text('رد درخواست'),
        ),
      ],
    );
  }
}
