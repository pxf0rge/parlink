import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:parlink/core/router/app_shell_nav.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/auth/data/auth_session_storage.dart';
import 'package:parlink/features/home/presentation/pages/home_page.dart';
import 'package:parlink/features/home/presentation/widgets/home_sections.dart';
import 'package:parlink/features/profile/presentation/pages/profile_page.dart';
import 'package:parlink/features/representatives/presentation/pages/representatives_page.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_home_screen.dart';
import 'package:parlink/features/support/presentation/pages/support_hub_page.dart';

/// شِل اصلی اپلیکیشن پارلینک:
/// بر اساس نقش کاربر، صفحه خانه منطبق با نقش وی (شهروندی یا نخبگانی شرف) نمایش داده می‌شود.
class AppShellPage extends StatefulWidget {
  const AppShellPage({super.key});

  @override
  State<AppShellPage> createState() => _AppShellPageState();
}

class _AppShellPageState extends State<AppShellPage> {
  /// خانه به‌عنوان اولین تب از سمت راست (ایندکس ۰).
  int _index = AppShellNav.homeTab;
  bool _isSharaf = false;

  List<Widget> get _tabs => [
    _isSharaf ? const SharafHomeScreen(isStandalone: false) : const HomePage(),
    const RepresentativesPage(),
    const SupportHubPage(),
    const ProfilePage(),
  ];

  @override
  void initState() {
    super.initState();
    AppShellNav.activeTab.value = _index;
    AppShellNav.tabRequest.addListener(_onTabRequest);
    AppShellNav.profileRefreshRevision.addListener(_onProfileRevision);
    _checkUserRole();
  }

  void _onProfileRevision() {
    _checkUserRole();
  }

  Future<void> _checkUserRole() async {
    try {
      final user = await AuthSessionStorage().readCachedUser();
      if (mounted && user != null && user.isSharafUser != _isSharaf) {
        setState(() => _isSharaf = user.isSharafUser);
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    AppShellNav.tabRequest.removeListener(_onTabRequest);
    AppShellNav.profileRefreshRevision.removeListener(_onProfileRevision);
    super.dispose();
  }

  void _selectTab(int value) {
    if (_index != value) {
      setState(() => _index = value);
    }
    AppShellNav.activeTab.value = value;
    if (value == AppShellNav.homeTab || value == AppShellNav.profileTab) {
      _checkUserRole();
    }
  }

  void _onTabRequest() {
    final next = AppShellNav.tabRequest.value;
    if (next == null) return;
    _selectTab(next);
    AppShellNav.tabRequest.value = null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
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
        child: IndexedStack(
          index: _index,
          children: _tabs,
        ),
      ),
      bottomNavigationBar: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.glassFill.withValues(alpha: 0.78),
              border: Border(
                top: BorderSide(color: Colors.white.withValues(alpha: 0.55)),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryDark.withValues(alpha: 0.08),
                  blurRadius: 18,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: ParlinkBottomNavigation(
              currentIndex: _index,
              onTap: _selectTab,
            ),
          ),
        ),
      ),
    );
  }
}
