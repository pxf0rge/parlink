import 'package:flutter/material.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/features/contact_requests/presentation/my_contact_requests_web_page.dart';
import 'package:parlink_web/features/meetings/presentation/my_meetings_page.dart';
import 'package:parlink_web/features/suggestions/presentation/my_suggestions_tracking_page.dart';
import 'package:parlink_web/features/support/loan_check_page.dart';

/// میز پیگیری متمرکز شهروند در نسخه وب:
/// پیگیری پیشنهادات، درخواست‌های ارتباط با نمایندگان، جلسات ملاقات و استعلامات مسکن.
class TrackingHubWebPage extends StatelessWidget {
  const TrackingHubWebPage({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'میز پیگیری متمرکز',
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'پیگیری برخط وضعیت درخواست‌ها، پیشنهادها و جلسات ثبت‌شده در پارلینک',
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 28),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 20,
                  mainAxisSpacing: 20,
                  childAspectRatio: 1.6,
                  children: [
                    _buildTrackingCard(
                      context,
                      icon: Icons.lightbulb_outline_rounded,
                      title: 'پیگیری پیشنهادهای مردمی',
                      subtitle:
                          'مشاهده وضعیت بررسی، حمایت‌های جمع‌آوری‌شده و بازخورد مسئولان',
                      badge: 'پیشنهادها',
                      color: const Color(0xFF0F766E),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const MySuggestionsTrackingWebPage(),
                          ),
                        );
                      },
                    ),
                    _buildTrackingCard(
                      context,
                      icon: Icons.mark_email_read_outlined,
                      title: 'درخواست‌های ارتباط با نماینده',
                      subtitle:
                          'پیگیری نامه‌ها، درخواست‌های اداری و پاسخ‌های رسمی دفتر نماینده',
                      badge: 'ارتباط مردمی',
                      color: const Color(0xFF2563EB),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const MyContactRequestsWebPage(),
                          ),
                        );
                      },
                    ),
                    _buildTrackingCard(
                      context,
                      icon: Icons.calendar_month_outlined,
                      title: 'جلسات و ملاقات‌های حضوری/مجازی',
                      subtitle:
                          'وضعیت درخواست‌های ملاقات، زمان‌بندی جلسات و ورود به جلسات مجازی',
                      badge: 'ملاقات‌ها',
                      color: const Color(0xFF7C3AED),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const MyMeetingsPage(),
                          ),
                        );
                      },
                    ),
                    _buildTrackingCard(
                      context,
                      icon: Icons.night_shelter_outlined,
                      title: 'استعلام مسکن و تسهیلات رفاهی',
                      subtitle:
                          'استعلام شرایط وام ودیعه و خرید مسکن، طرح‌های ملی و پیگیری درخواست',
                      badge: 'مسکن و رفاه',
                      color: const Color(0xFFD97706),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const LoanCheckPage(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTrackingCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required String badge,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: color, size: 26),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      badge,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      height: 1.4,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'مشاهده و پیگیری',
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.arrow_forward_rounded, color: color, size: 16),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
