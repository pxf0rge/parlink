import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/router/app_shell_nav.dart';
import 'package:parlink/core/semantics/app_semantics.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/notifications/presentation/pages/notification_settings_page.dart';
import 'package:parlink/features/notifications/presentation/pages/notifications_page.dart';
import 'package:parlink/features/sharaf/domain/entities/sharaf_role.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_field_board_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_form_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_parliament_bridge_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_presskit_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_student_task_screen.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_add_post_dialog.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_add_work_dialog.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_back_header.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_badge_shelf_dialog.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_portfolio_item_card.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_post_card.dart';

/// توابع کمکی مشترک برای پروفایل شرف و نمایش چندزاویه‌ای بر اساس نقش.
abstract final class SharafProfileHelper {
  static List<Map<String, dynamic>> filterByPerspective(
    List<dynamic> items,
    String perspective,
  ) {
    return items.whereType<Map<String, dynamic>>().where((item) {
      if (perspective == 'peer') {
        final aud = item['audience']?.toString();
        return aud != 'rep' && aud != 'owner';
      }
      return true;
    }).toList();
  }

  static bool isSchoolRole(String roleId) =>
      roleId == 'school' || roleId == 'school_student';

  static bool shouldApplyStudentShield(String roleId, String perspective) =>
      isSchoolRole(roleId) && perspective != 'owner';

  static String maskStudentName(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    final first = parts.isNotEmpty && parts.first.isNotEmpty
        ? parts.first
        : 'دانش‌آموز';
    return '$first (دانش‌آموز دوره متوسطه)';
  }

  static String normalizeRoleId(String roleId) {
    return switch (roleId) {
      'academia' || 'university_prof' => 'university_prof',
      'expert' || 'specialist' => 'specialist',
      'innovation' || 'young_innovator' => 'young_innovator',
      'ngo' || 'civic_lead' => 'civic_lead',
      'media' || 'press_rep' => 'press_rep',
      'student' || 'school' => 'student',
      'mp_office' || 'mp_rep' => 'mp_rep',
      _ => roleId,
    };
  }

  static void openRolePrimaryAction(BuildContext context, SharafRole role) {
    final normalized = normalizeRoleId(role.id);
    Widget destination;
    switch (normalized) {
      case 'university_prof':
        destination = const SharafFormScreen(kind: 'research');
      case 'specialist':
        destination = const SharafFormScreen(kind: 'lesson');
      case 'young_innovator':
        destination = const SharafFormScreen(kind: 'pilot');
      case 'civic_lead':
        destination = const SharafFieldBoardScreen();
      case 'press_rep':
        destination = const SharafPresskitScreen();
      case 'student':
        destination = const SharafStudentTaskScreen();
      case 'mp_rep':
        destination = const SharafParliamentBridgeScreen();
      default:
        destination = const SharafFormScreen(kind: 'research');
    }
    SharafNav.push(context, destination);
  }
}

/// بنر نقش شرف در بالای نمایه حرفه‌ای.
class SharafProfileCoverCard extends StatelessWidget {
  final SharafRole role;

  const SharafProfileCoverCard({super.key, required this.role});

  @override
  Widget build(BuildContext context) {
    return AppSemantics(
      identifier: SemanticsIds.profileSharafBanner,
      label: 'پارلینک شرف، ${role.titleFa}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF00A898), Color(0xFF0D9488)],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'پارلینک شرف',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${role.titleFa} · نمایهٔ حرفه‌ای',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11.5,
                      color: Color(0xFFE6F4F0),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(40),
                shape: BoxShape.circle,
              ),
              child: ClipOval(
                child: Image.asset(
                  role.imageAsset,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                    Icons.person,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// ردیف ۳ شاخص فعالیت شرف (فعالیت قابل‌نمایش، نمونه‌کار، بازخورد نمونه).
class SharafMetricsRow extends StatelessWidget {
  final int postsCount;
  final int worksCount;
  final int contributionsCount;

  const SharafMetricsRow({
    super.key,
    required this.postsCount,
    required this.worksCount,
    required this.contributionsCount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _MetricItem(count: postsCount, label: 'فعالیت قابل‌نمایش'),
        _MetricItem(count: worksCount, label: 'نمونه‌کار'),
        _MetricItem(count: contributionsCount, label: 'بازخورد نمونه'),
      ],
    );
  }
}

class _MetricItem extends StatelessWidget {
  final int count;
  final String label;

  const _MetricItem({required this.count, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            '$count',
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: Color(0xFF00A898),
            ),
          ),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 10,
              color: Color(0xFF8A939C),
            ),
          ),
        ],
      ),
    );
  }
}

/// بنر خلاصهٔ ویژه نماینده مجلس در زاویه دید «نماینده مجلس».
class SharafRepresentativeSummaryBanner extends StatelessWidget {
  const SharafRepresentativeSummaryBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.account_balance_rounded, size: 22, color: Color(0xFFD97706)),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'خلاصهٔ مناسب نماینده',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF92400E),
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'مرور شواهد، تهیهٔ یادداشت سیاستی و روشن‌کردن پرسش پژوهشی. نمونه‌کار و فعالیت مرتبط را ببینید؛ امتیاز مسیر، رتبهٔ حرفه‌ای این فرد نیست.',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11.5,
                    height: 1.5,
                    color: Color(0xFFB45309),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// بخش مشترک دکمه‌های ثبت محتوا + تب‌های نمونه‌کار، یادداشت و مشارکت‌های تقنینی.
class SharafPortfolioContentSection extends StatefulWidget {
  final SharafRepository repository;
  final List<Map<String, dynamic>> works;
  final List<Map<String, dynamic>> posts;
  final List<dynamic> contributions;
  final bool isOwner;
  final VoidCallback onRefresh;

  const SharafPortfolioContentSection({
    super.key,
    required this.repository,
    required this.works,
    required this.posts,
    required this.contributions,
    required this.isOwner,
    required this.onRefresh,
  });

  @override
  State<SharafPortfolioContentSection> createState() =>
      _SharafPortfolioContentSectionState();
}

class _SharafPortfolioContentSectionState
    extends State<SharafPortfolioContentSection>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.isOwner) ...[
          Row(
            children: [
              Expanded(
                child: AppSemantics(
                  identifier: SemanticsIds.profileSharafAddWork,
                  label: 'افزودن نمونه‌کار',
                  button: true,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      SharafAddWorkDialog.show(
                        context,
                        repository: widget.repository,
                        onWorkAdded: () {
                          widget.onRefresh();
                          AppShellNav.notifyProfileUpdated();
                        },
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00A898),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text(
                      'افزودن نمونه‌کار',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AppSemantics(
                  identifier: SemanticsIds.profileSharafAddPost,
                  label: 'انتشار یادداشت',
                  button: true,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      SharafAddPostDialog.show(
                        context,
                        repository: widget.repository,
                        onPostAdded: () {
                          widget.onRefresh();
                          AppShellNav.notifyProfileUpdated();
                        },
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF00A898),
                      side: const BorderSide(color: Color(0xFF00A898)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.edit_note_rounded, size: 18),
                    label: const Text(
                      'انتشار یادداشت',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
        ],
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFD6EBE4)),
          ),
          child: TabBar(
            controller: _tabController,
            labelColor: const Color(0xFF00A898),
            unselectedLabelColor: const Color(0xFF8A939C),
            indicatorColor: const Color(0xFF00A898),
            indicatorWeight: 3,
            labelStyle: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
            tabs: [
              Tab(
                child: Text('نمونه‌کارها (${widget.works.length})').withSemantics(
                  identifier: SemanticsIds.profileSharafTabWorks,
                  label: 'نمونه‌کارها',
                  button: true,
                ),
              ),
              Tab(
                child: Text('یادداشت‌ها (${widget.posts.length})').withSemantics(
                  identifier: SemanticsIds.profileSharafTabPosts,
                  label: 'یادداشت‌ها',
                  button: true,
                ),
              ),
              Tab(
                child: Text('مشارکت‌ها (${widget.contributions.length})')
                    .withSemantics(
                  identifier: SemanticsIds.profileSharafTabContributions,
                  label: 'مشارکت‌ها',
                  button: true,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AnimatedBuilder(
          animation: _tabController,
          builder: (context, _) {
            final tabIndex = _tabController.index;
            if (tabIndex == 0) {
              if (widget.works.isEmpty) {
                return _EmptyTabBox(
                  'هنوز نمونه‌کاری در این زاویه دید ثبت نشده است.',
                );
              }
              return Column(
                children: widget.works
                    .map((w) => SharafPortfolioItemCard(work: w))
                    .toList(),
              );
            }
            if (tabIndex == 1) {
              if (widget.posts.isEmpty) {
                return _EmptyTabBox('هنوز یادداشتی منتشر نشده است.');
              }
              return Column(
                children: widget.posts
                    .map((p) => SharafPostCard(post: p))
                    .toList(),
              );
            }
            if (widget.contributions.isEmpty) {
              return _EmptyTabBox('هنوز مشارکتی ثبت نشده است.');
            }
            return Column(
              children: widget.contributions.map((c) {
                final cm = c as Map<String, dynamic>;
                final rawStatus = cm['status']?.toString() ?? 'submitted';
                final (statusLabel, statusBg, statusColor) = switch (rawStatus) {
                  'draft' => ('پیش‌نویس', const Color(0xFFF3F4F6), const Color(0xFF4B5563)),
                  'revise_requested' => ('نیازمند اصلاح', const Color(0xFFFFF0EB), const Color(0xFFB33828)),
                  'reviewing' => ('در حال بررسی', const Color(0xFFF3E8FF), const Color(0xFF7C3AED)),
                  'approved' => ('تأییدشده', const Color(0xFFDCFCE7), const Color(0xFF15803D)),
                  'packet_ready' => ('در بسته مجلس', const Color(0xFFD1FAE5), const Color(0xFF047857)),
                  _ => ('ارسال‌شده', const Color(0xFFDBEAFE), const Color(0xFF1D4ED8)),
                };
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFD6EBE4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.description_rounded,
                        size: 18,
                        color: Color(0xFF0F766E),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cm['title']?.toString() ?? 'پیشنهاد سیاستی',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if ((cm['issue_title']?.toString() ?? '').isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                cm['issue_title'].toString(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 11,
                                  color: Color(0xFF5A6570),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}

class _EmptyTabBox extends StatelessWidget {
  final String message;
  const _EmptyTabBox(this.message);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD6EBE4)),
      ),
      child: Center(
        child: Text(
          message,
          style: const TextStyle(
            fontFamily: 'Vazirmatn',
            color: Color(0xFF8A939C),
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

/// کارت مدیریت نمایه شرف (حریم خصوصی، نشان‌ها و ویرایش اطلاعات تخصصی).
class SharafProfileManagementCard extends StatelessWidget {
  final VoidCallback onPrivacyTap;
  final VoidCallback onBadgesTap;
  final VoidCallback? onEditProfessionalTap;
  final VoidCallback? onRoleActionTap;
  final String? roleActionLabel;
  final String title;

  const SharafProfileManagementCard({
    super.key,
    required this.onPrivacyTap,
    required this.onBadgesTap,
    this.onEditProfessionalTap,
    this.onRoleActionTap,
    this.roleActionLabel,
    this.title = 'مدیریت پروفایل',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F1E19),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFD6EBE4)),
          ),
          child: Column(
            children: [
              _ManagementTile(
                semanticsId: SemanticsIds.profileSharafPrivacy,
                icon: Icons.lock_outline_rounded,
                iconColor: const Color(0xFF00A898),
                title: 'چه چیزهایی به چه کسی نمایش داده شود؟',
                onTap: onPrivacyTap,
                isTop: true,
                isBottom: false,
              ),
              const Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: Color(0xFFE5EFEA),
              ),
              _ManagementTile(
                semanticsId: SemanticsIds.profileSharafBadges,
                icon: Icons.military_tech_outlined,
                iconColor: const Color(0xFFD97706),
                title: 'مسیر و نشان‌های من',
                onTap: onBadgesTap,
                isTop: false,
                isBottom:
                    onEditProfessionalTap == null && onRoleActionTap == null,
              ),
              if (onEditProfessionalTap != null) ...[
                const Divider(
                  height: 1,
                  indent: 16,
                  endIndent: 16,
                  color: Color(0xFFE5EFEA),
                ),
                _ManagementTile(
                  semanticsId: SemanticsIds.profileSharafEditProfessional,
                  icon: Iconsax.briefcase_copy,
                  iconColor: const Color(0xFF0284C7),
                  title: 'ویرایش مشخصات تخصصی و سازمانی',
                  onTap: onEditProfessionalTap!,
                  isTop: false,
                  isBottom: onRoleActionTap == null,
                ),
              ],
              if (onRoleActionTap != null && roleActionLabel != null) ...[
                const Divider(
                  height: 1,
                  indent: 16,
                  endIndent: 16,
                  color: Color(0xFFE5EFEA),
                ),
                _ManagementTile(
                  semanticsId: 'profile.sharaf.role_action',
                  icon: Iconsax.flash_1_copy,
                  iconColor: const Color(0xFF059669),
                  title: roleActionLabel!,
                  onTap: onRoleActionTap!,
                  isTop: false,
                  isBottom: false,
                ),
              ],
              const Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: AppColors.divider,
              ),
              _ManagementTile(
                semanticsId: 'profile.sharaf.notifications',
                icon: Icons.notifications_none_rounded,
                iconColor: AppColors.primary,
                title: 'اعلان‌ها',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const NotificationsPage()),
                ),
                isTop: false,
                isBottom: false,
              ),
              const Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: AppColors.divider,
              ),
              _ManagementTile(
                semanticsId: 'profile.sharaf.notification_settings',
                icon: Icons.settings_outlined,
                iconColor: AppColors.textSecondary,
                title: 'تنظیمات اعلان‌ها',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const NotificationSettingsPage(),
                  ),
                ),
                isTop: false,
                isBottom: true,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ManagementTile extends StatelessWidget {
  final String semanticsId;
  final IconData icon;
  final Color iconColor;
  final String title;
  final VoidCallback onTap;
  final bool isTop;
  final bool isBottom;

  const _ManagementTile({
    required this.semanticsId,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.onTap,
    required this.isTop,
    required this.isBottom,
  });

  @override
  Widget build(BuildContext context) {
    return AppSemantics(
      identifier: semanticsId,
      label: title,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.vertical(
          top: isTop ? const Radius.circular(18) : Radius.zero,
          bottom: isBottom ? const Radius.circular(18) : Radius.zero,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(icon, color: iconColor, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_back_ios_new_rounded,
                size: 14,
                color: Color(0xFF8A939C),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// مودال تنظیمات حریم خصوصی نمایه شرف (مقداردهی‌شده از داده‌های واقعی سرور).
class SharafPrivacySettingsSheet {
  static Future<void> show(
    BuildContext context, {
    required SharafRepository repository,
    Map<String, dynamic>? initialSettings,
    required VoidCallback onSaved,
  }) {
    bool readFlag(String key, bool fallback) {
      final raw = initialSettings?[key];
      if (raw is bool) return raw;
      if (raw == 1 || raw == '1' || raw == 'true') return true;
      if (raw == 0 || raw == '0' || raw == 'false') return false;
      return fallback;
    }

    bool about = readFlag('about', true);
    bool skills = readFlag('skills', true);
    bool works = readFlag('works', true);
    bool posts = readFlag('posts', true);
    bool available = readFlag('available', true);
    bool saving = false;

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Iconsax.security_safe_copy,
                            color: Color(0xFF00A898),
                            size: 22,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'تنظیمات حریم خصوصی و دسترسی اعضا',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F1E19),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SwitchListTile(
                        title: const Text(
                          'نمایش درباره من و سوابق شغلی',
                          style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12),
                        ),
                        value: about,
                        activeTrackColor: const Color(0xFF00A898),
                        onChanged: (v) => setModalState(() => about = v),
                      ),
                      SwitchListTile(
                        title: const Text(
                          'نمایش تخصص‌ها و برچسب‌های علمی',
                          style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12),
                        ),
                        value: skills,
                        activeTrackColor: const Color(0xFF00A898),
                        onChanged: (v) => setModalState(() => skills = v),
                      ),
                      SwitchListTile(
                        title: const Text(
                          'نمایش نمونه‌کارها برای اعضای همتا',
                          style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12),
                        ),
                        value: works,
                        activeTrackColor: const Color(0xFF00A898),
                        onChanged: (v) => setModalState(() => works = v),
                      ),
                      SwitchListTile(
                        title: const Text(
                          'نمایش یادداشت‌ها و مقالات',
                          style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12),
                        ),
                        value: posts,
                        activeTrackColor: const Color(0xFF00A898),
                        onChanged: (v) => setModalState(() => posts = v),
                      ),
                      SwitchListTile(
                        title: const Text(
                          'اعلام آمادگی برای دعوت به کارگروه‌های تخصصی',
                          style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12),
                        ),
                        value: available,
                        activeTrackColor: const Color(0xFF00A898),
                        onChanged: (v) => setModalState(() => available = v),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: saving
                              ? null
                              : () async {
                                  setModalState(() => saving = true);
                                  try {
                                    await repository.updatePrivacy({
                                      'about': about,
                                      'skills': skills,
                                      'works': works,
                                      'posts': posts,
                                      'available': available,
                                    });
                                    if (!context.mounted) return;
                                    Navigator.pop(ctx);
                                    onSaved();
                                  } catch (e) {
                                    if (!context.mounted) return;
                                    setModalState(() => saving = false);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('خطا در ذخیره تنظیمات: $e'),
                                        backgroundColor: AppColors.error,
                                      ),
                                    );
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF00A898),
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'ذخیره و دیدن پیش‌نمایش',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

/// مودال ویرایش مشخصات حرفه‌ای و سازمانی در پارلینک شرف.
class SharafEditProfessionalSheet extends StatefulWidget {
  final SharafRepository repository;
  final String initialFullName;
  final String roleId;
  final String? initialOrganization;
  final String? initialTitle;
  final String? initialExpertiseArea;
  final VoidCallback onSaved;

  const SharafEditProfessionalSheet({
    super.key,
    required this.repository,
    required this.initialFullName,
    required this.roleId,
    this.initialOrganization,
    this.initialTitle,
    this.initialExpertiseArea,
    required this.onSaved,
  });

  static Future<void> show(
    BuildContext context, {
    required SharafRepository repository,
    required String initialFullName,
    required String roleId,
    String? initialOrganization,
    String? initialTitle,
    String? initialExpertiseArea,
    required VoidCallback onSaved,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SharafEditProfessionalSheet(
        repository: repository,
        initialFullName: initialFullName,
        roleId: roleId,
        initialOrganization: initialOrganization,
        initialTitle: initialTitle,
        initialExpertiseArea: initialExpertiseArea,
        onSaved: onSaved,
      ),
    );
  }

  @override
  State<SharafEditProfessionalSheet> createState() =>
      _SharafEditProfessionalSheetState();
}

class _SharafEditProfessionalSheetState
    extends State<SharafEditProfessionalSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _orgController;
  late final TextEditingController _titleController;
  late final TextEditingController _focusController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialFullName);
    _orgController = TextEditingController(text: widget.initialOrganization ?? '');
    _titleController = TextEditingController(text: widget.initialTitle ?? '');
    _focusController =
        TextEditingController(text: widget.initialExpertiseArea ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _orgController.dispose();
    _titleController.dispose();
    _focusController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await widget.repository.onboard(
        fullName: _nameController.text.trim(),
        roleId: widget.roleId,
        organization: _orgController.text.trim(),
        title: _titleController.text.trim(),
        expertiseArea: _focusController.text.trim(),
      );
      if (!mounted) return;
      Navigator.pop(context);
      widget.onSaved();
      AppShellNav.notifyProfileUpdated();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('مشخصات تخصصی شرف با موفقیت به‌روزرسانی شد.'),
          backgroundColor: Color(0xFF059669),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطا در ذخیره مشخصات: $e'),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Iconsax.briefcase_copy,
                      color: AppColors.primaryDark,
                      size: 22,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'ویرایش مشخصات تخصصی پارلینک شرف',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'نام نمایشی در شرف *',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'نام الزامی است' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _orgController,
                  decoration: InputDecoration(
                    labelText: 'دانشگاه، سازمان یا مجموعه',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: 'سمت، مرتبه علمی یا عنوان شغلی',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _focusController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'حوزه تمرکز و تخصص',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00A898),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            'ذخیره تغییرات',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontWeight: FontWeight.w800,
                            ),
                          ),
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

/// نشانگر پروفایل شرف برای کاربری که هنوز پرونده شرف ندارد.
Future<void> showSharafBadgesHelper(
  BuildContext context, {
  required List<dynamic> badges,
}) {
  return SharafBadgeShelfDialog.show(context, badges: badges);
}
