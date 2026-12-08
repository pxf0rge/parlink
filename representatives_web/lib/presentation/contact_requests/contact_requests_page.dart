import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/utils/persian_digits.dart';
import 'package:parlink_representatives_web/core/widgets/common.dart';
import 'package:parlink_representatives_web/core/widgets/parl_avatar.dart';
import 'package:parlink_representatives_web/core/widgets/status_chip.dart';
import 'package:parlink_representatives_web/domain/models/rep_contact_request.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';
import 'package:parlink_representatives_web/presentation/contact_requests/contact_chips.dart';
import 'package:parlink_representatives_web/presentation/contact_requests/rep_contact_request_detail_page.dart';

/// «درخواست‌های ارتباط» — شهروندان برای ملاقات/پیگیری با دفتر نماینده.
class ContactRequestsPage extends StatefulWidget {
  const ContactRequestsPage({super.key});

  @override
  State<ContactRequestsPage> createState() => _ContactRequestsPageState();
}

class _ContactRequestsPageState extends State<ContactRequestsPage> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 280), () {
      if (mounted) setState(() => _ready = true);
    });
  }

  void _push(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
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
        title: const Text('درخواست‌های ارتباط'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'ملاقات و پیگیری مردم',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w700,
                        fontSize: 11.5,
                      ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          if (!_ready) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = store.contactRequests;
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.contact_phone_outlined,
              title: 'درخواست ارتباطی ثبت نشده',
              subtitle: 'وقتی شهروندی درخواست ملاقات یا پیگیری ثبت کند، اینجا نمایش داده می‌شود.',
            );
          }
          final open = store.openContactRequestCount;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${toPersianNumber(items.length)} درخواست · '
                      '${toPersianNumber(open)} در انتظار بررسی',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                  const Icon(
                    Icons.sort_rounded,
                    size: 16,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'اولویت: فوری',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (final item in items) ...[
                ContactRequestCard(
                  request: item,
                  onTap: () => _push(
                    RepContactRequestDetailPage(requestId: item.id),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}

class ContactRequestCard extends StatelessWidget {
  const ContactRequestCard({
    super.key,
    required this.request,
    required this.onTap,
  });

  final RepContactRequest request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final priorityColors = contactPriorityColors(request.priority);
    final statusColors = contactStatusColors(request.status);

    return GroupCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ParlAvatar(
                  initials: request.citizen.initials,
                  size: 46,
                  tintIndex: 1,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              request.citizen.fullName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          StatusChip(
                            label: request.priority.label,
                            colors: priorityColors,
                            icon: request.priority == ContactPriority.urgent
                                ? Icons.priority_high_rounded
                                : null,
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        request.subject,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              request.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                StatusChip(label: request.status.label, colors: statusColors),
                if (request.scheduledTimeLabel != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      request.scheduledTimeLabel!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.labelSmall?.copyWith(
                        color: const Color(0xFF2E7D4F),
                        fontWeight: FontWeight.w700,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
                ] else
                  const Spacer(),
                Text(
                  '${request.dateLabel} · ${request.citizen.city}',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
