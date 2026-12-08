import 'package:flutter/material.dart';
import 'package:parlink_representatives/core/constants/app_assets.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/widgets/brand_logo.dart';
import 'package:parlink_representatives/core/widgets/feature_image.dart';
import 'package:parlink_representatives/core/api/rep_auth_api.dart';
import 'package:parlink_representatives/domain/store/mock_store.dart';
import 'package:parlink_representatives/presentation/auth/otp_page.dart';
import 'package:parlink_representatives/presentation/auth/widgets.dart';

/// ورود نماینده / مسئول دفتر — فقط نام کاربری و رمز عبور، سپس OTP.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  bool _obscure = true;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final username = _usernameController.text.trim();
    final password = _passwordController.text;
    if (username.length < 3) {
      _error('نام کاربری را کامل وارد کنید.');
      return;
    }
    if (password.length < 6) {
      _error('رمز عبور را وارد کنید.');
      return;
    }

    setState(() => _loading = true);

    String? phone;
    String? phoneHint;
    String resolvedUsername = username;

    if (MockStore.remoteEnabled) {
      final remote = await RepAuthApi.loginWithPassword(
        username: username,
        password: password,
      );
      if (!mounted) return;
      if (remote.status != PasswordLoginStatus.success) {
        setState(() => _loading = false);
        _error(switch (remote.status) {
          PasswordLoginStatus.invalidCredentials =>
            'نام کاربری یا رمز عبور اشتباه است.',
          PasswordLoginStatus.serverUnavailable =>
            'سرور در دسترس نیست. اتصال اینترنت یا وضعیت سرور را بررسی کنید.',
          PasswordLoginStatus.success => '',
        });
        return;
      }
      phone = remote.phone;
      phoneHint = remote.phoneHint;
      resolvedUsername = remote.username ?? username;
    } else {
      // مسیر نمایشی آفلاین
      phone = '09120000000';
      phoneHint = phone;
    }

    if (!mounted) return;
    setState(() => _loading = false);
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OtpPage(
          phoneNumber: phone!,
          phoneHint: phoneHint,
          username: resolvedUsername,
          passwordLogin: true,
        ),
      ),
    );
  }

  void _error(String message) {
    showToastMessage(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: Navigator.of(context).canPop()
          ? AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              foregroundColor: AppColors.primaryDark,
              title: const Text('ورود متخصصان'),
            )
          : null,
      body: AuthBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                const BrandLogo.light(height: 72),
                const SizedBox(height: 8),
                Text(
                  'پارلینک نمایندگان',
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Image.asset(
                  AppAssets.iconOtp,
                  height: 148,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (_, error, stackTrace) => const FeatureImage(
                    asset: ParlinkGlyphs.chat,
                    size: 120,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'ورود',
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'با نام کاربری و رمز عبور وارد شوید؛ سپس کد پیامک را تأیید کنید.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 22),
                AuthGlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _usernameController,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.left,
                        autocorrect: false,
                        decoration: fieldDecoration(
                          label: 'نام کاربری',
                          hint: 'پارلینک آیدی',
                          icon: Icons.person_outline_rounded,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _passwordController,
                        obscureText: _obscure,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.left,
                        decoration: fieldDecoration(
                          label: 'رمز عبور',
                          hint: 'رمز عبور حساب',
                          icon: Icons.lock_outline_rounded,
                        ).copyWith(
                          suffixIcon: IconButton(
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 20,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'پس از تأیید رمز، کد یکبارمصرف به موبایل ثبت‌شده ارسال می‌شود.',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 18),
                      AuthPrimaryButton(
                        label: 'ادامه',
                        loading: _loading,
                        icon: Icons.login_rounded,
                        onPressed: _loading ? null : _signIn,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'با ادامه، شرایط استفاده و حریم خصوصی را می‌پذیرید.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textMuted,
                    height: 1.5,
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
