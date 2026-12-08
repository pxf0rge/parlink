import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/contact_requests/data/contact_request_store.dart';
import 'package:parlink/features/contact_requests/domain/contact_request.dart';
import 'package:parlink/features/contact_requests/presentation/widgets/contact_chips.dart';
import 'package:parlink/features/suggestions/presentation/pages/create_suggestion_page.dart';

/// جزئیات یک «درخواست ارتباط با نماینده» + وضعیت و پاسخ دفتر.
class ContactRequestDetailPage extends StatefulWidget {
  const ContactRequestDetailPage({required this.requestId, super.key});

  final String requestId;

  @override
  State<ContactRequestDetailPage> createState() =>
      _ContactRequestDetailPageState();
}

class _ContactRequestDetailPageState extends State<ContactRequestDetailPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ContactRequestStore.instance.loadDetail(widget.requestId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ContactRequestStore.instance,
      builder: (context, _) {
        final request =
            ContactRequestStore.instance.byId(widget.requestId);
        if (request == null) {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: parlinkAppBar(context, title: 'درخواست'),
            body: const Center(child: Text('درخواست یافت نشد.')),
          );
        }
        final textTheme = Theme.of(context).textTheme;
        final statusStyle = contactStatusStyle(request.status);
        final priorityStyle = contactPriorityStyle(request.priority);

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: parlinkAppBar(context, title: 'جزئیات درخواست'),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              // --- وضعیت و شماره پیگیری
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [
                      AppColors.primary.withValues(alpha: 0.14),
                      Colors.white,
                    ],
                  ),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.18),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                request.trackingNumber,
                                style: textTheme.titleLarge?.copyWith(
                                  color: AppColors.primaryDark,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'شماره پیگیری',
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ContactChip(
                          label: request.status.label,
                          style: statusStyle,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        ContactChip(
                          label: request.priority.label,
                          style: priorityStyle,
                          icon: request.priority == ContactPriority.urgent
                              ? Icons.priority_high_rounded
                              : null,
                        ),
                        const Spacer(),
                        Text(
                          'ثبت: ${request.createdAtLabel}',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              // --- اطلاعات درخواست
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _MetaRow(
                      icon: Icons.account_balance_outlined,
                      label: 'نماینده',
                      value: request.representativeName,
                    ),
                    _MetaRow(
                      icon: Icons.map_outlined,
                      label: 'حوزه انتخابیه',
                      value: request.district,
                    ),
                    _MetaRow(
                      icon: Icons.subject_rounded,
                      label: 'موضوع',
                      value: request.subject,
                    ),
                    _MetaRow(
                      icon: Icons.location_on_outlined,
                      label: 'شهر / حوزه',
                      value: request.city,
                      showDivider: false,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.subject,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      request.description,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.8,
                      ),
                    ),
                    if (request.attachments.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        'پیوست‌ها',
                        style: textTheme.labelMedium?.copyWith(
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final file in request.attachments)
                            Material(
                              color: AppColors.backgroundAccent,
                              borderRadius: BorderRadius.circular(10),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(10),
                                onTap: file.hasUrl
                                    ? () {
                                        // نمایش نام؛ باز کردن URL در مرورگر داخلی نیاز به url_launcher دارد.
                                        ScaffoldMessenger.of(context)
                                          ..hideCurrentSnackBar()
                                          ..showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                file.hasUrl
                                                    ? 'پیوست: ${file.name}'
                                                    : file.name,
                                              ),
                                              behavior: SnackBarBehavior.floating,
                                              action: file.hasUrl
                                                  ? SnackBarAction(
                                                      label: 'کپی لینک',
                                                      onPressed: () {
                                                        // ignore: discarded_futures
                                                        Clipboard.setData(
                                                          ClipboardData(
                                                            text: file.url!,
                                                          ),
                                                        );
                                                      },
                                                    )
                                                  : null,
                                            ),
                                          );
                                      }
                                    : null,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        (file.mime ?? '').startsWith('image/')
                                            ? Icons.image_outlined
                                            : Icons.attach_file_rounded,
                                        size: 14,
                                        color: AppColors.primaryDark,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        file.name,
                                        style: textTheme.labelSmall?.copyWith(
                                          color: AppColors.primaryDark,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      if (file.hasUrl) ...[
                                        const SizedBox(width: 4),
                                        const Icon(
                                          Icons.open_in_new_rounded,
                                          size: 12,
                                          color: AppColors.primaryDark,
                                        ),
                                      ],
                                    ],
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
              // --- پاسخ نماینده
              if (request.representativeResponse != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F6EE),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF2E7D4F).withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Image.asset(
                            'assets/images/office_chat/icon_official_stamp.png',
                            width: 28,
                            height: 28,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.verified,
                              size: 22,
                              color: Color(0xFF2E7D4F),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'پاسخ رسمی دفتر نماینده',
                            style: textTheme.titleSmall?.copyWith(
                              color: const Color(0xFF2E7D4F),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        request.representativeResponse!,
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textPrimary,
                          height: 1.7,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 40,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: Color(0xFF2E7D4F)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          icon: const Icon(Icons.transform_rounded, size: 16, color: Color(0xFF2E7D4F)),
                          label: const Text(
                            'تبدیل این موضوع به پیشنهاد مردمی در سامانه',
                            style: TextStyle(
                              color: Color(0xFF2E7D4F),
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const CreateSuggestionPage(),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              // --- زمان‌بندی وضعیت
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'زمان‌بندی وضعیت',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (var i = 0; i < request.timeline.length; i++)
                      _TimelineRow(
                        event: request.timeline[i],
                        isLast: i == request.timeline.length - 1,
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

class _MetaRow extends StatelessWidget {
  const _MetaRow({
    required this.icon,
    required this.label,
    required this.value,
    this.showDivider = true,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 19, color: AppColors.primary),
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
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (showDivider)
          const Divider(height: 1, color: AppColors.divider),
      ],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.event, required this.isLast});

  final ContactTimelineEvent event;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final color = isLast ? AppColors.primaryDark : AppColors.textMuted;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.only(top: 4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isLast ? AppColors.primary : AppColors.divider,
                  border: isLast
                      ? Border.all(color: AppColors.primaryDark, width: 3)
                      : null,
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(width: 2, color: AppColors.divider),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      event.title,
                      style: textTheme.bodyMedium?.copyWith(
                        color: isLast
                            ? AppColors.primaryDark
                            : AppColors.textPrimary,
                        fontWeight:
                            isLast ? FontWeight.w800 : FontWeight.w600,
                        height: 1.5,
                      ),
                    ),
                  ),
                  Text(
                    event.dateLabel,
                    style: textTheme.labelSmall?.copyWith(
                      color: color,
                      fontSize: 10.5,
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
