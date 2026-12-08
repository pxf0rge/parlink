import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/utils/persian_digits.dart';
import 'package:parlink_representatives_web/core/widgets/common.dart';
import 'package:parlink_representatives_web/core/widgets/status_chip.dart';
import 'package:parlink_representatives_web/domain/enums.dart';
import 'package:parlink_representatives_web/domain/models/promise.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';
import 'package:parlink_representatives_web/presentation/promises/promise_detail_page.dart';

class PromisesPage extends StatefulWidget {
  const PromisesPage({super.key});

  @override
  State<PromisesPage> createState() => _PromisesPageState();
}

class _PromisesPageState extends State<PromisesPage> {
  PromiseStatus? _filter;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: MockStore.instance,
      builder: (context, _) {
        final promises = _filter == null
            ? MockStore.instance.promises
            : MockStore.instance.promises
                .where((p) => p.status == _filter)
                .toList();

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: const Text('وعده‌ها و تعهدات'),
          ),
          body: Column(
            children: [
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  itemCount: PromiseStatus.values.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final isAll = index == 0;
                    final status =
                        isAll ? null : PromiseStatus.values[index - 1];
                    final isActive = status == _filter;
                    final label = status?.label ?? 'همه';
                    return Material(
                      color: isActive ? AppColors.primary : AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                        side: BorderSide(
                          color: isActive
                              ? AppColors.primary
                              : AppColors.border.withValues(alpha: 0.8),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => setState(() => _filter = status),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          child: Text(
                            label,
                            style: Theme.of(context)
                                .textTheme
                                .labelLarge
                                ?.copyWith(
                                  color: isActive
                                      ? Colors.white
                                      : AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12.5,
                                ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 4),
              Expanded(
                child: promises.isEmpty
                    ? const EmptyState(
                        icon: Icons.flag_outlined,
                        title: 'وعده‌ای ثبت نشده',
                        subtitle:
                            'در این وضعیت وعده‌ای وجود ندارد. از داشبورد می‌توانید وضعیت همه وعده‌ها را ببینید.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        itemCount: promises.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final promise = promises[index];
                          return _PromiseCard(
                            promise: promise,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => PromiseDetailPage(
                                  promiseId: promise.id,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PromiseCard extends StatelessWidget {
  const _PromiseCard({required this.promise, required this.onTap});

  final Promise promise;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = promiseStatusColors(promise.status);

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      promise.title,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        height: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusChip(label: promise.status.label, colors: colors),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                promise.category,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: promise.progress / 100,
                        minHeight: 7,
                        backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                        color: promise.status.isDone
                            ? AppColors.success
                            : AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${toPersianNumber(promise.progress)}٪',
                    style: textTheme.titleMedium?.copyWith(
                      color: promise.status.isDone
                          ? AppColors.success
                          : AppColors.primaryDark,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.event_outlined,
                    size: 14,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'وعده: ${promise.madeDateLabel}',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Icon(
                    Icons.flag_outlined,
                    size: 13,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'مهلت: ${promise.dueDateLabel}',
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
                  ),
                  const Spacer(),
                  if (promise.updates.isNotEmpty)
                    Text(
                      '${toPersianNumber(promise.updates.length)} گزارش پیشرفت',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.primary,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
