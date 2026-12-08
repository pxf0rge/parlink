import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:parlink/core/constants/app_assets.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/semantics/app_semantics.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/brand_logo.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/auth/data/auth_repository.dart';
import 'package:parlink/features/auth/presentation/pages/google_complete_profile_page.dart';
import 'package:parlink/features/auth/presentation/pages/otp_page.dart';
import 'package:parlink/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:parlink_representatives/presentation/auth/login_page.dart' as rep_auth;

class IranPhoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var text = newValue.text;
    const persian = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    const arabic = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    for (int i = 0; i < 10; i++) {
      text = text.replaceAll(persian[i], '$i');
      text = text.replaceAll(arabic[i], '$i');
    }
    text = text.replaceAll(RegExp(r'\D'), '');
    if (text.length > 11) {
      text = text.substring(0, 11);
    }
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  static const String _kPhoneErrorMessage =
      'شماره تلفن وارد شده معتبر نمی باشد، لطفا با فرمت 09xxxxxxxxx وارد کنید.';

  final _phoneController = TextEditingController();
  final _auth = AuthRepository();
  bool _loading = false;
  bool _googleLoading = false;
  String? _phoneError;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  String _normalizePhone(String input) {
    var text = input.trim();
    const persian = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    const arabic = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    for (int i = 0; i < 10; i++) {
      text = text.replaceAll(persian[i], '$i');
      text = text.replaceAll(arabic[i], '$i');
    }
    return text.replaceAll(RegExp(r'\D'), '');
  }

  bool _isValidIranPhone(String phone) {
    return RegExp(r'^09\d{9}$').hasMatch(phone);
  }

  Future<void> _continueWithPhone() async {
    final phone = _normalizePhone(_phoneController.text);
    if (!_isValidIranPhone(phone)) {
      setState(() {
        _phoneError = _kPhoneErrorMessage;
      });
      return;
    }

    setState(() {
      _phoneError = null;
      _loading = true;
    });

    try {
      await _auth.sendOtp(phoneNumber: phone);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OtpPage(
            phoneNumber: phone,
          ),
        ),
      );
    } on ApiException catch (error) {
      if (error.code == 'VALIDATION_FAILED' ||
          error.statusCode == 422 ||
          error.message.toLowerCase().contains('validation failed') ||
          error.errors.containsKey('phoneNumber') ||
          error.errors.containsKey('phone_number')) {
        setState(() {
          _phoneError = _kPhoneErrorMessage;
        });
      } else {
        _showError(error.message);
      }
    } on Exception catch (error) {
      _showError(error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _continueWithGoogle() async {
    setState(() => _googleLoading = true);
    try {
      final result = await _auth.signInWithGoogle();
      if (!mounted) return;

      if (result.needsRegistration) {
        final token = result.registrationToken;
        if (token == null || token.isEmpty) {
          _showError('نشست ثبت‌نام گوگل نامعتبر است.');
          return;
        }
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => GoogleCompleteProfilePage(
              registrationToken: token,
              prefill: result.prefill,
            ),
          ),
        );
        return;
      }

      if (result.user != null) {
        Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
      }
    } on GoogleSignInException catch (error) {
      if (error.code == GoogleSignInExceptionCode.canceled) {
        return;
      }
      _showError('ورود با گوگل لغو یا ناموفق بود.');
    } on ApiException catch (error) {
      _showError(error.message);
    } on Exception catch (error) {
      _showError(error.toString());
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  void _openSpecialistsLogin() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const rep_auth.LoginPage()),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final busy = _loading || _googleLoading;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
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
                  'app_name'.tr(),
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                Image.asset(
                  AppAssets.iconChat,
                  height: 148,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                ),
                const SizedBox(height: 20),
                Text(
                  'ورود یا ثبت‌نام',
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'برای ارتباط و مشارکت، وارد حساب شوید.',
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
                      Semantics(
                        identifier: SemanticsIds.loginPhoneInput,
                        label: 'شماره موبایل',
                        textField: true,
                        child: TextField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          onChanged: (value) {
                            if (_phoneError != null) {
                              setState(() => _phoneError = null);
                            }
                          },
                          inputFormatters: [
                            IranPhoneInputFormatter(),
                          ],
                          decoration: authInputDecoration(
                            labelText: 'شماره موبایل',
                            hintText: 'با ۰۹ شروع می‌شود',
                            prefixIcon: const Icon(ParlinkIcons.call),
                            errorText: _phoneError,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'کد ورود برای این شماره پیامک می‌شود.',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 18),
                      AuthPrimaryButton(
                        semanticsIdentifier: SemanticsIds.loginSubmit,
                        label: 'دریافت کد تأیید',
                        loading: _loading,
                        icon: Icons.sms_rounded,
                        onPressed: busy ? null : _continueWithPhone,
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          const Expanded(child: Divider(color: AppColors.border)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'یا',
                              style: TextStyle(color: AppColors.textMuted),
                            ),
                          ),
                          const Expanded(child: Divider(color: AppColors.border)),
                        ],
                      ),
                      const SizedBox(height: 18),
                      AuthOutlineButton(
                        semanticsIdentifier: SemanticsIds.loginGoogle,
                        label: 'ادامه با Google',
                        loading: _googleLoading,
                        leading: const GoogleColorLogo(size: 22),
                        onPressed: busy ? null : _continueWithGoogle,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _SpecialistsNoticeCard(onTap: _openSpecialistsLogin),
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

class _SpecialistsNoticeCard extends StatelessWidget {
  const _SpecialistsNoticeCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SurfaceCard(
      semanticsIdentifier: SemanticsIds.loginSpecialistsNotice,
      semanticLabel: 'ورود کارشناسان و نمایندگان',
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F766E), Color(0xFF0D9488)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F766E).withValues(alpha: 0.25),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.badge_outlined,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ورود متخصصان',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'نمایندگان مجلس، اعضای شورای شهر و مسئولان دفاتر',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_left_rounded,
            color: AppColors.textMuted,
          ),
        ],
      ),
    );
  }
}
