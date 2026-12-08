import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/contact_requests/data/contact_request_store.dart';
import 'package:parlink/features/contact_requests/domain/contact_request.dart';
import 'package:parlink/features/contact_requests/presentation/pages/contact_request_detail_page.dart';
import 'package:parlink/features/contact_requests/presentation/widgets/contact_chips.dart';
import 'package:parlink/features/representatives/presentation/pages/representatives_page.dart';

/// فهرست پیگیری درخواست‌های ارتباط با نماینده (قابل فیلتر بر اساس موضوع).
class MyContactRequestsPage extends StatelessWidget {
  const MyContactRequestsPage({
    this.title = 'پیگیری درخواست‌ها',
    this.subjectFilter,
    this.subjectLabels,
    super.key,
  });

  final String title;
  final ContactRequestSubject? subjectFilter;
  final List<String>? subjectLabels;

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  List<ContactRequest> _filtered(List<ContactRequest> all) {
    if (subjectFilter != null) {
      return all.where((r) => r.subject == subjectFilter!.label).toList();
    }
    final labels = subjectLabels;
    if (labels != null && labels.isNotEmpty) {
      return all.where((r) => labels.contains(r.subject)).toList();
    }
    return all;
  }

  @override
  Widget build(BuildContext context) {
    ContactRequestStore.instance.ensureSeeded();

    return ListenableBuilder(
      listenable: ContactRequestStore.instance,
      builder: (context, _) {
        final store = ContactRequestStore.instance;
        final requests = _filtered(store.requests);
        final textTheme = Theme.of(context).textTheme;
        final loading = store.isLoading && !store.hasLoaded;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: parlinkAppBar(
            context,
            title: title,
          ),
          body: loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                )
              : store.error != null && requests.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              store.error!,
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: store.refresh,
                              child: const Text('تلاش مجدد'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: store.refresh,
                      child: requests.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.all(32),
                              children: [
                                const SizedBox(height: 48),
                                const AccentIconBox(
                                  icon: ParlinkIcons.chat,
                                  color: AppColors.primary,
                                  size: 64,
                                  iconSize: 30,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'هنوز درخواستی در این بخش ندارید',
                                  textAlign: TextAlign.center,
                                  style: textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'از «نماینده من» می‌توانید درخواست ملاقات یا ارتباط ثبت کنید.',
                                  textAlign: TextAlign.center,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textSecondary,
                                    height: 1.6,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Center(
                                  child: FilledButton(
                                    onPressed: () => _push(
                                      context,
                                      const RepresentativesPage(),
                                    ),
                                    child: const Text('نماینده‌ها'),
                                  ),
                                ),
                              ],
                            )
                          : ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                              children: [
                                SurfaceCard(
                                  padding: const EdgeInsets.all(14),
                                  radius: 18,
                                  child: Row(
                                    children: [
                                      const AccentIconBox(
                                        icon: ParlinkIcons.followUp,
                                        color: AppColors.primary,
                                        size: 38,
                                        iconSize: 20,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          'وضعیت هر درخواست را از همین‌جا پیگیری کنید؛ '
                                          'پاسخ دفتر نماینده در جزئیات درخواست نمایش داده می‌شود.',
                                          style: textTheme.bodySmall?.copyWith(
                                            color: AppColors.textSecondary,
                                            height: 1.6,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '${toPersianNumber(requests.length)} درخواست',
                                  style: textTheme.labelMedium?.copyWith(
                                    color: AppColors.textMuted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                for (final request in requests) ...[
                                  _RequestCard(
                                    request: request,
                                    onTap: () => _push(
                                      context,
                                      ContactRequestDetailPage(
                                        requestId: request.id,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                              ],
                            ),
                    ),
        );
      },
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.request, required this.onTap});

  final ContactRequest request;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final statusStyle = contactStatusStyle(request.status);
    final priorityStyle = contactPriorityStyle(request.priority);

    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      radius: 18,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [Color(0xFF00A898), Color(0xFF4DC9BB)],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  request.representativeName.isNotEmpty
                      ? request.representativeName.trim()[0]
                      : 'ن',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.representativeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      request.trackingNumber,
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w700,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
              ContactChip(label: request.status.label, style: statusStyle),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            request.subject,
            style: textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            request.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textSecondary,
              height: 1.55,
            ),
          ),
          const SizedBox(height: 9),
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
                '${request.city} · ${request.createdAtLabel}',
                style: textTheme.labelSmall?.copyWith(
                  color: AppColors.textMuted,
                ),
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
