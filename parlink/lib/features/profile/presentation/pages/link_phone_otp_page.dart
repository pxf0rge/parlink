import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/auth/data/auth_repository.dart';
import 'package:parlink/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:parlink/features/splash/presentation/widgets/splash_background.dart';

/// Step 2: verify OTP and link or change phone on the authenticated account.
class LinkPhoneOtpPage extends StatefulWidget {
  const LinkPhoneOtpPage({
    super.key,
    required this.phoneNumber,
    this.isChange = false,
  });

  final String phoneNumber;
  final bool isChange;

  @override
  State<LinkPhoneOtpPage> createState() => _LinkPhoneOtpPageState();
}

class _LinkPhoneOtpPageState extends State<LinkPhoneOtpPage>
    with SingleTickerProviderStateMixin {
  final _auth = AuthRepository();
  final _controllers = List.generate(5, (_) => TextEditingController());
  final _focusNodes = List.generate(5, (_) => FocusNode());
  bool _loading = false;
  bool _resending = false;
  bool _success = false;
  int _secondsLeft = 60;
  Timer? _timer;
  late final AnimationController _anim;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    )..forward();
    _fade = CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic);
    _startTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNodes.first.requestFocus();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _anim.dispose();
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

  String _normalizeDigits(String raw) {
    const persian = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    const arabic = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    var out = raw;
    for (var i = 0; i < 10; i++) {
      out = out.replaceAll(persian[i], '$i').replaceAll(arabic[i], '$i');
    }
    return out.replaceAll(RegExp(r'\D'), '');
  }

  void _onDigitChanged(int index, String value) {
    final digits = _normalizeDigits(value);
    if (digits.isEmpty) {
      if (_controllers[index].text.isNotEmpty) {
        _controllers[index].clear();
      }
      if (index > 0) {
        _focusNodes[index - 1].requestFocus();
      }
      return;
    }

    if (digits.length >= 5) {
      for (var i = 0; i < 5; i++) {
        _controllers[i].value = TextEditingValue(
          text: digits[i],
          selection: const TextSelection.collapsed(offset: 1),
        );
      }
      _focusNodes[4].requestFocus();
      _verify();
      return;
    }

    final digit = digits[digits.length - 1];
    if (_controllers[index].text != digit) {
      _controllers[index].value = TextEditingValue(
        text: digit,
        selection: const TextSelection.collapsed(offset: 1),
      );
    }
    if (index < 4) {
      _focusNodes[index + 1].requestFocus();
    }
    if (_code.length == 5) {
      _verify();
    }
  }

  Future<void> _verify() async {
    final code = _code;
    if (code.length < 5 || _loading || _success) return;

    setState(() => _loading = true);
    try {
      if (widget.isChange) {
        await _auth.verifyChangePhone(
          phoneNumber: widget.phoneNumber,
          code: code,
        );
      } else {
        await _auth.verifyLinkPhone(
          phoneNumber: widget.phoneNumber,
          code: code,
        );
      }
      if (!mounted) return;
      setState(() {
        _success = true;
        _loading = false;
      });
      await Future<void>.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      _showError(error.message);
      _clearDigits();
    } on Exception catch (error) {
      _showError(error.toString());
      _clearDigits();
    } finally {
      if (mounted && !_success) setState(() => _loading = false);
    }
  }

  void _clearDigits() {
    for (final c in _controllers) {
      c.clear();
    }
    _focusNodes.first.requestFocus();
  }

  Future<void> _resend() async {
    setState(() => _resending = true);
    try {
      if (widget.isChange) {
        await _auth.sendChangePhoneOtp(
          phoneNumber: widget.phoneNumber,
        );
      } else {
        await _auth.sendLinkPhoneOtp(
          phoneNumber: widget.phoneNumber,
        );
      }
      _startTimer();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('کد جدید ارسال شد.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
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
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(context, title: 'تأیید شماره'),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const SplashBackground(),
          SafeArea(
            child: FadeTransition(
              opacity: _fade,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: AuthGlassCard(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 360),
                    child: _success
                        ? _SuccessPanel(key: const ValueKey('ok'))
                        : Column(
                            key: const ValueKey('form'),
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const _OtpStepDots(),
                              const SizedBox(height: 28),
                              Text(
                                'کد تأیید را وارد کنید',
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'کد ۵ رقمی به ${widget.phoneNumber} ارسال شد.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                      color: AppColors.textSecondary,
                                      height: 1.6,
                                    ),
                              ),
                              const SizedBox(height: 28),
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: List.generate(5, (index) {
                                    return SizedBox(
                                      width: 50,
                                      child: TextField(
                                        controller: _controllers[index],
                                        focusNode: _focusNodes[index],
                                        textAlign: TextAlign.center,
                                        keyboardType: TextInputType.number,
                                        style: const TextStyle(
                                          fontSize: 22,
                                          fontWeight: FontWeight.w700,
                                        ),
                                        inputFormatters: [
                                          FilteringTextInputFormatter.allow(
                                            RegExp(r'[0-9۰-۹٠-٩]'),
                                          ),
                                        ],
                                        decoration: InputDecoration(
                                          counterText: '',
                                          filled: true,
                                          fillColor: Colors.white,
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            borderSide: const BorderSide(
                                              color: AppColors.divider,
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            borderSide: const BorderSide(
                                              color: AppColors.primary,
                                              width: 2,
                                            ),
                                          ),
                                        ),
                                        onChanged: (v) =>
                                            _onDigitChanged(index, v),
                                      ),
                                    );
                                  }),
                                ),
                              ),
                              const SizedBox(height: 28),
                              AuthPrimaryButton(
                                label: 'تأیید شماره موبایل',
                                loading: _loading,
                                icon: Icons.check_circle_outline_rounded,
                                onPressed: _verify,
                              ),
                              const SizedBox(height: 12),
                              TextButton(
                                onPressed: _secondsLeft == 0 && !_resending
                                    ? _resend
                                    : null,
                                child: Text(
                                  _secondsLeft > 0
                                      ? 'ارسال مجدد تا $_secondsLeft ثانیه'
                                      : 'ارسال مجدد کد',
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OtpStepDots extends StatelessWidget {
  const _OtpStepDots();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _dot(1, 'شماره', done: true),
        Expanded(
          child: Container(
            height: 2,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: AppColors.primary,
          ),
        ),
        _dot(2, 'تأیید', done: true),
      ],
    );
  }

  Widget _dot(int n, String label, {required bool done}) {
    return Column(
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primary,
          ),
          child: done && n == 1
              ? const Icon(Icons.check, size: 18, color: Colors.white)
              : Text(
                  '$n',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.primaryDark,
          ),
        ),
      ],
    );
  }
}

class _SuccessPanel extends StatelessWidget {
  const _SuccessPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.12),
            ),
            child: const Icon(
              Icons.verified_rounded,
              size: 48,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'شماره تأیید شد',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'شماره موبایل با موفقیت به حساب شما متصل شد.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
          ),
        ],
      ),
    );
  }
}
