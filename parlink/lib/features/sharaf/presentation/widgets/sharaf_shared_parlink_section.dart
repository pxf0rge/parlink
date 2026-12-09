import 'package:flutter/material.dart';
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
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F4EC),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: const Color(0xFFD0E6D8)),
              ),
              child: const Text(
                'سراسری',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF00A898),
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
        GridView.count(
          crossAxisCount: 3,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 0.88,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _SharedTile(
              title: 'دستیار هوشمند',
              subtitle: 'استودیوی AI قوانین',
              assetPath: 'assets/images/sharaf/ai.webp',
              accent: const Color(0xFF0284C7),
              onTap: () {
                SharafNav.push(context, const SharafAiStudioScreen());
              },
            ),
            _SharedTile(
              title: 'صفحهٔ نمایندگان',
              subtitle: 'مجلس شورای اسلامی',
              assetPath: 'assets/images/sharaf/parliament.webp',
              accent: const Color(0xFF1A1A1A),
              onTap: () {
                SharafNav.push(context, const RepresentativesPage());
              },
            ),
            _SharedTile(
              title: 'گفتگو با دفتر',
              subtitle: 'پیگیری و نامه‌نگاری',
              assetPath: 'assets/images/sharaf/chat.webp',
              accent: const Color(0xFF0D9488),
              onTap: () {
                SharafNav.push(context, const TrackingHubPage());
              },
            ),
            _SharedTile(
              title: 'خبرها و رسانه',
              subtitle: 'نشست‌ها و برنامه‌ها',
              assetPath: 'assets/images/sharaf/media.webp',
              accent: const Color(0xFFDC2626),
              onTap: () {
                SharafNav.push(context, const MediaHubPage());
              },
            ),
            _SharedTile(
              title: 'ملاقات و جلسه',
              subtitle: 'وقت دیدار با نماینده',
              assetPath: 'assets/images/sharaf/calendar.webp',
              accent: const Color(0xFFD97706),
              onTap: () {
                SharafNav.push(context, const MyMeetingsPage());
              },
            ),
            _SharedTile(
              title: 'شناخت مجلس',
              subtitle: 'بازی و بانک قوانین',
              assetPath: 'assets/images/sharaf/file.webp',
              accent: const Color(0xFF4F46E5),
              onTap: () {
                LawGameEntryRoute.open(context);
              },
            ),
          ],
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
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE1EBE8), width: 1.1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                assetPath,
                width: 44,
                height: 44,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Icon(
                  Icons.auto_awesome,
                  size: 32,
                  color: accent,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 9.5,
                  color: Color(0xFF5A6570),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
