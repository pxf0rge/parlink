import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:parlink/core/router/app_shell_nav.dart';
import 'package:parlink/core/semantics/app_semantics.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/auth/data/auth_session_storage.dart';
import 'package:parlink/features/notifications/data/notifications_store.dart';
import 'package:parlink/features/notifications/presentation/pages/notification_settings_page.dart';
import 'package:parlink/features/notifications/presentation/pages/notifications_page.dart';
import 'package:parlink/features/profile/presentation/pages/profile_page.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_issue_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_record_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_user_model.dart';
import 'package:parlink/features/sharaf/data/repositories/sharaf_repository_impl.dart';
import 'package:parlink/features/sharaf/domain/entities/sharaf_role.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_auth_cubit.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_home_cubit.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_ai_studio_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_collaborations_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_field_board_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_form_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_issue_detail_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_issues_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_parliament_bridge_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_presskit_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_profile_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_student_task_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_workspace_screen.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_back_header.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_bottom_nav.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_role_hero_card.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_shared_parlink_section.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_top_header.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_user_avatar.dart';

/// صفحه اصلی و میز کار پارلینک شرف با داشبورد زنده متناسب با هر یک از ۷ نقش مصوب.
class SharafHomeScreen extends StatelessWidget {
  final bool isStandalone;
  final SharafRepository? repository;

  const SharafHomeScreen({
    super.key,
    this.isStandalone = true,
    this.repository,
  });

  @override
  Widget build(BuildContext context) {
    final repo = repository ?? SharafRepositoryImpl();
    Widget content = _SharafHomeView(
      isStandalone: isStandalone,
      repository: repository,
    );

    try {
      context.read<SharafHomeCubit>();
    } catch (_) {
      content = BlocProvider(
        create: (context) => SharafHomeCubit(repo)..loadDashboardData(),
        child: content,
      );
    }

    try {
      context.read<SharafAuthCubit>();
      return content;
    } catch (_) {
      return BlocProvider(
        create: (context) => SharafAuthCubit(repo)..checkAuth(),
        child: content,
      );
    }
  }
}

class _SharafHomeView extends StatefulWidget {
  final bool isStandalone;
  final SharafRepository? repository;

  const _SharafHomeView({
    this.isStandalone = true,
    this.repository,
  });

  @override
  State<_SharafHomeView> createState() => _SharafHomeViewState();
}

class _SharafHomeViewState extends State<_SharafHomeView> {
  late int _lastSeenRevision;

  @override
  void initState() {
    super.initState();
    _lastSeenRevision = AppShellNav.profileRefreshRevision.value;
    AppShellNav.profileRefreshRevision.addListener(_onProfileRevision);
    NotificationsStore.instance.ensureLoaded();
  }

  @override
  void dispose() {
    AppShellNav.profileRefreshRevision.removeListener(_onProfileRevision);
    super.dispose();
  }

  void _onProfileRevision() {
    if (!mounted) return;
    final rev = AppShellNav.profileRefreshRevision.value;
    if (rev != _lastSeenRevision) {
      _lastSeenRevision = rev;
      context.read<SharafAuthCubit>().checkAuth();
      context.read<SharafHomeCubit>().refresh();
    }
  }

  void _goToProfile(BuildContext context) {
    if (!widget.isStandalone) {
      AppShellNav.goToProfile();
      return;
    }
    context.read<SharafHomeCubit>().setTab(3);
  }

  void _goToTab(int index) {
    if (!widget.isStandalone) {
      if (index == 1) {
        _openIssues(context);
      } else if (index == 2) {
        _openCollaborations(context);
      } else if (index == 3) {
        _goToProfile(context);
      }
      return;
    }
    context.read<SharafHomeCubit>().setTab(index);
  }

  Future<void> _pushAndRefresh(BuildContext context, Widget destination) async {
    SharafHomeCubit? homeCubit;
    try {
      homeCubit = context.read<SharafHomeCubit>();
    } catch (_) {}
    await SharafNav.push(context, destination);
    if (!context.mounted) return;
    homeCubit?.refresh();
  }

  void _openIssues(BuildContext context) {
    _pushAndRefresh(
      context,
      SharafIssuesScreen(repository: widget.repository),
    );
  }

  void _openCollaborations(BuildContext context) {
    _pushAndRefresh(
      context,
      SharafCollaborationsScreen(repository: widget.repository),
    );
  }

  String _normalizeRoleId(String rawRoleId) {
    return switch (rawRoleId) {
      'academia' || 'university_prof' => 'university_prof',
      'expert' || 'specialist' => 'specialist',
      'innovation' || 'young_innovator' => 'young_innovator',
      'ngo' || 'civic_lead' => 'civic_lead',
      'media' || 'press_rep' => 'press_rep',
      'student' || 'school' => 'student',
      'mp_office' || 'mp_rep' => 'mp_rep',
      _ => rawRoleId,
    };
  }

  SharafIssueModel? _primaryIssue(SharafHomeState homeState) {
    if (homeState.issues.isNotEmpty) {
      return homeState.issues.first;
    }
    return null;
  }

  String _primaryIssueId(SharafHomeState homeState) {
    return _primaryIssue(homeState)?.id ?? 'water';
  }

  String _primaryIssueTitle(SharafHomeState homeState) {
    return _primaryIssue(homeState)?.titleFa ?? 'حکمرانی آب';
  }

  double _resolveProfileProgress(SharafUserModel user, SharafHomeState homeState) {
    final fromOverview = homeState.profileCompletion;
    if (fromOverview != null) {
      return fromOverview.clamp(0.2, 1.0);
    }
    var score = 0.2;
    if (user.fullName.trim().isNotEmpty) score += 0.16;
    if ((user.organization ?? '').trim().isNotEmpty) score += 0.16;
    if ((user.title ?? '').trim().isNotEmpty) score += 0.16;
    if ((user.expertiseArea ?? '').trim().isNotEmpty) score += 0.16;
    if ((user.avatarUrl ?? '').trim().isNotEmpty) score += 0.16;
    return double.parse(score.clamp(0.2, 1.0).toStringAsFixed(2));
  }

  int _resolveImpactScore(SharafUserModel user, SharafHomeState homeState) {
    final fromGamification = int.tryParse(homeState.gamification['impact_score']?.toString() ?? '');
    if (fromGamification != null) return fromGamification;
    final overviewUser = homeState.homeOverview['user'];
    if (overviewUser is Map) {
      final fromOv = int.tryParse(overviewUser['impact_score']?.toString() ?? '');
      if (fromOv != null) return fromOv;
    }
    return user.impactScore;
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<SharafAuthCubit>().state;
    if (authState is! SharafAuthenticated) {
      final isResolving = authState is SharafAuthLoading || authState is SharafAuthInitial;
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: isResolving
              ? const CircularProgressIndicator(color: Color(0xFF00A898))
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.person_off_outlined, size: 42, color: Color(0xFF8A939C)),
                      const SizedBox(height: 12),
                      const Text(
                        'ورود شما به شرف کامل نشده است. لطفاً دوباره تلاش کنید.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () => context.read<SharafAuthCubit>().checkAuth(),
                        child: const Text('تلاش مجدد', style: TextStyle(fontFamily: 'Vazirmatn')),
                      ),
                    ],
                  ),
                ),
        ),
      );
    }

    return BlocBuilder<SharafHomeCubit, SharafHomeState>(
      builder: (context, homeState) {
        final body = _buildTabs(context);
        return Scaffold(
          backgroundColor: AppColors.background,
          body: widget.isStandalone
              ? DecoratedBox(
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
                  child: body,
                )
              : body,
          bottomNavigationBar: widget.isStandalone
              ? SharafBottomNav(
                  currentIndex: homeState.currentTab,
                  onTabSelected: _goToTab,
                )
              : null,
        );
      },
    );
  }

  Widget _buildTabs(BuildContext context) {
    return BlocBuilder<SharafHomeCubit, SharafHomeState>(
      builder: (context, homeState) {
        final authState = context.watch<SharafAuthCubit>().state;
        if (authState is! SharafAuthenticated) {
          return const SizedBox.shrink();
        }
        final user = authState.user;
        final role = authState.role;

        return Column(
          children: [
            ListenableBuilder(
              listenable: NotificationsStore.instance,
              builder: (context, _) => SharafTopHeader(
                user: user,
                role: role,
                unreadNoticesCount: NotificationsStore.instance.unreadCount,
                onNotificationsTap: () {
                  Navigator.of(context)
                      .push(
                        MaterialPageRoute(
                          builder: (_) => const NotificationsPage(),
                        ),
                      )
                      .then((_) => NotificationsStore.instance.refresh(quiet: true));
                },
                onSettingsTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const NotificationSettingsPage(),
                    ),
                  );
                },
                onProfileTap: () => _goToProfile(context),
              ),
            ),
            Expanded(
              child: widget.isStandalone
                  ? IndexedStack(
                      index: homeState.currentTab,
                      children: [
                        _buildHomeTab(context, homeState, role, user),
                        SharafIssuesScreen(
                          repository: widget.repository,
                          useSafeArea: false,
                        ),
                        SharafCollaborationsScreen(
                          repository: widget.repository,
                          useSafeArea: false,
                        ),
                        const _SharafStandaloneProfileTab(),
                      ],
                    )
                  : _buildHomeTab(context, homeState, role, user),
            ),
          ],
        );
      },
    );
  }

  Widget _buildHomeTab(
    BuildContext context,
    SharafHomeState state,
    SharafRole role,
    SharafUserModel user,
  ) {
    final normalizedRoleId = _normalizeRoleId(role.id);

    return RefreshIndicator(
      onRefresh: () => context.read<SharafHomeCubit>().refresh(),
      color: role.accentColor,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ۱. هویت و خوش‌آمدگویی کاربر با حلقه درصد تکمیل و آواتار
            _buildUserProfileHeader(context, role, user, state),
            const SizedBox(height: 12),

            // ۲. ردیف حوزه تمرکز و نشان امتیاز مسیر
            _buildFocusRow(context, role, user, state),
            const SizedBox(height: 14),

            // ۳. کارت بنر هیرو اختصاصی نقش
            SharafRoleHeroCard(
              role: role,
              onActionPressed: () => _handleHeroAction(context, normalizedRoleId, state),
            ),
            const SizedBox(height: 16),

            // ۴. سرتیتر امکانات [نقش] و تعداد ۱۲ ابزار
            _buildSectionHead(
              'امکانات ${role.shortTitle.isNotEmpty ? role.shortTitle : role.titleFa}',
              '۱۲ ابزار',
            ),
            const SizedBox(height: 10),

            // ۵. شبکه ۱۲ ابزار اختصاصی نقش در ۳ ستون
            _buildFeatureGrid(context, role, state, normalizedRoleId),
            const SizedBox(height: 18),

            // ۶. کارت مسیر تا مجلس
            _buildBridgeHome(context, role, state),
            const SizedBox(height: 16),

            // ۷. ادامه کارهای من (متصل به پیش‌نویس‌ها، بازبینی‌ها، دعوت‌ها و کارگروه‌ها)
            _buildContinueWorkSection(context, role, state),
            const SizedBox(height: 16),

            // ۸. نشان‌ها و قدم‌های همراهی (متصل به وضعیت گیمیفیکیشن)
            _buildQuestCompact(context, state),
            const SizedBox(height: 16),

            // ۹. رویدادها و جلسات استماع تخصصی (متصل به جدول sharaf_events)
            _buildEventTeaser(context, role, state, normalizedRoleId),
            const SizedBox(height: 22),

            // ۱۰. بخش‌های مشترک پارلینک
            const SharafSharedParlinkSection(),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  void _handleHeroAction(BuildContext context, String normalizedRoleId, SharafHomeState homeState) {
    final issueId = _primaryIssueId(homeState);
    final issueTitle = _primaryIssueTitle(homeState);
    final Widget destination = switch (normalizedRoleId) {
      'university_prof' =>
        SharafFormScreen(issueId: issueId, issueTitle: issueTitle, kind: 'research', repository: widget.repository),
      'specialist' =>
        SharafFormScreen(issueId: issueId, issueTitle: issueTitle, kind: 'lesson', repository: widget.repository),
      'young_innovator' =>
        SharafFormScreen(issueId: issueId, issueTitle: issueTitle, kind: 'pilot', repository: widget.repository),
      'civic_lead' => SharafFieldBoardScreen(repository: widget.repository),
      'press_rep' => SharafPresskitScreen(issueId: issueId, repository: widget.repository),
      'student' => SharafStudentTaskScreen(repository: widget.repository),
      'mp_rep' => SharafParliamentBridgeScreen(issueId: issueId, repository: widget.repository),
      _ => SharafFormScreen(issueId: issueId, issueTitle: issueTitle, kind: 'research', repository: widget.repository),
    };
    _pushAndRefresh(context, destination);
  }

  Widget _buildUserProfileHeader(
    BuildContext context,
    SharafRole role,
    SharafUserModel user,
    SharafHomeState homeState,
  ) {
    final fullName = user.fullName.isNotEmpty ? user.fullName : role.titleFa;
    final org = user.organization?.isNotEmpty == true ? user.organization! : '';
    final roleJob = user.title?.isNotEmpty == true
        ? user.title!
        : (role.jobFa.isNotEmpty ? role.jobFa : role.titleFa);
    final shortTitle = role.shortTitle.isNotEmpty ? role.shortTitle : role.titleFa;
    final subLine = org.isNotEmpty ? '$org · $roleJob' : roleJob;
    final profileProgress = _resolveProfileProgress(user, homeState);

    return AppSemantics(
      identifier: SemanticsIds.sharafHeaderProfile,
      label: 'حساب کاربری $fullName',
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _goToProfile(context),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'پارلینک شرف · $shortTitle',
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF5A6570),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'سلام، $fullName',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 18.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subLine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 10.5,
                          color: Color(0xFF5A6570),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SharafUserAvatar(
                  avatarUrl: user.avatarUrl,
                  fullName: fullName,
                  size: 56,
                  progress: profileProgress,
                  showProgressBadge: true,
                  onTap: () => _goToProfile(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFocusRow(
    BuildContext context,
    SharafRole role,
    SharafUserModel user,
    SharafHomeState homeState,
  ) {
    final focus = user.expertiseArea?.isNotEmpty == true
        ? user.expertiseArea!
        : (role.focusFa.isNotEmpty ? role.focusFa : 'حکمرانی و توسعه');
    final score = _resolveImpactScore(user, homeState);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _goToProfile(context),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFDDE3E6), width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.adjust_rounded, size: 13, color: Color(0xFF00A898)),
                  const SizedBox(width: 5),
                  Text(
                    focus,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _goToProfile(context),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFD9F0ED),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.military_tech_outlined, size: 14, color: Color(0xFF008F82)),
                  const SizedBox(width: 4),
                  Text(
                    '$score امتیاز مسیر',
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF008F82),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHead(String title, String countLabel) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1A1A1A),
          ),
        ),
        Text(
          countLabel,
          style: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 10.5,
            color: Color(0xFF6B807B),
          ),
        ),
      ],
    );
  }

  VoidCallback _specializedAction(
    BuildContext context,
    String normalizedRoleId,
    SharafHomeState homeState, {
    required bool isLab,
  }) {
    final issueId = _primaryIssueId(homeState);
    return switch (normalizedRoleId) {
      'press_rep' => () => _pushAndRefresh(
            context,
            SharafPresskitScreen(issueId: issueId, repository: widget.repository),
          ),
      'civic_lead' => () => _pushAndRefresh(
            context,
            SharafFieldBoardScreen(repository: widget.repository),
          ),
      'student' => () => _pushAndRefresh(
            context,
            SharafStudentTaskScreen(repository: widget.repository),
          ),
      'mp_rep' => () => _pushAndRefresh(
            context,
            SharafParliamentBridgeScreen(issueId: issueId, repository: widget.repository),
          ),
      _ => () {
          if (isLab) {
            _pushAndRefresh(
              context,
              SharafAiStudioScreen(repository: widget.repository),
            );
          } else {
            _openIssues(context);
          }
        },
    };
  }

  Widget _buildFeatureGrid(
    BuildContext context,
    SharafRole role,
    SharafHomeState homeState,
    String normalizedRoleId,
  ) {
    final issueId = _primaryIssueId(homeState);
    final primaryEvent = _pickPrimaryEvent(homeState.events, normalizedRoleId);

    final items = [
      (
        title: role.mainTool.isNotEmpty ? role.mainTool : 'پژوهش من',
        sub: 'شروع مشارکت',
        image: role.imageAsset,
        onTap: () => _handleHeroAction(context, normalizedRoleId, homeState),
      ),
      (
        title: 'مسائل مرتبط',
        sub: 'حوزهٔ شما',
        image: 'assets/images/sharaf/target.webp',
        onTap: () => _openIssues(context),
      ),
      (
        title: 'دستیار من',
        sub: 'تحلیل و ساختاردهی متن',
        image: 'assets/images/sharaf/ai.webp',
        onTap: () => _pushAndRefresh(
          context,
          SharafAiStudioScreen(repository: widget.repository),
        ),
      ),
      (
        title: 'همکاری‌های من',
        sub: 'گروه و فعالیت',
        image: 'assets/images/sharaf/users.webp',
        onTap: () => _openCollaborations(context),
      ),
      (
        title: role.resourceTitle.isNotEmpty ? role.resourceTitle : 'بانک شواهد',
        sub: 'بخوان و یادداشت کن',
        image: 'assets/images/sharaf/file.webp',
        onTap: _specializedAction(context, normalizedRoleId, homeState, isLab: false),
      ),
      (
        title: role.peopleTitle.isNotEmpty ? role.peopleTitle : 'همکاران پژوهش',
        sub: 'همراهی تخصصی',
        image: 'assets/images/sharaf/users.webp',
        onTap: () => _openCollaborations(context),
      ),
      (
        title: 'مسیر تا مجلس',
        sub: 'جمع‌بندی و بازخورد',
        image: 'assets/images/sharaf/parliament.webp',
        onTap: () => _pushAndRefresh(
          context,
          SharafParliamentBridgeScreen(issueId: issueId, repository: widget.repository),
        ),
      ),
      (
        title: role.labTitle.isNotEmpty ? role.labTitle : 'یادداشت سیاستی',
        sub: 'ابزار مخصوص شما',
        image: role.labIconAsset.isNotEmpty ? role.labIconAsset : 'assets/images/sharaf/file.webp',
        onTap: _specializedAction(context, normalizedRoleId, homeState, isLab: true),
      ),
      (
        title: role.eventTitle.isNotEmpty ? role.eventTitle : 'نشست تخصصی',
        sub: 'برنامه و پرسش',
        image: 'assets/images/sharaf/calendar.webp',
        onTap: primaryEvent != null
            ? () => _showEventSheet(context, primaryEvent)
            : () => _openCollaborations(context),
      ),
      (
        title: 'ارسال‌های من',
        sub: 'وضعیت و بازخورد',
        image: 'assets/images/sharaf/brief.webp',
        onTap: () => _openCollaborations(context),
      ),
      (
        title: 'دعوت‌های من',
        sub: 'پاسخ به دعوت',
        image: 'assets/images/sharaf/chat.webp',
        onTap: () => _openCollaborations(context),
      ),
      (
        title: 'مسیر و نشان‌ها',
        sub: 'قدم‌های مشارکت',
        image: 'assets/images/sharaf/award.webp',
        onTap: () => _goToProfile(context),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const columns = 3;
        const spacing = 10.0;
        final cardWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: items.map((it) {
            return SizedBox(
              width: cardWidth,
              child: Material(
                color: AppColors.surface,
                elevation: 0,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: AppColors.border, width: 1),
                ),
                child: InkWell(
                  onTap: it.onTap,
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Image.asset(
                            it.image,
                            width: 54,
                            height: 54,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) =>
                                const Icon(
                              Icons.widgets_outlined,
                              size: 36,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            it.title,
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
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildBridgeHome(BuildContext context, SharafRole role, SharafHomeState homeState) {
    final issueId = _primaryIssueId(homeState);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset(
                'assets/images/sharaf/parliament.webp',
                width: 52,
                height: 52,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.account_balance_rounded,
                  color: Color(0xFFD97706),
                  size: 38,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'مشارکت من به کجا می‌رسد؟',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      role.id == 'student'
                          ? 'ایده‌های آموزشی با راهنمایی تسهیلگر به جمع‌بندی گروه کمک می‌کنند.'
                          : 'خروجی تخصصی شما، بخشی از جمع‌بندی مسئله برای بررسی نماینده می‌شود.',
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 10,
                        color: Color(0xFF617975),
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildBridgePill('شما'),
              const Text('←', style: TextStyle(color: AppColors.primaryDark, fontSize: 11, fontWeight: FontWeight.bold)),
              _buildBridgePill('گروه شرف'),
              const Text('←', style: TextStyle(color: AppColors.primaryDark, fontSize: 11, fontWeight: FontWeight.bold)),
              _buildBridgePill('دبیر شبکه'),
              const Text('←', style: TextStyle(color: AppColors.primaryDark, fontSize: 11, fontWeight: FontWeight.bold)),
              _buildBridgePill('دفتر نماینده'),
            ],
          ),
          const SizedBox(height: 10),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                _pushAndRefresh(
                  context,
                  SharafParliamentBridgeScreen(
                    issueId: issueId,
                    repository: widget.repository,
                  ),
                );
              },
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'دیدن مسیر و بازخورد ←',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF00A898),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBridgePill(String title) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.backgroundAccent,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 8.5,
          fontWeight: FontWeight.w600,
          color: AppColors.primaryDark,
        ),
      ),
    );
  }

  _ContinueCardData _resolveContinueCard(
    BuildContext context,
    SharafRole role,
    SharafHomeState homeState,
  ) {
    final continueWork = homeState.continueWork;
    final primaryRaw = continueWork['primary_item'];
    if (primaryRaw is Map) {
      final item = Map<String, dynamic>.from(primaryRaw);
      final type = item['item_type']?.toString() ?? 'record';
      final issueId = item['issue_id']?.toString() ?? _primaryIssueId(homeState);
      final issueTitle = item['issue_title']?.toString() ?? '';
      final badge = item['badge_label']?.toString() ?? '';
      final title = item['title']?.toString() ?? '';
      final subtitle = item['subtitle']?.toString() ?? '';
      final rawRec = item['record'];
      final SharafRecordModel? rec =
          rawRec is Map ? SharafRecordModel.fromJson(Map<String, dynamic>.from(rawRec)) : null;

      return _ContinueCardData(
        badge: badge,
        title: title,
        subtitle: subtitle,
        isAlert: type == 'revision',
        onTap: () {
          if ((type == 'revision' || type == 'draft') && rec != null) {
            _pushAndRefresh(
              context,
              SharafFormScreen(
                issueId: rec.issueId,
                issueTitle: rec.issueTitle?.isNotEmpty == true ? rec.issueTitle! : issueTitle,
                kind: rec.kind,
                editingRecord: rec,
                repository: widget.repository,
              ),
            );
          } else if (type == 'collaboration') {
            _pushAndRefresh(
              context,
              SharafWorkspaceScreen(
                issueId: issueId,
                isJoined: true,
                repository: widget.repository,
              ),
            );
          } else {
            _openCollaborations(context);
          }
        },
      );
    }

    // سازگاری با مخازن تست که تنها getMyRecords و getNotices را پیاده‌سازی کرده‌اند
    final reviseRec = homeState.myRecords.where((r) => r.isReviseRequested).firstOrNull;
    if (reviseRec != null) {
      return _ContinueCardData(
        badge: 'نیاز به اصلاح کارگروه',
        title: reviseRec.title,
        subtitle: '${reviseRec.issueTitle ?? _primaryIssueTitle(homeState)} · آماده ویرایش و ارسال مجدد',
        isAlert: true,
        onTap: () => _pushAndRefresh(
          context,
          SharafFormScreen(
            issueId: reviseRec.issueId,
            issueTitle: reviseRec.issueTitle ?? _primaryIssueTitle(homeState),
            kind: reviseRec.kind,
            editingRecord: reviseRec,
            repository: widget.repository,
          ),
        ),
      );
    }

    final draftRec = homeState.myRecords.where((r) => r.isDraft).firstOrNull;
    if (draftRec != null) {
      return _ContinueCardData(
        badge: 'پیش‌نویس ذخیره شده',
        title: draftRec.title,
        subtitle: '${draftRec.issueTitle ?? _primaryIssueTitle(homeState)} · تکمیل و ارسال نهایی',
        onTap: () => _pushAndRefresh(
          context,
          SharafFormScreen(
            issueId: draftRec.issueId,
            issueTitle: draftRec.issueTitle ?? _primaryIssueTitle(homeState),
            kind: draftRec.kind,
            editingRecord: draftRec,
            repository: widget.repository,
          ),
        ),
      );
    }

    if (homeState.notices.isNotEmpty) {
      final notice = homeState.notices.first;
      return _ContinueCardData(
        badge: 'دعوت جدید کارگروه',
        title: notice.title,
        subtitle: notice.issueTitle ?? (notice.body.isNotEmpty ? notice.body : 'بررسی دعوت‌نامه و اعلام آمادگی'),
        onTap: () => _openCollaborations(context),
      );
    }

    final submittedRec = homeState.myRecords.where((r) => r.status != 'archived').firstOrNull;
    if (submittedRec != null) {
      final badgeLabel = switch (submittedRec.status) {
        'approved' => 'تأیید کارگروه',
        'packet_ready' => 'درج‌شده در بسته مجلس',
        'reviewing' => 'در حال داوری',
        _ => 'ارسال‌شده برای بررسی',
      };
      return _ContinueCardData(
        badge: badgeLabel,
        title: submittedRec.title,
        subtitle: submittedRec.issueTitle ?? 'پیگیری وضعیت داوری در همکاری‌های من',
        onTap: () => _openCollaborations(context),
      );
    }

    final firstIssue = _primaryIssue(homeState);
    return _ContinueCardData(
      badge: 'شروع مشارکت',
      title: role.ctaFa.isNotEmpty ? role.ctaFa : 'انتخاب مسئله و ثبت مشارکت',
      subtitle: firstIssue != null
          ? 'مسئله فعال: ${firstIssue.titleFa}'
          : (role.taskFa.isNotEmpty ? role.taskFa : 'مشارکت‌های خود را از مسائل راهبردی آغاز کنید'),
      onTap: () => firstIssue != null
          ? _pushAndRefresh(
              context,
              SharafIssueDetailScreen(
                issueId: firstIssue.id,
                initialIssue: firstIssue,
                repository: widget.repository,
              ),
            )
          : _openIssues(context),
    );
  }

  Widget _buildContinueWorkSection(
    BuildContext context,
    SharafRole role,
    SharafHomeState homeState,
  ) {
    final data = _resolveContinueCard(context, role, homeState);
    final counts = homeState.continueWork['counts'] as Map<String, dynamic>? ?? const {};
    final pendingInvCount = int.tryParse(counts['pending_invitations']?.toString() ?? '') ?? 0;
    final activeCollabCount = int.tryParse(counts['active_collaborations']?.toString() ?? '') ?? 0;
    final draftsCount = int.tryParse(counts['drafts']?.toString() ?? '') ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'ادامهٔ کارهای من',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1A1A1A),
          ),
        ),
        const SizedBox(height: 8),
        Material(
          color: AppColors.surface,
          elevation: 0,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color: data.isAlert ? AppColors.accent.withValues(alpha: 0.5) : AppColors.border,
              width: 1,
            ),
          ),
          child: InkWell(
            onTap: data.onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: data.isAlert
                              ? AppColors.accent.withValues(alpha: 0.14)
                              : AppColors.backgroundAccent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Image.asset(
                            'assets/images/sharaf/chat.webp',
                            width: 28,
                            height: 28,
                            errorBuilder: (context, error, stackTrace) => Icon(
                              Icons.mail_outline_rounded,
                              color: data.isAlert ? const Color(0xFFD97706) : const Color(0xFF00A898),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (data.badge.isNotEmpty) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: data.isAlert
                                      ? const Color(0xFFFEF3C7)
                                      : const Color(0xFFE8F6F1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  data.badge,
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: data.isAlert
                                        ? const Color(0xFFB45309)
                                        : const Color(0xFF00A898),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                            ],
                            Text(
                              data.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1A1A1A),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              data.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 10,
                                color: Color(0xFF5A6570),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.arrow_back_ios_rounded,
                        size: 14,
                        color: Color(0xFF5A6570),
                      ),
                    ],
                  ),
                  if (draftsCount > 0 || pendingInvCount > 0 || activeCollabCount > 0) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (draftsCount > 0)
                          _ContinueCountChip(label: '$draftsCount پیش‌نویس'),
                        if (pendingInvCount > 0)
                          _ContinueCountChip(label: '$pendingInvCount دعوت باز'),
                        if (activeCollabCount > 0)
                          _ContinueCountChip(label: '$activeCollabCount کارگروه فعال'),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuestCompact(BuildContext context, SharafHomeState state) {
    final rawQuests = state.gamification['quests'];
    final quests = rawQuests is List ? rawQuests.whereType<Map>().toList() : const <Map>[];
    final total = quests.isNotEmpty ? quests.length : 5;
    final completed = quests
        .where((q) => q['completed'] == true || q['completed'] == 1 || q['completed'] == '1')
        .length;
    final progress = total > 0 ? (completed / total).clamp(0.0, 1.0) : 0.0;

    Map? nextQuest;
    for (final q in quests) {
      if (q['completed'] != true && q['completed'] != 1 && q['completed'] != '1') {
        nextQuest = q;
        break;
      }
    }

    final subtitle = quests.isEmpty
        ? 'یادگیری، نتیجهٔ بررسی‌شده و همکاری'
        : (nextQuest != null
            ? 'گام بعدی: ${nextQuest['title']}'
            : 'تمام گام‌های این دوره تکمیل شد!');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset(
                'assets/images/sharaf/award.webp',
                width: 38,
                height: 38,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.emoji_events_outlined,
                  color: Color(0xFFD97706),
                  size: 30,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$completed از $total قدم همراهی',
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 10,
                        color: Color(0xFF6E847A),
                      ),
                    ),
                  ],
                ),
              ),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _goToProfile(context),
                  child: const Text(
                    'دیدن مسیر',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF00A898),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
              backgroundColor: AppColors.backgroundAccent,
            ),
          ),
        ],
      ),
    );
  }

  Map<String, dynamic>? _pickPrimaryEvent(
    List<Map<String, dynamic>> events,
    String normalizedRoleId,
  ) {
    if (events.isEmpty) return null;
    final roleAliases = switch (normalizedRoleId) {
      'university_prof' => {'academia', 'university_prof'},
      'specialist' => {'expert', 'specialist'},
      'young_innovator' => {'innovation', 'young_innovator'},
      'civic_lead' => {'ngo', 'civic_lead'},
      'press_rep' => {'media', 'press_rep'},
      'student' => {'student', 'school'},
      'mp_rep' => {'mp_office', 'mp_rep'},
      _ => {normalizedRoleId},
    };
    for (final ev in events) {
      final targetRole = ev['target_role_id']?.toString() ?? '';
      if (roleAliases.contains(targetRole)) {
        return ev;
      }
    }
    return events.first;
  }

  void _showEventSheet(BuildContext context, Map<String, dynamic> event) {
    final badge = event['badge_label_fa']?.toString() ?? 'نشست تخصصی';
    final title = event['title_fa']?.toString() ?? '';
    final summary = event['summary_fa']?.toString() ?? '';
    final schedule = event['schedule_label_fa']?.toString() ?? '';
    final location = event['location_fa']?.toString() ?? '';
    final issueId = event['issue_id']?.toString().trim() ?? '';
    final issueTitle = event['issue_title']?.toString().trim() ?? '';

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD9F0ED),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    badge,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF854D0E),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                if (summary.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    summary,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      height: 1.6,
                      color: Color(0xFF526B68),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                if (schedule.isNotEmpty)
                  Text(
                    'زمان‌بندی: $schedule',
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF00A898),
                    ),
                  ),
                if (location.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'محل برگزاری: $location',
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11.5,
                      color: Color(0xFF61817C),
                    ),
                  ),
                ],
                if (issueTitle.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'مسئله مرتبط: $issueTitle',
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11.5,
                      color: Color(0xFF61817C),
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(sheetCtx);
                      if (issueId.isNotEmpty) {
                        _pushAndRefresh(
                          context,
                          SharafIssueDetailScreen(
                            issueId: issueId,
                            repository: widget.repository,
                          ),
                        );
                      } else {
                        _openIssues(context);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00A898),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(
                      issueId.isNotEmpty ? 'مشاهده جزئیات مسئله و کارگروه' : 'مشاهده مسائل راهبردی',
                      style: const TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEventTeaser(
    BuildContext context,
    SharafRole role,
    SharafHomeState homeState,
    String normalizedRoleId,
  ) {
    final event = _pickPrimaryEvent(homeState.events, normalizedRoleId);
    final eventName = role.eventTitle.isNotEmpty ? role.eventTitle : 'نشست تخصصی';
    final badgeText = (event?['badge_label_fa']?.toString().trim().isNotEmpty == true)
        ? event!['badge_label_fa'].toString().trim()
        : '$eventName · نشست تخصصی';
    final headline = (event?['title_fa']?.toString().trim().isNotEmpty == true)
        ? event!['title_fa'].toString().trim()
        : (role.eventHeadline.isNotEmpty ? role.eventHeadline : 'از شواهد علمی تا پیشنهاد اجرایی');
    final scheduleRaw = event?['schedule_label_fa']?.toString().trim() ?? '';
    final locationRaw = event?['location_fa']?.toString().trim() ?? '';
    final scheduleLine = scheduleRaw.isNotEmpty
        ? (locationRaw.isNotEmpty ? '$scheduleRaw · $locationRaw' : scheduleRaw)
        : 'زمان‌بندی نشست‌ها در صفحه مسائل اطلاع‌رسانی می‌شود';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFECF8F1),
            Color(0xFFFFF5D4),
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFD6E9E0), width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBF1D4),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    badgeText,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF854D0E),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  headline,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  scheduleLine,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 10,
                    color: Color(0xFF61817C),
                  ),
                ),
                const SizedBox(height: 8),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: event != null
                        ? () => _showEventSheet(context, event)
                        : () => _openIssues(context),
                    child: const Text(
                      'دیدن برنامه و موضوع‌ها ←',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF00A898),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Image.asset(
            'assets/images/sharaf/calendar.webp',
            width: 64,
            height: 64,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) => const Icon(
              Icons.calendar_month_outlined,
              color: Color(0xFF0284C7),
              size: 40,
            ),
          ),
        ],
      ),
    );
  }
}

class _ContinueCardData {
  final String badge;
  final String title;
  final String subtitle;
  final bool isAlert;
  final VoidCallback onTap;

  const _ContinueCardData({
    required this.badge,
    required this.title,
    required this.subtitle,
    this.isAlert = false,
    required this.onTap,
  });
}

class _ContinueCountChip extends StatelessWidget {
  final String label;

  const _ContinueCountChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFF3FAF7),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFD6EBE4)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          color: Color(0xFF00A898),
        ),
      ),
    );
  }
}

class _SharafStandaloneProfileTab extends StatefulWidget {
  const _SharafStandaloneProfileTab();

  @override
  State<_SharafStandaloneProfileTab> createState() =>
      _SharafStandaloneProfileTabState();
}

class _SharafStandaloneProfileTabState
    extends State<_SharafStandaloneProfileTab> {
  bool? _hasMainSession;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    try {
      final has = await AuthSessionStorage().hasSession();
      if (mounted) setState(() => _hasMainSession = has);
    } catch (_) {
      if (mounted) setState(() => _hasMainSession = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_hasMainSession == null) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF00A898)),
      );
    }
    if (_hasMainSession == true) {
      return const ProfilePage(isEmbeddedInSharaf: true);
    }
    return const SharafProfileScreen(useSafeArea: false);
  }
}
