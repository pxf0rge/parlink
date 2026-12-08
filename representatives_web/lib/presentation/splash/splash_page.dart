import 'dart:async';

import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/api/api_config.dart';
import 'package:parlink_representatives_web/core/api/rep_auth_api.dart';
import 'package:parlink_representatives_web/core/prefs/app_prefs.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/widgets/brand_logo.dart';
import 'package:parlink_representatives_web/domain/session_role.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';

/// اسپلش راه‌اندازی — اتصال سرور را چک می‌کند و نشست ذخیره‌شده را بازیابی می‌کند.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

enum _ServerCheckState { checking, online, offline }

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _contentSlide;
  late final Animation<double> _loaderOpacity;

  _ServerCheckState _serverState = _ServerCheckState.checking;
  var _checking = false;
  var _statusOverride = '';

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _logoOpacity = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
    );

    _contentSlide = Tween<double>(begin: 18, end: 0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.15, 0.75, curve: Curves.easeOutCubic),
      ),
    );

    _loaderOpacity = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.45, 1.0, curve: Curves.easeOut),
    );

    _animationController.forward();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final results = await Future.wait<Object?>([
      Future<void>.delayed(const Duration(milliseconds: 1400)),
      ApiConfig.checkHealth(),
    ]);
    if (!mounted) return;

    final online = results[1] as bool;
    if (online) {
      setState(() => _serverState = _ServerCheckState.online);
      await _goNext(preferCacheIfOffline: false);
      return;
    }

    // سرور قطع — اگر نشست کش‌شده باشد مستقیم خانه.
    final cached = await _cachedSessionIfAny();
    if (!mounted) return;
    if (cached != null) {
      setState(() {
        _serverState = _ServerCheckState.online;
        _statusOverride = 'ورود با نشست ذخیره‌شده…';
      });
      await _enterHome(cached);
      return;
    }

    setState(() => _serverState = _ServerCheckState.offline);
  }

  Future<void> _retryCheck() async {
    if (_checking) return;
    setState(() {
      _checking = true;
      _serverState = _ServerCheckState.checking;
      _statusOverride = '';
    });
    final online = await ApiConfig.checkHealth();
    if (!mounted) return;
    setState(() {
      _checking = false;
      _serverState =
          online ? _ServerCheckState.online : _ServerCheckState.offline;
    });
    if (online) {
      await _goNext(preferCacheIfOffline: false);
    }
  }

  Future<RepSessionUser?> _cachedSessionIfAny() async {
    if (!await AppPrefs.hasAccessToken()) return null;
    return AppPrefs.sessionUser();
  }

  Future<void> _goNext({required bool preferCacheIfOffline}) async {
    await AppPrefs.markSplashSeen();
    if (!mounted) return;

    setState(() => _statusOverride = 'در حال بررسی نشست…');

    final restored = await RepAuthApi.tryRestoreSession();
    if (!mounted) return;

    if (restored != null) {
      await _enterHome(restored);
      return;
    }

    if (preferCacheIfOffline) {
      final cached = await _cachedSessionIfAny();
      if (cached != null && mounted) {
        await _enterHome(cached);
        return;
      }
    }

    final onboardingDone = await AppPrefs.hasCompletedOnboarding();
    if (!mounted) return;
    final next = onboardingDone ? '/login' : '/onboarding';
    Navigator.of(context).pushReplacementNamed(next);
  }

  Future<void> _enterHome(RepSessionUser session) async {
    final role = SessionRole.fromApi(session.role);
    if (role == null) {
      await AppPrefs.clearSession();
      if (!mounted) return;
      final onboardingDone = await AppPrefs.hasCompletedOnboarding();
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(
        onboardingDone ? '/login' : '/onboarding',
      );
      return;
    }

    MockStore.instance.signIn(
      role: role,
      phone: session.phone,
      fullName: session.fullName,
      avatarUrl: session.avatarUrl,
      electoralDistrict: session.electoralDistrict,
      representationPeriod: session.representationPeriod,
      province: session.province,
      cityName: session.cityName,
      supervisorFullName: session.supervisorFullName,
      email: session.email,
      bio: session.bio,
      cityId: session.cityId,
    );
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed('/home');
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  String get _statusLabel {
    if (_statusOverride.isNotEmpty) return _statusOverride;
    return switch (_serverState) {
      _ServerCheckState.checking => 'در حال بررسی اتصال به سرور…',
      _ServerCheckState.online => 'اتصال برقرار شد',
      _ServerCheckState.offline => 'سرور در دسترس نیست',
    };
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final offline = _serverState == _ServerCheckState.offline;

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const _SplashBackground(),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  const Spacer(flex: 3),
                  AnimatedBuilder(
                    animation: Listenable.merge([
                      _logoOpacity,
                      _contentSlide,
                    ]),
                    builder: (context, child) {
                      return Transform.translate(
                        offset: Offset(0, _contentSlide.value),
                        child: Opacity(
                          opacity: _logoOpacity.value,
                          child: child,
                        ),
                      );
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const BrandLogo.dark(height: 128),
                        const SizedBox(height: 20),
                        Text(
                          'پارلینک نمایندگان',
                          textAlign: TextAlign.center,
                          style: textTheme.headlineMedium?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 28),
                          child: Text(
                            'ارتباط مستقیم‌تر با مردم، تصمیم‌گیری آگاهانه‌تر',
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                              height: 1.7,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(flex: 2),
                  FadeTransition(
                    opacity: _loaderOpacity,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_serverState == _ServerCheckState.checking ||
                            _statusOverride.isNotEmpty) ...[
                          SizedBox(
                            width: 28,
                            height: 28,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: AppColors.primary,
                              backgroundColor:
                                  AppColors.primary.withValues(alpha: 0.12),
                            ),
                          ),
                          const SizedBox(height: 14),
                        ] else if (_serverState ==
                            _ServerCheckState.online) ...[
                          const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 32,
                            color: AppColors.success,
                          ),
                          const SizedBox(height: 12),
                        ] else ...[
                          const Icon(
                            Icons.cloud_off_outlined,
                            size: 32,
                            color: AppColors.error,
                          ),
                          const SizedBox(height: 12),
                        ],
                        Text(
                          _statusLabel,
                          textAlign: TextAlign.center,
                          style: textTheme.labelMedium?.copyWith(
                            color: offline
                                ? AppColors.error
                                : _serverState == _ServerCheckState.online &&
                                        _statusOverride.isEmpty
                                    ? AppColors.success
                                    : AppColors.textSecondary,
                          ),
                        ),
                        if (offline) ...[
                          const SizedBox(height: 8),
                          Text(
                            'اتصال اینترنت یا وضعیت سرور را بررسی کنید.',
                            textAlign: TextAlign.center,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textMuted,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 18),
                          FilledButton.icon(
                            onPressed: _checking ? null : _retryCheck,
                            icon: _checking
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.refresh_rounded, size: 18),
                            label: Text(
                              _checking ? 'در حال بررسی…' : 'تلاش مجدد',
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 22,
                                vertical: 12,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _checking
                                ? null
                                : () => _goNext(preferCacheIfOffline: true),
                            child: const Text('ادامه بدون اتصال'),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 48),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SplashBackground extends StatelessWidget {
  const _SplashBackground();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFFFFFFFF),
            AppColors.background,
            AppColors.backgroundAccent,
          ],
        ),
      ),
    );
  }
}
