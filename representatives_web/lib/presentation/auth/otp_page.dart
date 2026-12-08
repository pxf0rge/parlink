import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink_representatives_web/core/api/rep_auth_api.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/utils/persian_digits.dart';
import 'package:parlink_representatives_web/domain/session_role.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';
import 'package:parlink_representatives_web/presentation/auth/widgets.dart';

/// تأیید با کد یکبار مصرف (پس از ورود با نام کاربری / رمز).
class OtpPage extends StatefulWidget {
  const OtpPage({
    super.key,
    required this.phoneNumber,
    this.phoneHint,
    this.username,
    this.passwordLogin = false,
  });

  final String phoneNumber;
  final String? phoneHint;
  final String? username;
  final bool passwordLogin;

  @override
  State<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends State<OtpPage> {
  static const _expectedOtp = '12345';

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

  String get _displayPhone {
    final hint = widget.phoneHint?.trim();
    if (hint != null && hint.isNotEmpty) return hint;
    return widget.phoneNumber;
  }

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
    if (value.length > 1) {
      _controllers[index].text = value.substring(value.length - 1);
    }
    if (value.isNotEmpty && index < 4) {
      _focusNodes[index + 1].requestFocus();
    }
    if (_code.length == 5) {
      _verify();
    }
  }

  Future<void> _verify() async {
    if (_code.length < 5 || _loading) return;
    setState(() => _loading = true);

    SessionRole? role;
    String? fullName;
    String? avatarUrl;
    String? electoralDistrict;
    String? representationPeriod;
    String? province;
    String? cityName;
    String? supervisorFullName;
    String? email;
    String? bio;
    int? cityId;
    var phone = widget.phoneNumber;

    if (MockStore.remoteEnabled) {
      final remote = widget.passwordLogin && (widget.username?.isNotEmpty ?? false)
          ? await RepAuthApi.verifyPasswordOtp(
              username: widget.username!,
              phone: widget.phoneNumber,
              code: _code,
            )
          : await RepAuthApi.loginWithOtp(
              phone: widget.phoneNumber,
              code: _code,
            );
      if (remote != null) {
        role = SessionRole.fromApi(remote.role);
        fullName = remote.fullName;
        phone = remote.phone;
        avatarUrl = remote.avatarUrl;
        electoralDistrict = remote.electoralDistrict;
        representationPeriod = remote.representationPeriod;
        province = remote.province;
        cityName = remote.cityName;
        supervisorFullName = remote.supervisorFullName;
        email = remote.email;
        bio = remote.bio;
        cityId = remote.cityId;
      } else if (_code == _expectedOtp) {
        role = MockStore.demoRoleForPhone(widget.phoneNumber);
      }
    } else if (_code == _expectedOtp) {
      role = MockStore.demoRoleForPhone(widget.phoneNumber);
    }

    if (!mounted) return;

    if (role == null) {
      setState(() => _loading = false);
      for (final c in _controllers) {
        c.clear();
      }
      _focusNodes.first.requestFocus();
      showToastMessage(
        context,
        'کد نادرست است یا حساب نماینده/مسئول دفتر یافت نشد.',
      );
      return;
    }

    MockStore.instance.signIn(
      role: role,
      phone: phone,
      fullName: fullName,
      avatarUrl: avatarUrl,
      electoralDistrict: electoralDistrict,
      representationPeriod: representationPeriod,
      province: province,
      cityName: cityName,
      supervisorFullName: supervisorFullName,
      email: email,
      bio: bio,
      cityId: cityId,
    );
    Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
  }

  Future<void> _resend() async {
    setState(() => _resending = true);

    if (MockStore.remoteEnabled &&
        widget.passwordLogin &&
        (widget.username?.isNotEmpty ?? false)) {
      // OTP دوباره فقط با مسیر رمز قابل درخواست است؛ کاربر باید از صفحه ورود دوباره بیاید.
      // برای سادگی همان کد ثابت باقی می‌ماند و فقط تایمر ریست می‌شود.
    }

    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    setState(() => _resending = false);
    _startTimer();
    for (final c in _controllers) {
      c.clear();
    }
    _focusNodes.first.requestFocus();
    showToastMessage(context, 'کد جدید ارسال شد. (فعلاً ۱۲۳۴۵)');
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        title: const Text('کد تأیید'),
      ),
      body: AuthBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            child: AuthGlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'کد تأیید را وارد کنید',
                    style: textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text.rich(
                    TextSpan(
                      children: [
                        const TextSpan(text: 'کد ۵ رقمی به '),
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Directionality(
                            textDirection: TextDirection.ltr,
                            child: Text(
                              toPersianDigits(_displayPhone),
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ),
                        ),
                        const TextSpan(text: ' ارسال شد.'),
                      ],
                    ),
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Row(
                      children: List.generate(5, (index) {
                        return Expanded(
                          child: Padding(
                            padding: EdgeInsetsDirectional.only(
                              start: index == 0 ? 0 : 6,
                              end: index == 4 ? 0 : 6,
                            ),
                            child: SizedBox(
                              height: 80,
                              child: TextField(
                                controller: _controllers[index],
                                focusNode: _focusNodes[index],
                                textAlign: TextAlign.center,
                                textAlignVertical: TextAlignVertical.center,
                                keyboardType: TextInputType.number,
                                maxLength: 1,
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700,
                                  height: 1,
                                ),
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: const InputDecoration(
                                  counterText: '',
                                  isDense: false,
                                  filled: true,
                                  fillColor: AppColors.background,
                                  // تم سراسری padding افقی ۱۶ دارد؛ در باکس OTP
                                  // رقم زیر بوردر می‌افتد — اینجا صفر می‌کنیم.
                                  contentPadding: EdgeInsets.symmetric(
                                    vertical: 22,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.all(
                                      Radius.circular(16),
                                    ),
                                    borderSide: BorderSide(
                                      color: AppColors.border,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.all(
                                      Radius.circular(16),
                                    ),
                                    borderSide: BorderSide(
                                      color: AppColors.border,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.all(
                                      Radius.circular(16),
                                    ),
                                    borderSide: BorderSide(
                                      color: AppColors.primaryDark,
                                      width: 2,
                                    ),
                                  ),
                                ),
                                onChanged: (v) => _onDigitChanged(index, v),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(height: 28),
                  AuthPrimaryButton(
                    label: 'تأیید و ورود',
                    loading: _loading,
                    onPressed: _loading ? null : _verify,
                  ),
                  const SizedBox(height: 14),
                  TextButton(
                    onPressed:
                        _secondsLeft == 0 && !_resending ? _resend : null,
                    child: Text(
                      _resending
                          ? 'در حال ارسال…'
                          : _secondsLeft > 0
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
    );
  }
}
