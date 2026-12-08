import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink_representatives_web/core/api/rep_auth_api.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/utils/persian_digits.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';

/// تأیید OTP برای تغییر شماره تماس.
class ChangePhoneOtpPage extends StatefulWidget {
  const ChangePhoneOtpPage({super.key, required this.phoneNumber});

  final String phoneNumber;

  @override
  State<ChangePhoneOtpPage> createState() => _ChangePhoneOtpPageState();
}

class _ChangePhoneOtpPageState extends State<ChangePhoneOtpPage> {
  static const _demoOtp = '12345';

  final _controllers = List.generate(5, (_) => TextEditingController());
  final _focusNodes = List.generate(5, (_) => FocusNode());
  bool _loading = false;
  int _secondsLeft = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNodes.first.requestFocus();
    });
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
      if (!mounted) return;
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() => _secondsLeft = 0);
      } else {
        setState(() => _secondsLeft -= 1);
      }
    });
  }

  void _onDigitChanged(int index, String value) {
    final digits = toEnglishDigits(value).replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) {
      if (_controllers[index].text.isNotEmpty) {
        _controllers[index].clear();
      }
      if (index > 0) {
        _focusNodes[index - 1].requestFocus();
      }
      setState(() {});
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
      setState(() {});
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
    setState(() {});
    if (_code.length == 5) _verify();
  }

  Future<void> _verify() async {
    if (_code.length < 5 || _loading) return;
    setState(() => _loading = true);

    var ok = false;
    if (MockStore.remoteEnabled) {
      ok = await RepAuthApi.verifyChangePhone(
        phone: widget.phoneNumber,
        code: _code,
      );
    } else {
      ok = _code == _demoOtp;
      if (ok) {
        final rep = MockStore.instance.representative;
        MockStore.instance.updateRepresentative(
          rep.copyWith(phone: widget.phoneNumber),
        );
      }
    }

    if (!mounted) return;
    if (!ok) {
      setState(() => _loading = false);
      for (final c in _controllers) {
        c.clear();
      }
      _focusNodes.first.requestFocus();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('کد تأیید نادرست است.')),
      );
      return;
    }

    if (MockStore.remoteEnabled) {
      final rep = MockStore.instance.representative;
      MockStore.instance.updateRepresentative(
        rep.copyWith(phone: widget.phoneNumber),
      );
    }

    Navigator.of(context).pop(true);
  }

  Future<void> _resend() async {
    if (_secondsLeft > 0) return;
    if (MockStore.remoteEnabled) {
      await RepAuthApi.sendChangePhoneOtp(widget.phoneNumber);
    }
    _startTimer();
    for (final c in _controllers) {
      c.clear();
    }
    _focusNodes.first.requestFocus();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('کد جدید ارسال شد.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('کد تأیید'),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  const TextSpan(text: 'کد ارسال‌شده به '),
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        toPersianDigits(widget.phoneNumber),
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                  ),
                  const TextSpan(text: ' را وارد کنید'),
                ],
              ),
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 24),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(5, (index) {
                  return SizedBox(
                    width: 52,
                    child: TextField(
                      controller: _controllers[index],
                      focusNode: _focusNodes[index],
                      textAlign: TextAlign.center,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r'[0-9۰-۹٠-٩]'),
                        ),
                      ],
                      style: textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: AppColors.surface,
                        contentPadding: const EdgeInsets.symmetric(vertical: 14),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                      ),
                      onChanged: (v) => _onDigitChanged(index, v),
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 20),
            if (_secondsLeft > 0)
              Text(
                'ارسال مجدد تا ${toPersianNumber(_secondsLeft)} ثانیه',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                ),
              )
            else
              TextButton(
                onPressed: _resend,
                child: const Text('ارسال مجدد کد'),
              ),
            const Spacer(),
            FilledButton(
              onPressed: _loading || _code.length < 5 ? null : _verify,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'تأیید و تغییر شماره',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
