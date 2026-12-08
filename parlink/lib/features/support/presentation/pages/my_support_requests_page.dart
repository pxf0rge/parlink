import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/support/data/support_store.dart';
import 'package:parlink/features/support/domain/support_models.dart';

/// «پیگیری‌های من» — وضعیت درخواست + پاسخ ادمین و نماینده.
class MySupportRequestsPage extends StatefulWidget {
  const MySupportRequestsPage({super.key});

  @override
  State<MySupportRequestsPage> createState() => _MySupportRequestsPageState();
}

class _MySupportRequestsPageState extends State<MySupportRequestsPage> {
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    SupportStore.instance.ensureSeeded();
  }

  Future<void> _refresh() async {
    setState(() => _refreshing = true);
    await SupportStore.instance.syncFromServer();
    if (mounted) setState(() => _refreshing = false);
  }

  @override
  Widget build(BuildContext context) {
    final store = SupportStore.instance;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(
        context,
        title: 'پیگیری‌های من',
        actions: [
          IconButton(
            tooltip: 'تازه‌سازی',
            onPressed: _refreshing ? null : _refresh,
            icon: _refreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final tickets = store.requests;
          if (tickets.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.receipt_long_rounded,
                    size: 44,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'هنوز درخواستی ثبت نکرده‌اید.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textMuted,
                        ),
                  ),
                  const SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: _refresh,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('تازه‌سازی'),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: _refresh,
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              itemCount: tickets.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _TicketCard(ticket: tickets[index]),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _TicketCard extends StatelessWidget {
  const _TicketCard({required this.ticket});

  final SupportRequestTicket ticket;

  Color get _statusColor => switch (ticket.status) {
        SupportRequestStatus.submitted => AppColors.accent,
        SupportRequestStatus.underReview => AppColors.secondary,
        SupportRequestStatus.approved => const Color(0xFF2E7D4F),
        SupportRequestStatus.completed => const Color(0xFF2E7D4F),
        SupportRequestStatus.rejected => const Color(0xFFC62828),
      };

  String get _statusHint => switch (ticket.status) {
        SupportRequestStatus.submitted =>
          'درخواست شما در صف بررسی ادمین است.',
        SupportRequestStatus.underReview =>
          'ادمین تأیید کرد؛ منتظر تصمیم دفتر نماینده باشید.',
        SupportRequestStatus.approved =>
          'نماینده تأیید کرد و ظرفیت اسکان رزرو شد.',
        SupportRequestStatus.completed => 'فرآیند درخواست به پایان رسیده است.',
        SupportRequestStatus.rejected =>
          'درخواست رد شده است؛ دلیل را در بخش پاسخ‌ها ببینید.',
      };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: (ticket.category == SupportCategory.accommodation
                          ? const Color(0xFF0F766E)
                          : const Color(0xFF9A6A00))
                      .withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  ticket.category == SupportCategory.accommodation
                      ? Icons.night_shelter_rounded
                      : Icons.account_balance_rounded,
                  color: ticket.category == SupportCategory.accommodation
                      ? const Color(0xFF0F766E)
                      : const Color(0xFF9A6A00),
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  ticket.resourceTitle.isEmpty
                      ? ticket.category.label
                      : ticket.resourceTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                'کد رهگیری: ',
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
              GestureDetector(
                onLongPress: () {
                  Clipboard.setData(ClipboardData(text: ticket.trackingCode));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('کد رهگیری کپی شد'),
                      behavior: SnackBarBehavior.floating,
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
                child: Text(
                  ticket.trackingCode,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                ticket.createdAtLabel,
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  ticket.status.label,
                  style: textTheme.labelSmall?.copyWith(
                    color: _statusColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (ticket.category == SupportCategory.accommodation)
                Text(
                  '${toPersianNumber(ticket.peopleCount)} نفر',
                  style: textTheme.labelSmall?.copyWith(
                    color: const Color(0xFF0F766E),
                    fontWeight: FontWeight.w800,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          _Timeline(status: ticket.status),
          const SizedBox(height: 10),
          Text(
            _statusHint,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              height: 1.55,
            ),
          ),
          if (ticket.adminNote.isNotEmpty) ...[
            const SizedBox(height: 10),
            _ResponseBox(
              title: ticket.status == SupportRequestStatus.rejected &&
                      ticket.repNote.isEmpty
                  ? 'دلیل رد ادمین'
                  : 'پاسخ ادمین',
              body: ticket.adminNote,
              color: AppColors.accent,
            ),
          ],
          if (ticket.repNote.isNotEmpty) ...[
            const SizedBox(height: 8),
            _ResponseBox(
              title: ticket.status == SupportRequestStatus.rejected
                  ? 'دلیل رد نماینده'
                  : 'پاسخ دفتر نماینده',
              body: ticket.repNote,
              color: AppColors.primary,
            ),
          ],
        ],
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.status});

  final SupportRequestStatus status;

  int get _step => switch (status) {
        SupportRequestStatus.submitted => 0,
        SupportRequestStatus.underReview => 1,
        SupportRequestStatus.approved || SupportRequestStatus.completed => 2,
        SupportRequestStatus.rejected => -1,
      };

  @override
  Widget build(BuildContext context) {
    if (status == SupportRequestStatus.rejected) {
      return const SizedBox.shrink();
    }
    final step = _step;
    final labels = ['ثبت', 'ادمین', 'نماینده'];
    return Row(
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Container(
                height: 2,
                color: i <= step
                    ? AppColors.primary.withValues(alpha: 0.55)
                    : AppColors.divider,
              ),
            ),
          _StepDot(label: labels[i], active: i <= step, done: i < step),
        ],
      ],
    );
  }
}

class _StepDot extends StatelessWidget {
  const _StepDot({
    required this.label,
    required this.active,
    required this.done,
  });

  final String label;
  final bool active;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: active ? AppColors.primary : AppColors.surface,
            border: Border.all(
              color: active ? AppColors.primary : AppColors.border,
              width: 2,
            ),
          ),
          child: done
              ? const Icon(Icons.check, size: 12, color: Colors.white)
              : null,
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: active ? AppColors.primaryDark : AppColors.textMuted,
              ),
        ),
      ],
    );
  }
}

class _ResponseBox extends StatelessWidget {
  const _ResponseBox({
    required this.title,
    required this.body,
    required this.color,
  });

  final String title;
  final String body;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
          ),
        ],
      ),
    );
  }
}
