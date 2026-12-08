import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/constants/app_info.dart';
import 'package:parlink/core/datetime/jalali_dates.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/router/app_shell_nav.dart';
import 'package:parlink/core/semantics/app_semantics.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/app_cached_image.dart';
import 'package:parlink/core/widgets/brand_logo.dart';
import 'package:parlink/core/widgets/feature_image.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/auth/data/auth_repository.dart';
import 'package:parlink/features/community/presentation/pages/community_suggestions_page.dart';
import 'package:parlink/features/home/data/home_repository.dart';
import 'package:parlink/features/home/presentation/models/home_models.dart';
import 'package:parlink/features/media/data/media_store.dart';
import 'package:parlink/features/media/domain/media_models.dart';
import 'package:parlink/features/media/presentation/pages/media_hub_page.dart';
import 'package:parlink/features/media/presentation/widgets/media_widgets.dart';
import 'package:parlink/features/notifications/presentation/pages/notification_settings_page.dart';
import 'package:parlink/features/notifications/presentation/pages/notifications_page.dart';
import 'package:parlink/features/people_network/presentation/pages/people_dialogue_page.dart';
import 'package:parlink/features/profile/data/profile_repository.dart';
import 'package:parlink/features/profile/domain/models/user_profile.dart';
import 'package:parlink/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:parlink/features/profile/presentation/pages/interests_page.dart';
import 'package:parlink/features/profile/presentation/pages/link_phone_page.dart';
import 'package:parlink/features/profile/presentation/pages/user_activities_page.dart';
import 'package:parlink/features/profile/presentation/pages/user_saved_items_page.dart';
import 'package:parlink/features/profile/presentation/widgets/phone_required_banner.dart';
import 'package:parlink/features/rewards/data/points_store.dart';
import 'package:parlink/features/rewards/domain/citizen_medal.dart';
import 'package:parlink/features/rewards/presentation/pages/my_path_and_badges_page.dart';
import 'package:parlink/features/rewards/presentation/widgets/my_badges_sheet.dart';
import 'package:parlink/features/sharaf/data/datasources/sharaf_api_client.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_user_model.dart';
import 'package:parlink/features/sharaf/data/repositories/sharaf_repository_impl.dart';
import 'package:parlink/features/sharaf/domain/entities/sharaf_role.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_ai_studio_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_field_board_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_parliament_bridge_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_presskit_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_student_task_screen.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_badge_shelf_dialog.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_impact_score_pill.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_profile_perspective_switch.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_profile_sections.dart';
import 'package:parlink/features/sharaf/sharaf_routes.dart';
import 'package:parlink/features/suggestions/presentation/pages/create_suggestion_page.dart';
import 'package:parlink/features/tracking/presentation/pages/tracking_hub_page.dart';
import 'package:parlink_representatives/domain/session_role.dart' as rep_role;
import 'package:parlink_representatives/domain/store/mock_store.dart'
    as rep_store;

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    this.profileRepository,
    this.homeRepository,
    this.sharafRepository,
    this.authRepository,
    this.isEmbeddedInSharaf = false,
  });

  final ProfileRepository? profileRepository;
  final HomeRepository? homeRepository;
  final SharafRepository? sharafRepository;
  final AuthRepository? authRepository;
  final bool isEmbeddedInSharaf;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final AuthRepository _auth;
  late final HomeRepository _homeRepo;
  late final ProfileRepository _profileRepo;
  late final SharafRepository _sharafRepo;

  UserProfile? _profile;
  SharafUserModel? _sharafUser;
  Map<String, dynamic>? _sharafProfileData;
  String? _sharafError;
  bool _sharafLoading = false;
  String _currentPerspective = 'owner';

  int _points = 0;
  int _badges = 0;
  int _lifetimeEarned = 0;
  int _lastSeenRevision = 0;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _auth = widget.authRepository ?? AuthRepository();
    _homeRepo = widget.homeRepository ?? HomeRepository();
    _profileRepo = widget.profileRepository ?? ProfileRepository();
    _sharafRepo = widget.sharafRepository ?? SharafRepositoryImpl();

    _points = PointsStore.instance.balance;
    _badges = PointsStore.instance.badgeCount;
    _lifetimeEarned = PointsStore.instance.lifetimeEarned;
    _lastSeenRevision = AppShellNav.profileRefreshRevision.value;

    MediaStore.instance.ensureSeeded();
    AppShellNav.activeTab.addListener(_onShellTabChanged);
    AppShellNav.profileRefreshRevision.addListener(_onProfileRevision);
    _load();
  }

  @override
  void dispose() {
    AppShellNav.activeTab.removeListener(_onShellTabChanged);
    AppShellNav.profileRefreshRevision.removeListener(_onProfileRevision);
    super.dispose();
  }

  void _onShellTabChanged() {
    if (!mounted) return;
    if (AppShellNav.activeTab.value == AppShellNav.profileTab) {
      _load(silent: _profile != null);
    }
  }

  void _onProfileRevision() {
    if (!mounted) return;
    final rev = AppShellNav.profileRefreshRevision.value;
    if (rev != _lastSeenRevision) {
      _lastSeenRevision = rev;
      _load(silent: _profile != null);
    }
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _error = null;
        if (_profile == null) _loading = true;
      });
    }

    try {
      final results = await Future.wait<Object>([
        _profileRepo.fetchProfile(),
        _homeRepo.fetchHome(),
        MediaStore.instance.refreshMyRegistration().then((_) => true),
      ]);
      if (!mounted) return;

      final profile = results[0] as UserProfile;
      final home = results[1] as HomePayload;

      PointsStore.instance.applyFromHome(
        balance: home.pointsBalance,
        badgeCount: home.badgeCount,
        lifetimeEarned: home.lifetimeEarned,
      );

      if (profile.isOfficial) {
        final role = rep_role.SessionRole.fromApi(profile.role ?? '') ??
            rep_role.SessionRole.representative;
        rep_store.MockStore.instance.signIn(
          role: role,
          phone: profile.phoneNumber ?? '',
          fullName: profile.fullName,
          avatarUrl: profile.avatarUrl,
          electoralDistrict: profile.electoralDistrict,
          representationPeriod: profile.representationPeriod,
          province: profile.province,
          cityName: profile.cityName,
          supervisorFullName: profile.supervisorFullName,
          email: profile.email,
          bio: profile.bio,
          cityId: profile.cityId,
        );
      }

      setState(() {
        _profile = profile;
        _points = home.pointsBalance;
        _badges = home.badgeCount;
        _lifetimeEarned = home.lifetimeEarned;
        _loading = false;
        _error = null;
      });

      await _loadSharafState(profile, silent: silent);
    } on ApiException catch (error) {
      if (error.code == 'UNAUTHORIZED') return;
      if (!mounted) return;
      if (!silent || _profile == null) {
        setState(() {
          _loading = false;
          _error = error.message;
        });
      }
    } on Object catch (_) {
      if (!mounted) return;
      if (!silent || _profile == null) {
        setState(() {
          _loading = false;
          _error = 'بارگذاری پروفایل ناموفق بود.';
        });
      }
    }
  }

  Future<void> _loadSharafState(
    UserProfile profile, {
    bool silent = false,
  }) async {
    SharafUserModel? sharafUser;
    try {
      sharafUser = await _sharafRepo.getCachedUser();
    } catch (_) {}

    if (sharafUser == null && profile.isSharafUser) {
      try {
        sharafUser = await _sharafRepo.fetchCurrentUser();
      } catch (_) {}
    }

    final hasSharafIdentity = profile.isSharafUser || sharafUser != null;
    if (!hasSharafIdentity) {
      if (!mounted) return;
      setState(() {
        _sharafUser = null;
        _sharafProfileData = null;
        _sharafError = null;
        _sharafLoading = false;
      });
      return;
    }

    if (!mounted) return;
    if (!silent && _sharafProfileData == null) {
      setState(() {
        _sharafUser = sharafUser;
        _sharafLoading = true;
        _sharafError = null;
      });
    } else {
      _sharafUser = sharafUser;
    }

    if (sharafUser == null || sharafUser.id <= 0) {
      if (!mounted) return;
      setState(() {
        _sharafLoading = false;
        _sharafError =
            'پرونده نخبگی شرف هنوز همگام‌سازی نشده است. لطفاً تکمیل یا بازیابی کنید.';
      });
      return;
    }

    try {
      final data = await _sharafRepo.getProfile(
        sharafUser.id,
        viewer: _currentPerspective,
      );
      if (!mounted) return;
      setState(() {
        _sharafProfileData = data;
        _sharafLoading = false;
        _sharafError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sharafLoading = false;
        _sharafError = _friendlySharafError(e);
      });
    }
  }

  String _friendlySharafError(Object error) {
    if (error is SharafApiException &&
        (error.statusCode == 404 ||
            error.code == 'USER_NOT_FOUND' ||
            error.code == 'PROFILE_NOT_FOUND')) {
      return 'نمایه حرفه‌ای شرف برای این حساب هنوز ثبت نهایی نشده است.';
    }
    if (error is SharafApiException && error.statusCode == 401) {
      return 'نشست بخش شرف نیاز به تأیید مجدد دارد.';
    }
    return 'خطا در دریافت بخش حرفه‌ای شرف';
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('خروج از حساب'),
        content: const Text('آیا می‌خواهید از حساب کاربری خارج شوید؟'),
        actions: [
          Semantics(
            identifier: SemanticsIds.profileLogoutCancel,
            button: true,
            label: 'انصراف',
            child: TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('انصراف'),
            ),
          ),
          Semantics(
            identifier: SemanticsIds.profileLogoutConfirm,
            button: true,
            label: 'خروج از حساب',
            child: TextButton(
              onPressed: () => Navigator.pop(context, true),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFE53935),
              ),
              child: const Text('خروج'),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _auth.logout();
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true)
        .pushNamedAndRemoveUntil('/login', (_) => false);
  }

  Future<void> _openEditProfile() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const EditProfilePage()),
    );
    if (changed == true && mounted) {
      await _load();
      AppShellNav.notifyProfileUpdated();
    } else if (mounted) {
      await _load(silent: true);
    }
  }

  Future<void> _openLinkPhone() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const LinkPhonePage()),
    );
    if (mounted) await _load();
  }

  void _copy(String value, String toast) {
    Clipboard.setData(ClipboardData(text: value));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(toast),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showAbout() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(AppInfo.appNameFa),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(AppInfo.taglineFa),
            const SizedBox(height: 12),
            Text(
              AppInfo.versionLabelFa,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('بستن'),
          ),
        ],
      ),
    );
  }

  void _openEditSharafProfessional(
    UserProfile profile,
    SharafRole role,
    Map<String, dynamic> sharafUserMap,
  ) {
    final initialName = (sharafUserMap['full_name']?.toString() ?? '').trim();
    final fallbackName = profile.fullName.trim().isNotEmpty
        ? profile.fullName.trim()
        : (_sharafUser?.fullName ?? '');
    final org = sharafUserMap['organization']?.toString() ??
        _sharafUser?.organization ??
        '';
    final title =
        sharafUserMap['job_title']?.toString() ??
        sharafUserMap['title']?.toString() ??
        _sharafUser?.title ??
        '';
    final focus =
        sharafUserMap['focus_area']?.toString() ??
        sharafUserMap['expertise_area']?.toString() ??
        _sharafUser?.expertiseArea ??
        '';

    SharafEditProfessionalSheet.show(
      context,
      repository: _sharafRepo,
      initialFullName: initialName.isNotEmpty ? initialName : fallbackName,
      roleId: role.id,
      initialOrganization: org,
      initialTitle: title,
      initialExpertiseArea: focus,
      onSaved: () => _load(silent: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _profile == null) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      );
    }

    final profile = _profile;
    if (profile == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const FeatureImage(asset: ParlinkGlyphs.account, size: 56),
                  const SizedBox(height: 14),
                  Text(
                    _error ?? 'پروفایل در دسترس نیست',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 18),
                  FilledButton(
                    onPressed: _load,
                    child: const Text('تلاش مجدد'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final effectiveSharafRoleId = _resolveEffectiveSharafRoleId(profile);
    final isSharafUser = effectiveSharafRoleId != null &&
        effectiveSharafRoleId.isNotEmpty &&
        effectiveSharafRoleId != 'citizen';
    final sharafRole =
        isSharafUser ? SharafRole.findById(effectiveSharafRoleId) : null;

    final isOwner = !isSharafUser || _currentPerspective == 'owner';
    final sharafData = _sharafProfileData ?? const <String, dynamic>{};
    final sharafUserMap =
        sharafData['user'] as Map<String, dynamic>? ?? const <String, dynamic>{};
    final sharafPrivacy =
        sharafUserMap['privacy_settings'] as Map<String, dynamic>?;

    final works = SharafProfileHelper.filterByPerspective(
      sharafData['portfolio_works'] as List<dynamic>? ?? const [],
      _currentPerspective,
    );
    final posts = SharafProfileHelper.filterByPerspective(
      sharafData['posts'] as List<dynamic>? ?? const [],
      _currentPerspective,
    );
    final contributions =
        sharafData['contributions'] as List<dynamic>? ?? const [];
    final sharafBadges = sharafData['badges'] as List<dynamic>? ?? const [];

    final rawImpact = sharafUserMap['impact_score'];
    final sharafImpactScore = rawImpact is int
        ? rawImpact
        : int.tryParse(rawImpact?.toString() ?? '') ??
            (_sharafUser?.impactScore ?? 0);

    final needsPhone =
        profile.phoneNumber == null || profile.phoneNumber!.trim().isEmpty;
    final incomplete = profile.profileCompletionPercentage < 100;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        top: !widget.isEmbeddedInSharaf,
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => _load(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
            children: [
              if (!widget.isEmbeddedInSharaf) ...[
                _PageHeader(
                  roleBadge: _headerRoleBadge(profile, sharafRole),
                  onAbout: _showAbout,
                ),
                const SizedBox(height: 14),
              ],
              if (isSharafUser && !isOwner) ...[
                _PerspectivePreviewBanner(
                  perspective: _currentPerspective,
                  onReset: () {
                    setState(() => _currentPerspective = 'owner');
                    _loadSharafState(profile, silent: true);
                  },
                ),
                const SizedBox(height: 12),
              ],
              if (isSharafUser && sharafRole != null) ...[
                SharafProfileCoverCard(role: sharafRole),
                const SizedBox(height: 12),
              ],
              _ProfileHero(
                profile: profile,
                sharafUser: _sharafUser,
                sharafRole: sharafRole,
                sharafUserMap: sharafUserMap,
                sharafPrivacy: sharafPrivacy,
                perspective: isSharafUser ? _currentPerspective : 'owner',
                lifetimeEarned: _lifetimeEarned > 0 ? _lifetimeEarned : _points,
                mediaVerified: MediaStore.instance.myRegistration?.status ==
                    MediaVerificationStatus.verified,
                postsCount: posts.length,
                worksCount: works.length,
                contributionsCount: contributions.length,
                onCopyPhone: profile.phoneNumber != null &&
                        profile.phoneNumber!.isNotEmpty
                    ? () => _copy(profile.phoneNumber!, 'شماره موبایل کپی شد')
                    : null,
                onCopyEmail: profile.email != null && profile.email!.isNotEmpty
                    ? () => _copy(profile.email!, 'ایمیل کپی شد')
                    : null,
              ),
              if (isSharafUser) ...[
                const SizedBox(height: 14),
                SharafProfilePerspectiveSwitch(
                  currentPerspective: _currentPerspective,
                  onPerspectiveChanged: (newP) {
                    setState(() => _currentPerspective = newP);
                    _loadSharafState(profile, silent: true);
                  },
                ),
              ],
              if (isSharafUser && _currentPerspective == 'rep') ...[
                const SizedBox(height: 12),
                const SharafRepresentativeSummaryBanner(),
              ],
              if (isOwner) ...[
                const SizedBox(height: 12),
                _PointsStrip(points: _points, badges: _badges),
                if (isSharafUser) ...[
                  const SizedBox(height: 10),
                  _SharafImpactStrip(
                    score: sharafImpactScore,
                    repository: _sharafRepo,
                    onRefresh: () => _load(silent: true),
                  ),
                ],
                const SizedBox(height: 12),
                _buildEditProfileButtons(
                  textTheme: textTheme,
                  incomplete: incomplete,
                  isSharafUser: isSharafUser,
                  profile: profile,
                  sharafRole: sharafRole,
                  sharafUserMap: sharafUserMap,
                ),
                if (needsPhone) ...[
                  const SizedBox(height: 12),
                  PhoneRequiredBanner(onAddPhone: _openLinkPhone),
                ],
                if (incomplete && !needsPhone) ...[
                  const SizedBox(height: 12),
                  _CompletionNudge(
                    percentage: profile.profileCompletionPercentage,
                    missing: profile.missingProfileFields,
                    onTap: _openEditProfile,
                  ),
                ],
              ],
              if (isSharafUser && sharafRole != null) ...[
                const SizedBox(height: 18),
                _buildSharafSection(
                  profile: profile,
                  sharafRole: sharafRole,
                  isOwner: isOwner,
                  works: works,
                  posts: posts,
                  contributions: contributions,
                  sharafBadges: sharafBadges,
                  sharafPrivacy: sharafPrivacy,
                ),
              ],
              if (isOwner) ...[
                const SizedBox(height: 22),
                _SectionLabel('میانبرها'),
                const SizedBox(height: 10),
                _buildDynamicQuickActions(profile, sharafRole),
                const SizedBox(height: 22),
                _SectionLabel('حساب و تنظیمات'),
                const SizedBox(height: 10),
                _buildAccountMenuGroup(profile, sharafRole),
                const SizedBox(height: 16),
                _SectionLabel('ارتباطات'),
                const SizedBox(height: 10),
                _MenuGroup(
                  children: [
                    _MenuTile(
                      semanticsIdentifier: 'profile.menu.tracking',
                      asset: ParlinkGlyphs.followUp,
                      title: 'پیگیری درخواست‌ها',
                      subtitle: 'ملاقات، پیشنهاد، حمایتی و سایر',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const TrackingHubPage(),
                        ),
                      ),
                      showDivider: false,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SurfaceCard(
                  semanticsIdentifier: SemanticsIds.profileMenuLogout,
                  semanticLabel: 'خروج از حساب کاربری',
                  padding: EdgeInsets.zero,
                  radius: 18,
                  onTap: _confirmLogout,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    child: Row(
                      children: [
                        FeatureImage(asset: ParlinkGlyphs.shield, size: 36),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'خروج از حساب',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFFE53935),
                                  fontSize: 15,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'پایان نشست فعلی روی این دستگاه',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12.5,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: Color(0xFFE53935),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                const _AppAboutFooter(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String? _resolveEffectiveSharafRoleId(UserProfile profile) {
    if (profile.isSharafUser) return profile.sharafRoleId;
    final cachedRole = _sharafUser?.roleId;
    if (cachedRole != null && cachedRole.isNotEmpty && cachedRole != 'citizen') {
      return cachedRole;
    }
    return null;
  }

  String? _headerRoleBadge(UserProfile profile, SharafRole? sharafRole) {
    if (sharafRole != null) return 'شرف';
    if (profile.isRepresentative) return 'نماینده';
    if (profile.isOfficeChief) return 'دفتر نماینده';
    if (profile.isCouncilMember) return 'شورای شهر';
    return null;
  }

  Widget _buildEditProfileButtons({
    required TextTheme textTheme,
    required bool incomplete,
    required bool isSharafUser,
    required UserProfile profile,
    required SharafRole? sharafRole,
    required Map<String, dynamic> sharafUserMap,
  }) {
    final mainEditButton = SizedBox(
      height: 48,
      child: Semantics(
        identifier: SemanticsIds.profileEdit,
        label: incomplete ? 'تکمیل پروفایل' : 'ویرایش پروفایل',
        button: true,
        child: OutlinedButton(
          onPressed: _openEditProfile,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primaryDark,
            side: const BorderSide(color: AppColors.primary, width: 1.2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const FeatureImage(asset: ParlinkGlyphs.edit, size: 22),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  incomplete ? 'تکمیل پروفایل' : 'ویرایش پروفایل',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (!isSharafUser || sharafRole == null) {
      return mainEditButton;
    }

    return Row(
      children: [
        Expanded(child: mainEditButton),
        const SizedBox(width: 8),
        Expanded(
          child: SizedBox(
            height: 48,
            child: Semantics(
              identifier: SemanticsIds.profileSharafEditProfessional,
              label: 'مشخصات تخصصی',
              button: true,
              child: OutlinedButton.icon(
                onPressed: () => _openEditSharafProfessional(
                  profile,
                  sharafRole,
                  sharafUserMap,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF08775F),
                  backgroundColor: const Color(0xFFF2FAF7),
                  side: const BorderSide(color: Color(0xFF9AD5C5), width: 1.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Iconsax.briefcase_copy, size: 18),
                label: const Text(
                  'مشخصات تخصصی',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSharafSection({
    required UserProfile profile,
    required SharafRole sharafRole,
    required bool isOwner,
    required List<Map<String, dynamic>> works,
    required List<Map<String, dynamic>> posts,
    required List<dynamic> contributions,
    required List<dynamic> sharafBadges,
    required Map<String, dynamic>? sharafPrivacy,
  }) {
    if (_sharafLoading && _sharafProfileData == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: CircularProgressIndicator(color: Color(0xFF08775F)),
        ),
      );
    }

    if (_sharafError != null && _sharafProfileData == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFD6EBE4)),
        ),
        child: Column(
          children: [
            const Icon(
              Iconsax.info_circle_copy,
              color: Color(0xFFD97706),
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(
              _sharafError!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton(
                  onPressed: () => _loadSharafState(profile),
                  child: const Text('تلاش مجدد'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () async {
                    await Navigator.of(context, rootNavigator: true)
                        .pushNamed(SharafRoutes.entry);
                    if (mounted) _load(silent: true);
                  },
                  child: const Text('تکمیل پرونده شرف'),
                ),
              ],
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SharafPortfolioContentSection(
          repository: _sharafRepo,
          works: works,
          posts: posts,
          contributions: contributions,
          isOwner: isOwner,
          onRefresh: () => _loadSharafState(profile, silent: true),
        ),
        if (isOwner) ...[
          const SizedBox(height: 20),
          SharafProfileManagementCard(
            title: 'مدیریت نمایه حرفه‌ای شرف',
            onPrivacyTap: () => SharafPrivacySettingsSheet.show(
              context,
              repository: _sharafRepo,
              initialSettings: sharafPrivacy,
              onSaved: () => _loadSharafState(profile, silent: true),
            ),
            onBadgesTap: () =>
                SharafBadgeShelfDialog.show(context, badges: sharafBadges),
            onEditProfessionalTap: () => _openEditSharafProfessional(
              profile,
              sharafRole,
              _sharafProfileData?['user'] as Map<String, dynamic>? ?? const {},
            ),
            roleActionLabel: sharafRole.ctaFa.isNotEmpty
                ? sharafRole.ctaFa
                : 'ابزار اختصاصی نقش',
            onRoleActionTap: () =>
                SharafProfileHelper.openRolePrimaryAction(context, sharafRole),
          ),
        ],
      ],
    );
  }

  Widget _buildDynamicQuickActions(
    UserProfile profile,
    SharafRole? sharafRole,
  ) {
    final normalized = sharafRole != null
        ? SharafProfileHelper.normalizeRoleId(sharafRole.id)
        : null;

    if (profile.isOfficial || normalized == 'mp_rep') {
      return _QuickActionsRow(
        items: [
          (
            asset: ParlinkGlyphs.myRep,
            label: 'پل تقنینی مجلس',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const SharafParliamentBridgeScreen(),
              ),
            ),
          ),
          (
            asset: ParlinkGlyphs.followUp,
            label: 'پیگیری درخواست‌ها',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TrackingHubPage()),
            ),
          ),
          (
            asset: ParlinkGlyphs.network,
            label: 'شبکه افراد',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PeopleDialoguePage(cityId: profile.cityId),
              ),
            ),
          ),
        ],
      );
    }

    if (normalized == 'press_rep') {
      return _QuickActionsRow(
        items: [
          (
            asset: ParlinkGlyphs.media,
            label: 'بسته رسانه‌ای',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SharafPresskitScreen()),
            ),
          ),
          (
            asset: ParlinkGlyphs.media,
            label: 'حساب رسانه‌ای',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const MediaHubPage()),
            ),
          ),
          (
            asset: ParlinkGlyphs.participate,
            label: 'پیشنهادها',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const CommunitySuggestionsPage(),
              ),
            ),
          ),
        ],
      );
    }

    if (normalized == 'civic_lead') {
      return _QuickActionsRow(
        items: [
          (
            asset: ParlinkGlyphs.participate,
            label: 'گزارش مشترک',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const SharafFieldBoardScreen(),
              ),
            ),
          ),
          (
            asset: ParlinkGlyphs.suggestions,
            label: 'ثبت پیشنهاد',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CreateSuggestionPage()),
            ),
          ),
          (
            asset: ParlinkGlyphs.network,
            label: 'شبکه افراد',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => PeopleDialoguePage(cityId: profile.cityId),
              ),
            ),
          ),
        ],
      );
    }

    if (normalized == 'student') {
      return _QuickActionsRow(
        items: [
          (
            asset: ParlinkGlyphs.book,
            label: 'فعالیت آموزشی',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const SharafStudentTaskScreen(),
              ),
            ),
          ),
          (
            asset: ParlinkGlyphs.lawsAi,
            label: 'دستیار هوشمند',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SharafAiStudioScreen()),
            ),
          ),
          (
            asset: ParlinkGlyphs.participate,
            label: 'پیشنهادها',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const CommunitySuggestionsPage(),
              ),
            ),
          ),
        ],
      );
    }

    if (sharafRole != null) {
      return _QuickActionsRow(
        items: [
          (
            asset: ParlinkGlyphs.lawsAi,
            label: 'دستیار هوشمند',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SharafAiStudioScreen()),
            ),
          ),
          (
            asset: ParlinkGlyphs.myRep,
            label: 'مسیر تا مجلس',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const SharafParliamentBridgeScreen(),
              ),
            ),
          ),
          (
            asset: ParlinkGlyphs.suggestions,
            label: 'ثبت پیشنهاد',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const CreateSuggestionPage()),
            ),
          ),
        ],
      );
    }

    return _QuickActionsRow(
      items: [
        (
          asset: ParlinkGlyphs.suggestions,
          label: 'ثبت پیشنهاد',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CreateSuggestionPage()),
          ),
        ),
        (
          asset: ParlinkGlyphs.network,
          label: 'شبکه افراد',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => PeopleDialoguePage(cityId: profile.cityId),
            ),
          ),
        ),
        (
          asset: ParlinkGlyphs.participate,
          label: 'پیشنهادها',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const CommunitySuggestionsPage(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAccountMenuGroup(UserProfile profile, SharafRole? sharafRole) {
    final normalized = sharafRole != null
        ? SharafProfileHelper.normalizeRoleId(sharafRole.id)
        : null;
    final isMediaVerified =
        MediaStore.instance.myRegistration?.status ==
            MediaVerificationStatus.verified;

    final mediaSubtitle = isMediaVerified
        ? 'حساب تأییدشده · تیک آبی فعال'
        : (normalized == 'press_rep'
            ? 'ابزار احراز و بسته خبری ویژه نقش رسانه‌ای شما'
            : 'ثبت‌نام و وضعیت تأیید رسانه');

    return _MenuGroup(
      children: [
        _MenuTile(
          semanticsIdentifier: SemanticsIds.profileMenuInterests,
          asset: ParlinkGlyphs.location,
          title: 'حوزه و علاقه‌مندی‌ها',
          subtitle: 'حوزه انتخابیه و موضوعات پیگیری',
          onTap: () async {
            final changed = await Navigator.of(context).push<bool>(
              MaterialPageRoute(builder: (_) => const InterestsPage()),
            );
            if (changed == true && mounted) await _load();
          },
        ),
        _MenuTile(
          semanticsIdentifier: SemanticsIds.profileMenuBadges,
          asset: ParlinkGlyphs.award,
          title: 'مسیر و نشان‌های من',
          subtitle: 'تاریخچه نشان‌ها و لاگ امتیازات',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const MyPathAndBadgesPage()),
          ),
        ),
        _MenuTile(
          semanticsIdentifier: SemanticsIds.profileMenuActivities,
          asset: ParlinkGlyphs.followUp,
          title: 'فعالیت‌ها',
          subtitle: 'لایک‌ها و ذخیره‌های مطالب و پیشنهادها',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const UserActivitiesPage()),
          ),
        ),
        _MenuTile(
          semanticsIdentifier: SemanticsIds.profileMenuSaved,
          icon: Icons.bookmark_outline_rounded,
          title: 'ذخیره‌ها',
          subtitle: 'پیشنهادها و طرح‌های نشان‌شده',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const UserSavedItemsPage()),
          ),
        ),
        _MenuTile(
          semanticsIdentifier: SemanticsIds.profileMenuMedia,
          asset: ParlinkGlyphs.media,
          title: 'حساب رسانه‌ای',
          subtitle: mediaSubtitle,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const MediaHubPage()),
          ),
        ),
        _MenuTile(
          semanticsIdentifier: SemanticsIds.profileMenuNotifications,
          asset: ParlinkGlyphs.notification,
          title: 'اعلان‌ها',
          subtitle: 'صندوق اعلان و تنظیمات دریافت',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const NotificationsPage()),
          ),
        ),
        _MenuTile(
          semanticsIdentifier: SemanticsIds.profileMenuNotificationSettings,
          asset: ParlinkGlyphs.settings,
          title: 'تنظیمات اعلان',
          subtitle: 'درخواست‌ها، پیام‌ها و خلاصه هفتگی',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => const NotificationSettingsPage(),
            ),
          ),
          showDivider: false,
        ),
      ],
    );
  }
}

class _PageHeader extends StatelessWidget {
  const _PageHeader({
    required this.onAbout,
    this.roleBadge,
  });

  final VoidCallback onAbout;
  final String? roleBadge;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const BrandLogo.light(height: 34),
        const SizedBox(width: 10),
        Text(
          'حساب من',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDark,
              ),
        ),
        if (roleBadge != null) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF2C9),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              roleBadge!,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: Color(0xFF805D14),
              ),
            ),
          ),
        ],
        const Spacer(),
        _RoundGlyphButton(
          asset: ParlinkGlyphs.book,
          tooltip: 'درباره پارلینک',
          onTap: onAbout,
        ),
      ],
    );
  }
}

class _PerspectivePreviewBanner extends StatelessWidget {
  const _PerspectivePreviewBanner({
    required this.perspective,
    required this.onReset,
  });

  final String perspective;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final viewerLabel = perspective == 'rep'
        ? 'نماینده مجلس'
        : 'عضو شبکه (همتا)';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFA7F3D0)),
      ),
      child: Row(
        children: [
          const Icon(
            Iconsax.eye_copy,
            size: 18,
            color: Color(0xFF065F46),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'پیش‌نمایش نمایه از دید $viewerLabel',
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF065F46),
              ),
            ),
          ),
          TextButton(
            onPressed: onReset,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              'بازگشت به دیدگاه من',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: Color(0xFF08775F),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SharafImpactStrip extends StatelessWidget {
  const _SharafImpactStrip({
    required this.score,
    required this.repository,
    required this.onRefresh,
  });

  final int score;
  final SharafRepository repository;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    return AppSemantics(
      identifier: SemanticsIds.profileSharafQuests,
      label: 'امتیاز اثرگذاری شرف و مأموریت‌ها',
      button: true,
      child: SurfaceCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        radius: 16,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text(
                    'مسیر اثرگذاری در شبکه فرهیختگان',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'مشاهده مأموریت‌ها و امتیازات شرف',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 10.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            SharafImpactScorePill(
              score: score,
              repository: repository,
              onRefresh: onRefresh,
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundGlyphButton extends StatelessWidget {
  const _RoundGlyphButton({
    required this.asset,
    required this.onTap,
    this.tooltip,
  });

  final String asset;
  final VoidCallback? onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: AppColors.surface,
      shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 42,
          height: 42,
          child: Center(
            child: Opacity(
              opacity: onTap == null ? 0.4 : 1,
              child: FeatureImage(asset: asset, size: 22),
            ),
          ),
        ),
      ),
    );
    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
    );
  }
}

class _PointsStrip extends StatelessWidget {
  const _PointsStrip({required this.points, required this.badges});

  final int points;
  final int badges;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            radius: 16,
            child: Row(
              children: [
                const FeatureImage(asset: ParlinkGlyphs.award, size: 28),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${toPersianNumber(points)} امتیاز',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const Text(
                        'موجودی کیف امتیاز',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SurfaceCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            radius: 16,
            onTap: () => MyBadgesSheet.show(context),
            child: Row(
              children: [
                const FeatureImage(asset: ParlinkGlyphs.award, size: 28),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${toPersianNumber(badges)} نشان',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const Text(
                        'مشاهده نشان‌ها',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({
    required this.profile,
    this.sharafUser,
    this.sharafRole,
    this.sharafUserMap = const {},
    this.sharafPrivacy,
    this.perspective = 'owner',
    required this.lifetimeEarned,
    this.mediaVerified = false,
    this.postsCount = 0,
    this.worksCount = 0,
    this.contributionsCount = 0,
    this.onCopyPhone,
    this.onCopyEmail,
  });

  final UserProfile profile;
  final SharafUserModel? sharafUser;
  final SharafRole? sharafRole;
  final Map<String, dynamic> sharafUserMap;
  final Map<String, dynamic>? sharafPrivacy;
  final String perspective;
  final int lifetimeEarned;
  final bool mediaVerified;
  final int postsCount;
  final int worksCount;
  final int contributionsCount;
  final VoidCallback? onCopyPhone;
  final VoidCallback? onCopyEmail;

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'پ';
    String first(String s) => String.fromCharCode(s.runes.first);
    if (parts.length == 1) return first(parts.first);
    return '${first(parts.first)}${first(parts.last)}';
  }

  static String? _genderLabel(String? raw) => switch (raw) {
        'male' => 'مرد',
        'female' => 'زن',
        'other' => 'ترجیح می‌دهم نگویم',
        _ => null,
      };

  String? get _birthLabel {
    final raw = profile.birthDate;
    if (raw == null || raw.isEmpty) return null;
    final dt = DateTime.tryParse(raw);
    if (dt == null) return null;
    return JalaliDates.format(dt);
  }

  String _roleChipLabel(int completion) {
    if (sharafRole != null) {
      return sharafRole!.titleFa;
    }
    if (profile.isRepresentative) return 'نماینده مجلس شورای اسلامی';
    if (profile.isOfficeChief) return 'مسئول دفتر نماینده';
    if (profile.isCouncilMember) return 'عضو شورای اسلامی شهر';
    return completion >= 100
        ? 'شهروند · پروفایل کامل'
        : 'شهروند · ${toPersianNumber(completion)}٪ تکمیل';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isOwner = perspective == 'owner';
    final isSharaf = sharafRole != null;

    final rawRoleId =
        sharafUserMap['role_id']?.toString() ?? sharafRole?.id ?? '';
    final maskStudent =
        SharafProfileHelper.shouldApplyStudentShield(rawRoleId, perspective);
    final hideAboutForPeer =
        perspective == 'peer' && sharafPrivacy?['about'] == false;

    final sharafName = (sharafUserMap['full_name']?.toString() ?? '').trim();
    final baseName = profile.fullName.trim().isNotEmpty
        ? profile.fullName.trim()
        : (sharafName.isNotEmpty
            ? sharafName
            : (sharafUser?.fullName ?? '').trim());
    final effectiveName = maskStudent
        ? SharafProfileHelper.maskStudentName(
            baseName.isNotEmpty ? baseName : 'دانش‌آموز',
          )
        : (baseName.isNotEmpty ? baseName : 'کاربر پارلینک');

    final rawOrg = (sharafUserMap['organization']?.toString() ?? '').trim();
    final organization = maskStudent
        ? 'مدرسه'
        : (hideAboutForPeer
            ? ''
            : (rawOrg.isNotEmpty
                ? rawOrg
                : (sharafUser?.organization ?? '').trim()));

    final rawJobTitle = (sharafUserMap['job_title']?.toString() ??
            sharafUserMap['title']?.toString() ??
            '')
        .trim();
    final jobTitle = hideAboutForPeer
        ? ''
        : (rawJobTitle.isNotEmpty
            ? rawJobTitle
            : (sharafUser?.title ?? '').trim());

    final rawFocus = (sharafUserMap['focus_area']?.toString() ??
            sharafUserMap['expertise_area']?.toString() ??
            '')
        .trim();
    final focusArea = rawFocus.isNotEmpty
        ? rawFocus
        : (sharafUser?.expertiseArea ?? '').trim();

    final completion = profile.profileCompletionPercentage;
    final location = [
      if (profile.province != null && profile.province!.isNotEmpty)
        profile.province,
      if (profile.cityName != null && profile.cityName!.isNotEmpty)
        profile.cityName,
    ].join(' · ');

    final avatarUrl = profile.avatarUrl?.isNotEmpty == true
        ? profile.avatarUrl
        : (sharafUserMap['avatar_url']?.toString() ?? sharafUser?.avatarUrl);
    final gender = _genderLabel(profile.gender);
    final birth = _birthLabel;
    final bio = profile.bio?.trim();
    final hasBio =
        !maskStudent && !hideAboutForPeer && bio != null && bio.isNotEmpty;

    final roleAccent = sharafRole?.accentColor ?? AppColors.primaryDark;

    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 84,
                    height: 84,
                    child: CircularProgressIndicator(
                      value: completion.clamp(0, 100) / 100,
                      strokeWidth: 4,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                      color: AppColors.primary,
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                  CircleAvatar(
                    radius: 34,
                    backgroundColor: AppColors.backgroundAccent,
                    backgroundImage: appCachedImageProvider(avatarUrl),
                    child: avatarUrl == null || avatarUrl.isEmpty
                        ? Text(
                            _initials(effectiveName),
                            style: textTheme.titleLarge?.copyWith(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w800,
                            ),
                          )
                        : null,
                  ),
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: CitizenMedalBadge(
                      lifetimeEarned: lifetimeEarned,
                      size: 26,
                    ),
                  ),
                ],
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
                            effectiveName,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryDark,
                              height: 1.3,
                            ),
                          ),
                        ),
                        if (mediaVerified) ...[
                          const SizedBox(width: 4),
                          const VerifiedBlueTick(size: 18),
                        ],
                      ],
                    ),
                    if (isSharaf &&
                        (organization.isNotEmpty || jobTitle.isNotEmpty)) ...[
                      const SizedBox(height: 3),
                      Text(
                        [
                          if (jobTitle.isNotEmpty) jobTitle,
                          if (organization.isNotEmpty) organization,
                        ].join(' · '),
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF4B635A),
                        ),
                      ),
                    ],
                    if (isSharaf && focusArea.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'حوزه تمرکز: $focusArea',
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11,
                          color: Color(0xFF6B8A7E),
                        ),
                      ),
                    ],
                    if (location.isNotEmpty && !maskStudent) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const FeatureImage(
                            asset: ParlinkGlyphs.location,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              location,
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isSharaf
                                ? roleAccent.withValues(alpha: 0.12)
                                : (profile.isOfficial
                                    ? AppColors.primary.withValues(alpha: 0.12)
                                    : (completion >= 100
                                        ? AppColors.primary
                                            .withValues(alpha: 0.12)
                                        : AppColors.accent
                                            .withValues(alpha: 0.14))),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            _roleChipLabel(completion),
                            style: textTheme.labelMedium?.copyWith(
                              color: isSharaf
                                  ? roleAccent
                                  : (profile.isOfficial || completion >= 100
                                      ? AppColors.primaryDark
                                      : const Color(0xFF9A6A00)),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (isSharaf || profile.isOfficial)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: completion >= 100
                                  ? const Color(0xFFE6F4F0)
                                  : const Color(0xFFFFF4D8),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              completion >= 100
                                  ? 'پروفایل کامل'
                                  : '${toPersianNumber(completion)}٪ تکمیل',
                              style: textTheme.labelSmall?.copyWith(
                                color: completion >= 100
                                    ? const Color(0xFF08775F)
                                    : const Color(0xFF9A6A00),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (hasBio) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.backgroundAccent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                bio,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textPrimary,
                  height: 1.6,
                ),
              ),
            ),
          ],
          if (isOwner) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (profile.phoneNumber != null &&
                    profile.phoneNumber!.isNotEmpty)
                  _InfoChip(
                    label: toPersianDigits(profile.phoneNumber!),
                    onLongPress: onCopyPhone,
                  ),
                if (profile.email != null && profile.email!.isNotEmpty)
                  _InfoChip(label: profile.email!, onLongPress: onCopyEmail),
                if (gender != null) _InfoChip(label: gender),
                if (birth != null) _InfoChip(label: birth),
                if (profile.electoralDistrict != null &&
                    profile.electoralDistrict!.isNotEmpty)
                  _InfoChip(label: profile.electoralDistrict!),
                if (profile.representationPeriod != null &&
                    profile.representationPeriod!.isNotEmpty)
                  _InfoChip(label: 'دوره ${profile.representationPeriod!}'),
                if (profile.commission != null &&
                    profile.commission!.isNotEmpty)
                  _InfoChip(label: 'کمیسیون ${profile.commission!}'),
                if (profile.councilRole != null &&
                    profile.councilRole!.isNotEmpty)
                  _InfoChip(label: profile.councilRole!),
                if (profile.supervisorFullName != null &&
                    profile.supervisorFullName!.isNotEmpty)
                  _InfoChip(label: 'نماینده: ${profile.supervisorFullName!}'),
              ],
            ),
          ],
          if (isSharaf) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Divider(color: Color(0xFFE5EFEA), height: 1),
            ),
            SharafMetricsRow(
              postsCount: postsCount,
              worksCount: worksCount,
              contributionsCount: contributionsCount,
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.label, this.onLongPress});

  final String label;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
          ),
        ),
      ),
    );
  }
}

class _CompletionNudge extends StatelessWidget {
  const _CompletionNudge({
    required this.percentage,
    required this.missing,
    required this.onTap,
  });

  final int percentage;
  final List<String> missing;
  final VoidCallback onTap;

  static String _label(String field) => switch (field) {
        'firstName' => 'نام',
        'lastName' => 'نام خانوادگی',
        'phoneNumber' => 'شماره موبایل',
        'city' => 'شهر',
        'avatar' => 'تصویر',
        'email' => 'ایمیل',
        'gender' => 'جنسیت',
        'birthDate' => 'تاریخ تولد',
        _ => field,
      };

  @override
  Widget build(BuildContext context) {
    final missingText = missing.isEmpty
        ? 'چند مورد دیگر برای تکمیل مانده است'
        : 'باقی‌مانده: ${missing.map(_label).join('، ')}';

    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      radius: 16,
      onTap: onTap,
      child: Row(
        children: [
          const FeatureImage(asset: ParlinkGlyphs.suggestions, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'پروفایل ${toPersianNumber(percentage)}٪ تکمیل شده',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                      ),
                ),
                const SizedBox(height: 3),
                Text(
                  missingText,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
        ],
      ),
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow({required this.items});

  final List<({String asset, String label, VoidCallback onTap})> items;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: _QuickActionCard(
              asset: items[i].asset,
              label: items[i].label,
              onTap: items[i].onTap,
            ),
          ),
        ],
      ],
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.asset,
    required this.label,
    required this.onTap,
  });

  final String asset;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      radius: 16,
      onTap: onTap,
      child: Column(
        children: [
          FeatureImage(asset: asset, size: 40),
          const SizedBox(height: 8),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryDark,
                ),
          ),
        ],
      ),
    );
  }
}

class _MenuGroup extends StatelessWidget {
  const _MenuGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: EdgeInsets.zero,
      radius: 18,
      child: Column(children: children),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    this.asset,
    this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.showDivider = true,
    this.semanticsIdentifier,
  });

  final String? asset;
  final IconData? icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;
  final bool showDivider;
  final String? semanticsIdentifier;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Semantics(
      identifier: semanticsIdentifier,
      label: '$title، $subtitle',
      button: true,
      enabled: enabled,
      child: Column(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              child: Opacity(
                opacity: enabled ? 1 : 0.45,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                  child: Row(
                    children: [
                      if (icon != null)
                        Container(
                          width: 36,
                          height: 36,
                          decoration: const BoxDecoration(
                            color: Color(0xFFDCF5ED),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            icon,
                            size: 20,
                            color: const Color(0xFF0F5B44),
                          ),
                        )
                      else if (asset != null)
                        FeatureImage(asset: asset!, size: 36),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryDark,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    color: AppColors.textSecondary,
                                    height: 1.35,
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
                ),
              ),
            ),
          ),
          if (showDivider)
            const Divider(height: 1, indent: 62, color: AppColors.divider),
        ],
      ),
    );
  }
}

class _AppAboutFooter extends StatelessWidget {
  const _AppAboutFooter();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const BrandLogo.light(height: 36),
        const SizedBox(height: 8),
        Text(
          AppInfo.appNameFa,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDark,
              ),
        ),
        const SizedBox(height: 4),
        Text(
          AppInfo.versionLabelFa,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.textMuted,
              ),
        ),
      ],
    );
  }
}
