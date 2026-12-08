import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/sharaf/data/datasources/sharaf_api_client.dart';
import 'package:parlink/features/sharaf/data/repositories/sharaf_repository_impl.dart';
import 'package:parlink/features/sharaf/domain/entities/sharaf_role.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_auth_cubit.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_back_header.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_badge_shelf_dialog.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_profile_perspective_switch.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_profile_sections.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_user_avatar.dart';

class SharafProfileScreen extends StatefulWidget {
  final SharafRepository? repository;
  final int? targetUserId;
  final bool useSafeArea;

  const SharafProfileScreen({
    super.key,
    this.repository,
    this.targetUserId,
    this.useSafeArea = true,
  });

  @override
  State<SharafProfileScreen> createState() => _SharafProfileScreenState();
}

class _SharafProfileScreenState extends State<SharafProfileScreen> {
  late final SharafRepository _repo;

  String _currentPerspective = 'owner';
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic>? _profileData;

  int _userId = 1;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? SharafRepositoryImpl();

    try {
      final authCubit = BlocProvider.of<SharafAuthCubit>(context, listen: false);
      if (authCubit.state is SharafAuthenticated) {
        _userId = (authCubit.state as SharafAuthenticated).user.id;
      } else if (widget.targetUserId != null) {
        _userId = widget.targetUserId!;
      }
    } catch (_) {
      if (widget.targetUserId != null) {
        _userId = widget.targetUserId!;
      }
    }

    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final res = await _repo.getProfile(_userId, viewer: _currentPerspective);
      if (mounted) {
        setState(() {
          _profileData = res;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = _friendlyError(e);
          _isLoading = false;
        });
      }
    }
  }

  String _friendlyError(Object error) {
    if (error is SharafApiException &&
        (error.statusCode == 404 || error.code == 'USER_NOT_FOUND' || error.code == 'PROFILE_NOT_FOUND')) {
      return 'نمایه شرفی برای این حساب ساخته نشده است. یک بار از شرف خارج شوید و با شماره همراه خود دوباره وارد شوید.';
    }

    if (error is SharafApiException && error.statusCode == 401) {
      return 'نشست کاربری شما منقضی شده است. لطفاً دوباره وارد شرف شوید.';
    }

    return 'خطا در دریافت اطلاعات نمایه: $error';
  }

  void _showPrivacySettingsModal() {
    final user = _profileData?['user'] as Map<String, dynamic>?;
    final rawPrivacy = user?['privacy_settings'] as Map<String, dynamic>?;
    SharafPrivacySettingsSheet.show(
      context,
      repository: _repo,
      initialSettings: rawPrivacy,
      onSaved: _loadProfile,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F8F6),
        body: SafeArea(
          top: widget.useSafeArea,
          bottom: false,
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF08775F)))
              : _buildContent(),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Iconsax.info_circle_copy, size: 48, color: Color(0xFFEF4444)),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontFamily: 'Vazirmatn', color: AppColors.textPrimary),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadProfile,
                child: const Text('تلاش مجدد'),
              ),
            ],
          ),
        ),
      );
    }

    final isOwner = _currentPerspective == 'owner';
    final data = _profileData ?? {};
    final user = data['user'] as Map<String, dynamic>? ?? {};
    final works = SharafProfileHelper.filterByPerspective(
      data['portfolio_works'] as List<dynamic>? ?? [],
      _currentPerspective,
    );
    final posts = SharafProfileHelper.filterByPerspective(
      data['posts'] as List<dynamic>? ?? [],
      _currentPerspective,
    );
    final contributions = data['contributions'] as List<dynamic>? ?? [];
    final badges = data['badges'] as List<dynamic>? ?? [];

    final roleId = user['role_id']?.toString() ?? 'university_prof';
    final role = SharafRole.findById(roleId);
    final maskStudent =
        SharafProfileHelper.shouldApplyStudentShield(roleId, _currentPerspective);
    final rawName = user['full_name']?.toString() ?? 'کاربر پارلینک';
    final fullName =
        maskStudent ? SharafProfileHelper.maskStudentName(rawName) : rawName;
    final organization =
        maskStudent ? 'مدرسه' : (user['organization']?.toString() ?? '');
    final focusArea = user['focus_area']?.toString() ?? user['expertise_area']?.toString() ?? '';
    final avatarUrl = user['avatar_url']?.toString();

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildBackHeader(context, isOwner ? 'پروفایل حرفه‌ای من' : 'پیش‌نمایش پروفایل'),
          const SizedBox(height: 8),

          // Profile Cover Banner
          SharafProfileCoverCard(role: role),
          const SizedBox(height: 14),

          // Profile Identity Card
          _buildIdentityCard(
            fullName: fullName,
            avatarUrl: avatarUrl,
            role: role,
            organization: organization,
            focusArea: focusArea,
            postsCount: posts.length,
            worksCount: works.length,
            contributionsCount: contributions.length,
          ),
          const SizedBox(height: 16),

          // Perspective Switcher
          SharafProfilePerspectiveSwitch(
            currentPerspective: _currentPerspective,
            onPerspectiveChanged: (newP) {
              setState(() => _currentPerspective = newP);
              _loadProfile();
            },
          ),
          const SizedBox(height: 14),

          // Representative Summary Banner (Shown when perspective is 'rep')
          if (_currentPerspective == 'rep') ...[
            const SharafRepresentativeSummaryBanner(),
            const SizedBox(height: 14),
          ],

          // Action buttons + Portfolio / Posts / Contributions Tabs
          SharafPortfolioContentSection(
            repository: _repo,
            works: works,
            posts: posts,
            contributions: contributions,
            isOwner: isOwner,
            onRefresh: _loadProfile,
          ),
          const SizedBox(height: 20),

          // Profile Management Actions (If owner)
          if (isOwner) ...[
            SharafProfileManagementCard(
              onPrivacyTap: _showPrivacySettingsModal,
              onBadgesTap: () => SharafBadgeShelfDialog.show(context, badges: badges),
            ),
            const SizedBox(height: 16),
          ],
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildBackHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: SharafBackHeader(
        title: title,
        icon: Icons.arrow_forward_ios_rounded,
        iconSize: 14,
        buttonSize: 32,
        titleFontSize: 16,
        titleColor: const Color(0xFF0F1E19),
        borderColor: const Color(0xFFD6EBE4),
        borderRadius: 10,
        onBack: () async {
          final navigator = Navigator.of(context);
          final popped = await navigator.maybePop();
          if (!popped && context.mounted) {
            Navigator.of(context, rootNavigator: true).maybePop();
          }
        },
      ),
    );
  }

  Widget _buildIdentityCard({
    required String fullName,
    String? avatarUrl,
    required SharafRole role,
    required String organization,
    required String focusArea,
    required int postsCount,
    required int worksCount,
    required int contributionsCount,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFD6EBE4), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0D5C4A).withAlpha(10),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar with completion ring
              SharafUserAvatar(
                avatarUrl: avatarUrl,
                fullName: fullName,
                size: 52,
                progress: 0.85,
                showProgressBadge: false,
              ),
              const SizedBox(width: 14),

              // Names and org
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            fullName,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF0F1E19),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8F6F1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            role.titleFa,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0D5C4A),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      organization,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        color: Color(0xFF4B635A),
                      ),
                    ),
                    if (focusArea.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        'حوزه تمرکز: $focusArea',
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11,
                          color: Color(0xFF88A097),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(color: Color(0xFFE5EFEA), height: 1),
          ),

          // Metrics 3 columns
          SharafMetricsRow(
            postsCount: postsCount,
            worksCount: worksCount,
            contributionsCount: contributionsCount,
          ),
        ],
      ),
    );
  }
}
