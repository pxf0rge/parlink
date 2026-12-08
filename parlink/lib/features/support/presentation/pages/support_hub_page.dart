import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/support/data/support_store.dart';
import 'package:parlink/features/support/domain/support_models.dart';
import 'package:parlink/features/support/presentation/pages/my_support_requests_page.dart';
import 'package:parlink/features/support/presentation/pages/support_resources_page.dart';

/// «درخواست‌های حمایتی» — اسکان/اقامت و وام و مسائل مالی، با درخواست خودکار
/// از اپ و نظارت دفتر نماینده روی هر درخواست.
class SupportHubPage extends StatelessWidget {
  const SupportHubPage({super.key});

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(
        context,
        title: 'درخواست‌های حمایتی',
        actions: [
          TextButton.icon(
            onPressed: () => _push(context, const MySupportRequestsPage()),
            icon: const Icon(ParlinkIcons.followUp, size: 18),
            label: const Text('پیگیری‌های من'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primaryDark,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListenableBuilder(
        listenable: SupportStore.instance,
        builder: (context, _) {
          final store = SupportStore.instance;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              _CategoryCard(
                title: 'مسکن و اسکان',
                description:
                    'مسکن‌های معرفی‌شده نماینده و اسکان‌گاه‌های رایگان/نیم‌بها برای راهماندگان، مسافران و بیماران — با فیلتر استان و شهر و درخواست خودکار از اپ.',
                icon: ParlinkIcons.location,
                color: AppColors.moduleTeal,
                count: store.resources(SupportCategory.accommodation).length,
                onTap: () => _push(
                  context,
                  const SupportResourcesPage(
                    category: SupportCategory.accommodation,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _CategoryCard(
                title: 'وام و مسائل مالی',
                description:
                    'اول رتبه اعتباری شما بررسی می‌شود، بعد برنامه‌های وامِ منطبق (مثل وام مسکن روستایی) پیشنهاد می‌شود.',
                icon: ParlinkIcons.chart,
                color: AppColors.moduleAmber,
                count: store.resources(SupportCategory.financial).length,
                onTap: () => _push(
                  context,
                  const SupportResourcesPage(
                    category: SupportCategory.financial,
                  ),
                ),
              ),
          const SizedBox(height: 18),
          Text(
            'چطور کار می‌کند؟',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 8),
          SurfaceCard(
            padding: const EdgeInsets.all(14),
            radius: 18,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StepRow(
                  number: 1,
                  text: 'منبع اسکان را پیدا و درخواست را ثبت می‌کنید؛ کد رهگیری صادر می‌شود.',
                ),
                _StepRow(
                  number: 2,
                  text: 'ادمین درخواست را بررسی می‌کند و در صورت تأیید به نماینده می‌فرستد.',
                ),
                _StepRow(
                  number: 3,
                  text: 'نماینده تصمیم نهایی می‌گیرد؛ با تأیید، ظرفیت اسکان رزرو می‌شود. وضعیت و پاسخ‌ها در «پیگیری‌های من» دیده می‌شود.',
                  showDivider: false,
                ),
              ],
            ),
          ),
        ],
          );
        },
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.count,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      radius: 18,
      onTap: onTap,
      child: Row(
        children: [
          AccentIconBox(
            icon: icon,
            color: color,
            size: 52,
            iconSize: 26,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$count منبع',
                      style: textTheme.labelSmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_left_rounded, color: AppColors.textMuted),
        ],
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.number, required this.text, this.showDivider = true});

  final int number;
  final String text;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 11,
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                child: Text(
                  '$number',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.6,
                      ),
                ),
              ),
            ],
          ),
        ),
        if (showDivider) const Divider(height: 1, color: AppColors.divider),
      ],
    );
  }
}
