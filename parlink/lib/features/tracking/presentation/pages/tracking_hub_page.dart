import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/contact_requests/domain/contact_request.dart';
import 'package:parlink/features/contact_requests/presentation/pages/my_contact_requests_page.dart';
import 'package:parlink/features/meetings/presentation/pages/my_meetings_page.dart';
import 'package:parlink/features/representatives/presentation/pages/representatives_page.dart';
import 'package:parlink/features/suggestions/presentation/pages/create_suggestion_page.dart';
import 'package:parlink/features/suggestions/presentation/pages/my_suggestions_tracking_page.dart';
import 'package:parlink/features/support/presentation/pages/my_support_requests_page.dart';

/// تب «پیگیری» — پیگیری درخواست‌ها به‌تفکیک نوع.
/// ثبت درخواست ارتباط از «نماینده من» انجام می‌شود.
class TrackingHubPage extends StatelessWidget {
  const TrackingHubPage({super.key});

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(context, title: 'پیگیری'),
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              Color(0xFFE8F7F5),
              AppColors.background,
              Color(0xFFE3F0FA),
            ],
          ),
        ),
        child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          SurfaceCard(
            padding: const EdgeInsets.all(14),
            radius: 18,
            glass: false,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AccentIconBox(
                  icon: ParlinkIcons.followUp,
                  color: AppColors.primary,
                  size: 42,
                  iconSize: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'وضعیت درخواست‌هایتان را از اینجا ببینید',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'برای ثبت درخواست ملاقات یا ارتباط، از بخش «نماینده من» اقدام کنید.',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton(
                            onPressed: () =>
                                _push(context, const RepresentativesPage()),
                            child: const Text('نماینده‌های حوزه من'),
                          ),
                          TextButton(
                            onPressed: () =>
                                _push(context, const CreateSuggestionPage()),
                            child: const Text('ثبت پیشنهاد'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'پیگیری بر اساس نوع',
            style: textTheme.titleSmall?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          _TrackCard(
            title: 'پیگیری ملاقات',
            description: 'درخواست‌های ملاقات با نماینده',
            icon: ParlinkIcons.calendar,
            color: AppColors.primary,
            onTap: () => _push(
              context,
              const MyMeetingsPage(),
            ),
          ),
          const SizedBox(height: 10),
          _TrackCard(
            title: 'پیگیری مسئله',
            description: 'مسائلی که برای پیگیری به دفتر نماینده سپرده‌اید',
            icon: ParlinkIcons.chat,
            color: AppColors.moduleTeal,
            onTap: () => _push(
              context,
              const MyContactRequestsPage(
                title: 'پیگیری مسئله',
                subjectFilter: ContactRequestSubject.issue,
              ),
            ),
          ),
          const SizedBox(height: 10),
          _TrackCard(
            title: 'پیگیری مشاوره',
            description: 'درخواست‌های مشاوره و راهنمایی',
            icon: ParlinkIcons.mic,
            color: AppColors.moduleViolet,
            onTap: () => _push(
              context,
              const MyContactRequestsPage(
                title: 'پیگیری مشاوره',
                subjectFilter: ContactRequestSubject.consultation,
              ),
            ),
          ),
          const SizedBox(height: 10),
          _TrackCard(
            title: 'پیگیری پیشنهاد',
            description: 'وضعیت پیشنهادهای ثبت‌شده شما',
            icon: ParlinkIcons.lamp,
            color: AppColors.moduleOrange,
            onTap: () =>
                _push(context, const MySuggestionsTrackingPage()),
          ),
          const SizedBox(height: 10),
          _TrackCard(
            title: 'پیگیری حمایتی',
            description: 'مسکن، وام و سایر درخواست‌های حمایتی',
            icon: ParlinkIcons.folder,
            color: AppColors.moduleAmber,
            onTap: () => _push(context, const MySupportRequestsPage()),
          ),
          const SizedBox(height: 10),
          _TrackCard(
            title: 'سایر درخواست‌ها',
            description: 'گزارش و سایر انواع ارتباط با نماینده',
            icon: ParlinkIcons.send,
            color: AppColors.moduleIndigo,
            onTap: () => _push(
              context,
              const MyContactRequestsPage(
                title: 'سایر درخواست‌ها',
                subjectLabels: [
                  'ارائه گزارش',
                  'سایر',
                ],
              ),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _TrackCard extends StatelessWidget {
  const _TrackCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      radius: 18,
      glass: false,
      onTap: onTap,
      child: Row(
        children: [
          AccentIconBox(
            icon: icon,
            color: color,
            size: 48,
            iconSize: 24,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}
