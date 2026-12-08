import 'package:flutter/material.dart';
import 'package:parlink/core/constants/app_assets.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/laws/presentation/pages/laws_page.dart';
import 'package:parlink/features/parliament/domain/parliament_content.dart';
import 'package:parlink/features/parliament/presentation/widgets/parliament_widgets.dart';

class ParliamentPage extends StatelessWidget {
  const ParliamentPage({super.key});

  void _openLaws(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const LawsPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          // ─── هدر ────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ParliamentContent.title,
                      style: textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      ParliamentContent.subtitle,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.55,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SurfaceCard(
                      padding: EdgeInsets.zero,
                      radius: 18,
                      showBorder: false,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Stack(
                          children: [
                            Image.asset(
                              AppAssets.majlisHero,
                              height: 160,
                              width: double.infinity,
                              fit: BoxFit.cover,
                            ),
                            Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.black.withValues(alpha: 0.05),
                                      Colors.black.withValues(alpha: 0.55),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              right: 16,
                              bottom: 16,
                              child: AccentIconBox(
                                icon: ParlinkIcons.book,
                                color: Colors.white,
                                size: 44,
                                iconSize: 22,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // ─── ۱. معرفی عمومی ─────────────────────────────────────
          SliverToBoxAdapter(
            child: ParliamentSectionHeader(
              title: ParliamentContent.overviewTitle,
              icon: Icons.info_outline_rounded,
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: Text(
                ParliamentContent.overviewBody,
                style: textTheme.bodyLarge?.copyWith(
                  height: 1.85,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 16)),
          const SliverToBoxAdapter(child: ParliamentStatRow()),

          const SliverToBoxAdapter(child: SizedBox(height: 16)),
          const SliverToBoxAdapter(
            child: ParliamentSectionHeader(
              title: 'هیئت رئیسه مجلس',
              icon: Icons.star_rounded,
            ),
          ),
          const SliverToBoxAdapter(child: ParliamentLeadershipCards()),

          // ─── ۳. وظایف و اختیارات ────────────────────────────────
          const SliverToBoxAdapter(
            child: ParliamentSectionHeader(
              title: 'وظایف و اختیارات مجلس',
              icon: Icons.assignment_rounded,
              subtitle: 'مجلس چه کارهایی انجام می‌دهد؟',
            ),
          ),
          const SliverToBoxAdapter(child: ParliamentDutiesGrid()),

          // ─── ۴. ساختار مجلس ─────────────────────────────────────
          const SliverToBoxAdapter(
            child: ParliamentSectionHeader(
              title: 'ساختار کلی مجلس',
              icon: Icons.account_tree_rounded,
              subtitle: 'از نمایندگان تا صحن علنی',
            ),
          ),
          const SliverToBoxAdapter(child: ParliamentStructureDiagram()),

          // ─── ۵. مسیر تصویب قانون ────────────────────────────────
          const SliverToBoxAdapter(
            child: ParliamentSectionHeader(
              title: 'مسیر قانون‌گذاری به زبان ساده',
              icon: Icons.route_rounded,
              subtitle: 'یک ایده چطور به قانون تبدیل می‌شود؟',
            ),
          ),
          const SliverToBoxAdapter(child: ParliamentLawTimeline()),

          // ─── دسترسی به قوانین ────────────────────────────────────
          const SliverToBoxAdapter(child: SizedBox(height: 28)),
          SliverToBoxAdapter(
            child: ParliamentActionCard(
              title: 'قوانین تصویب‌شده',
              description:
                  'قوانین از سال ۱۴۰۵ به بعد را با زبان ساده بخوانید',
              icon: ParlinkIcons.book,
              onTap: () => _openLaws(context),
            ),
          ),

          // ─── بخش‌های تکمیلی (expandable) ────────────────────────
          const SliverToBoxAdapter(child: SizedBox(height: 28)),
          const SliverToBoxAdapter(
            child: ParliamentSectionHeader(
              title: 'بیشتر بدانید',
              icon: Icons.view_agenda_rounded,
              subtitle: 'روی هر بخش بزنید تا بیشتر بخوانید',
            ),
          ),
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final section = ParliamentContent.sections[index];
                return ParliamentExpandableSection(
                  section: section,
                  initiallyExpanded: false,
                );
              },
              childCount: ParliamentContent.sections.length,
            ),
          ),

          // ─── کمیسیون‌های ویژه ────────────────────────────────────
          const SliverToBoxAdapter(child: SizedBox(height: 28)),
          const SliverToBoxAdapter(
            child: ParliamentSectionHeader(
              title: 'کمیسیون‌های ویژه',
              icon: Icons.admin_panel_settings_rounded,
              subtitle: '۶ کمیسیون با کارهای خاص',
            ),
          ),
          const SliverToBoxAdapter(
            child: ParliamentCommissionGrid(
                commissions: ParliamentContent.privilegedCommissions),
          ),

          // ─── کمیسیون‌های تخصصی ───────────────────────────────────
          const SliverToBoxAdapter(child: SizedBox(height: 28)),
          const SliverToBoxAdapter(
            child: ParliamentSectionHeader(
              title: 'کمیسیون‌های تخصصی',
              icon: Icons.grid_view_rounded,
              subtitle: '۱۳ گروه برای بررسی موضوعات مختلف',
            ),
          ),
          const SliverToBoxAdapter(
            child: ParliamentCommissionGrid(
                commissions: ParliamentContent.expertCommissions),
          ),

          // ─── تاریخچه ────────────────────────────────────────────
          const SliverToBoxAdapter(child: SizedBox(height: 28)),
          const SliverToBoxAdapter(
            child: ParliamentSectionHeader(
              title: 'تاریخچه مجلس',
              icon: Icons.history_edu_rounded,
              subtitle: 'از مشروطه تا امروز',
            ),
          ),
          const SliverToBoxAdapter(child: ParliamentTimeline()),

          // ─── رؤسای مجلس ──────────────────────────────────────────
          const SliverToBoxAdapter(child: SizedBox(height: 28)),
          const SliverToBoxAdapter(
            child: ParliamentSectionHeader(
              title: 'رؤسای مجلس پس از انقلاب',
              icon: Icons.timeline_rounded,
            ),
          ),
          const SliverToBoxAdapter(
            child: ParliamentBulletList(
                items: ParliamentContent.formerSpeakers),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }
}
