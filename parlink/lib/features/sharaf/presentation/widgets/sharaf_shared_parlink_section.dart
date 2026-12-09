import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/law_game/presentation/shell/law_game_entry_route.dart';
import 'package:parlink/features/media/presentation/pages/media_hub_page.dart';
import 'package:parlink/features/meetings/presentation/pages/my_meetings_page.dart';
import 'package:parlink/features/representatives/presentation/pages/representatives_page.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_ai_studio_screen.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_back_header.dart';
import 'package:parlink/features/tracking/presentation/pages/tracking_hub_page.dart';

/// بخش‌های مشترک پارلینک (دستیار من، نمایندگان، دفاتر، خبرها، ملاقات و قوانین)
/// که طبق مشخصات سایت شرف (https://parlinkapp.ir/sharaf/app/)
/// بین تمام نقش‌ها مشترک است و با یک ساختار ماژولار پیاده‌سازی شده است.
class SharafSharedParlinkSection extends StatelessWidget {
  const SharafSharedParlinkSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'دستیار من و بخش‌های مشترک پارلینک',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A1A1A),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.backgroundAccent,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Text(
                'سراسری',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDark,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'دسترسی مستقیم نخبگان به امکانات تعاملی، دفاتر نمایندگان و دستیار هوشمند',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 11,
            color: Color(0xFF5A6570),
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            const columns = 3;
            const spacing = 10.0;
            final cardWidth =
                (constraints.maxWidth - spacing * (columns - 1)) / columns;
            final tiles = [
              _SharedTile(
                title: 'دستیار هوشمند',
                subtitle: 'استودیوی AI قوانین',
                assetPath: 'assets/images/sharaf/ai.webp',
                accent: AppColors.moduleSky,
                onTap: () {
                  SharafNav.push(context, const SharafAiStudioScreen());
                },
              ),
              _SharedTile(
                title: 'صفحهٔ نمایندگان',
                subtitle: 'مجلس شورای اسلامی',
                assetPath: 'assets/images/sharaf/parliament.webp',
                accent: AppColors.textPrimary,
                onTap: () {
                  SharafNav.push(context, const RepresentativesPage());
                },
              ),
              _SharedTile(
                title: 'گفتگو با دفتر',
                subtitle: 'پیگیری و نامه‌نگاری',
                assetPath: 'assets/images/sharaf/chat.webp',
                accent: AppColors.moduleTeal,
                onTap: () {
                  SharafNav.push(context, const TrackingHubPage());
                },
              ),
              _SharedTile(
                title: 'خبرها و رسانه',
                subtitle: 'نشست‌ها و برنامه‌ها',
                assetPath: 'assets/images/sharaf/media.webp',
                accent: AppColors.error,
                onTap: () {
                  SharafNav.push(context, const MediaHubPage());
                },
              ),
              _SharedTile(
                title: 'ملاقات و جلسه',
                subtitle: 'وقت دیدار با نماینده',
                assetPath: 'assets/images/sharaf/calendar.webp',
                accent: AppColors.moduleAmber,
                onTap: () {
                  SharafNav.push(context, const MyMeetingsPage());
                },
              ),
              _SharedTile(
                title: 'شناخت مجلس',
                subtitle: 'بازی و بانک قوانین',
                assetPath: 'assets/images/sharaf/file.webp',
                accent: AppColors.moduleIndigo,
                onTap: () {
                  LawGameEntryRoute.open(context);
                },
              ),
            ];

            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: tiles
                  .map((tile) => SizedBox(width: cardWidth, child: tile))
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

class _SharedTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final String assetPath;
  final Color accent;
  final VoidCallback onTap;

  const _SharedTile({
    required this.title,
    required this.subtitle,
    required this.assetPath,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border, width: 1),
      ),
      child: InkWell(
        onTap: onTap,
        child: AspectRatio(
          aspectRatio: 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  assetPath,
                  width: 54,
                  height: 54,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => Icon(
                    Icons.auto_awesome,
                    size: 36,
                    color: accent,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
