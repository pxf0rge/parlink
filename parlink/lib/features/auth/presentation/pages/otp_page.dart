import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink/core/constants/app_assets.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/semantics/app_semantics.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/auth/data/auth_repository.dart';
import 'package:parlink/features/auth/presentation/pages/complete_profile_page.dart';
import 'package:parlink/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:parlink_representatives/domain/session_role.dart' as rep_role;
import 'package:parlink_representatives/domain/store/mock_store.dart' as rep_store;

class OtpPage extends StatefulWidget {
  const OtpPage({
    super.key,
    required this.phoneNumber,
    this.purpose = 'login',
  });

  final String phoneNumber;
  final String purpose;

  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> {
  final _auth = AuthRepository();
  final _controllers = List.generate(5, (_) => TextEditingController());
  final _focusNodes = List.generate(5, (_) => FocusNode());
  bool _loading = false;
  bool _resending = false;
  int _secondsLeft = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String get _code => _controllers.map((c) => c.text).join();

  void _startTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft -= 1);
      }
    });
  }

  void _onDigitChanged(int index, String value) {
    if (value.length > 1) {
      _controllers[index].text = value[value.length - 1];
    }
    if (value.isNotEmpty && index < 4) {
      _focusNodes[index + 1].requestFocus();
    }
    if (_code.length == 5) {
      _verify();
    }
  }

  Future<void> _verify() async {
    final code = _code;
    if (code.length < 5) return;
    setState(() => _loading = true);
    try {
      final result = await _auth.verifyOtp(
        phoneNumber: widget.phoneNumber,
        code: code,
        purpose: widget.purpose,
      );
      if (!mounted) return;

      if (result.needsRegistration) {
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => CompleteProfilePage(
              registrationToken: result.registrationToken!,
              phoneNumber: widget.phoneNumber,
            ),
          ),
        );
        return;
      }

      if (result.user != null && result.user!.isOfficial) {
        final role = rep_role.SessionRole.fromApi(result.user!.role ?? '') ??
            rep_role.SessionRole.representative;
        rep_store.MockStore.instance.signIn(
          role: role,
          phone: result.user!.phoneNumber ?? widget.phoneNumber,
          fullName: result.user!.fullName,
          avatarUrl: result.user!.avatarUrl,
          electoralDistrict: result.user!.electoralDistrict,
          representationPeriod: result.user!.representationPeriod,
          province: result.user!.province,
          cityName: result.user!.cityName,
          supervisorFullName: result.user!.supervisorFullName,
          email: result.user!.email,
          bio: result.user!.bio,
          cityId: result.user!.cityId,
        );
      }

      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
    } on ApiException catch (error) {
      _showError(error.message);
      for (final c in _controllers) {
        c.clear();
      }
      _focusNodes.first.requestFocus();
    } on Exception catch (error) {
      _showError(error.toString());
      for (final c in _controllers) {
        c.clear();
      }
      _focusNodes.first.requestFocus();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resend() async {
    setState(() => _resending = true);
    try {
      await _auth.sendOtp(
        phoneNumber: widget.phoneNumber,
        purpose: widget.purpose,
      );
      _startTimer();
    } on ApiException catch (error) {
      _showError(error.message);
    } on Exception catch (error) {
      _showError(error.toString());
    } finally {
      if (mounted) setState(() => _resending = false);
    }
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

  String get _timerLabel {
    final m = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final s = (_secondsLeft % 60).toString().padLeft(2, '0');
    return toPersianDigits('$m:$s');
  }

  String get _phoneDisplay => toPersianDigits(widget.phoneNumber);

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(context, title: 'تأیید شماره'),
      body: AuthBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Image.asset(
                  AppAssets.iconOtp,
                  height: 150,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.high,
                ),
                const SizedBox(height: 18),
                Text(
                  'کد را وارد کنید',
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'کد ۵ رقمی به شمارهٔ زیر پیامک شد.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.55,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  _phoneDisplay,
                  textAlign: TextAlign.center,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                    letterSpacing: 1.2,
                  ),
                ),
                Semantics(
                  identifier: SemanticsIds.otpEditPhone,
                  button: true,
                  label: 'ویرایش شماره',
                  child: TextButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.primary,
                    ),
                    child: const Text(
                      'ویرایش شماره',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                AuthGlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: List.generate(5, (index) {
                            return SizedBox(
                              width: 48,
                              child: Semantics(
                                identifier: SemanticsIds.otpDigit(index),
                                label: 'رقم ${index + 1}',
                                textField: true,
                                child: TextField(
                                  controller: _controllers[index],
                                  focusNode: _focusNodes[index],
                                  textAlign: TextAlign.center,
                                  keyboardType: TextInputType.number,
                                  maxLength: 1,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  onChanged: (value) =>
                                      _onDigitChanged(index, value),
                                  decoration: authInputDecoration(
                                    labelText: '',
                                    counterText: '',
                                  ).copyWith(
                                    contentPadding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                      const SizedBox(height: 24),
                      AuthPrimaryButton(
                        semanticsIdentifier: SemanticsIds.otpSubmit,
                        label: 'تأیید و ادامه',
                        loading: _loading,
                        onPressed: _verify,
                      ),
                      const SizedBox(height: 12),
                      Semantics(
                        identifier: SemanticsIds.otpResend,
                        button: true,
                        enabled: _secondsLeft == 0 && !_resending,
                        label: _secondsLeft > 0
                            ? 'ارسال دوباره تا $_timerLabel'
                            : 'ارسال مجدد کد',
                        child: TextButton(
                          onPressed:
                              _secondsLeft == 0 && !_resending ? _resend : null,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primaryDark,
                            disabledForegroundColor: AppColors.textMuted,
                          ),
                          child: Text(
                            _secondsLeft > 0
                                ? 'ارسال دوباره تا $_timerLabel'
                                : 'ارسال مجدد کد',
                          ),
                        ),
                      ),
                    ],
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
