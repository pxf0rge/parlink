import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/sharaf/domain/entities/sharaf_role.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_auth_cubit.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_home_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_onboarding_screen.dart';

class SharafOtpScreen extends StatefulWidget {
  final String selectedRoleId;

  const SharafOtpScreen({
    super.key,
    required this.selectedRoleId,
  });

  @override
  State<SharafOtpScreen> createState() => _SharafOtpScreenState();
}

class _SharafOtpScreenState extends State<SharafOtpScreen> {
  final _phoneController = TextEditingController();
  final _codeController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _isCodeSent = false;
  int _timerSeconds = 60;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _phoneController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() {
      _timerSeconds = 60;
      _isCodeSent = true;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timerSeconds > 0) {
        setState(() {
          _timerSeconds--;
        });
      } else {
        timer.cancel();
      }
    });
  }

  void _handleSendOtp() {
    if (_formKey.currentState?.validate() != true) return;
    final phone = _phoneController.text.trim();
    context.read<SharafAuthCubit>().sendOtp(phone, roleId: widget.selectedRoleId);
    _startTimer();
  }

  void _handleVerifyOtp() {
    final code = _codeController.text.trim();
    if (code.length < 4) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لطفاً کد تایید ۵ رقمی را کامل وارد نمایید.')),
      );
      return;
    }
    final phone = _phoneController.text.trim();
    context.read<SharafAuthCubit>().verifyOtp(phone, code, roleId: widget.selectedRoleId);
  }

  @override
  Widget build(BuildContext context) {
    final role = SharafRole.findById(widget.selectedRoleId);

    return BlocConsumer<SharafAuthCubit, SharafAuthState>(
      listener: (context, state) {
        if (state is SharafAuthError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppColors.error,
            ),
          );
        } else if (state is SharafAuthNeedsOnboarding) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => SharafOnboardingScreen(
                phone: state.phone,
                selectedRoleId: state.selectedRoleId,
              ),
            ),
          );
        } else if (state is SharafAuthenticated) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => const SharafHomeScreen()),
            (route) => false,
          );
        }
      },
      builder: (context, state) {
        final isLoading = state is SharafAuthLoading;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            title: const Text(
              'احراز هویت شبکه فرهیختگان',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            centerTitle: true,
            elevation: 0,
            backgroundColor: Colors.transparent,
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Role Badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: role.accentColor.withAlpha(20),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: role.accentColor.withAlpha(60)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(role.icon, size: 18, color: role.accentColor),
                          const SizedBox(width: 8),
                          Text(
                            'جایگاه انتخابی: ${role.titleFa}',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: role.accentColor,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      'ورود با شماره تلفن همراه',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'کد یکبار مصرف امنیتی جهت تایید هویت و اتصال به دبیرخانه مجلس برای شما پیامک خواهد شد.',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        height: 1.6,
                        color: AppColors.textSecondary,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Phone Number Field
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      textDirection: TextDirection.ltr,
                      textAlign: TextAlign.left,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(11),
                      ],
                      decoration: InputDecoration(
                        labelText: 'شماره همراه (مثال: ۰۹۱۲۳۴۵۶۷۸۹)',
                        prefixIcon: const Icon(Iconsax.mobile_copy, color: AppColors.primaryDark),
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: AppColors.border.withAlpha(160)),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: AppColors.border.withAlpha(160)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: AppColors.primaryDark, width: 2),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'شماره همراه الزامی است';
                        }
                        if (!value.startsWith('09') || value.length != 11) {
                          return 'شماره همراه باید ۱۱ رقم بوده و با ۰۹ آغاز شود';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 16),

                    if (!_isCodeSent)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isLoading ? null : _handleSendOtp,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryDark,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Text(
                                  'دریافت کد تایید پیامکی',
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                        ),
                      ),

                    if (_isCodeSent) ...[
                      const SizedBox(height: 12),
                      // OTP Code Field
                      TextFormField(
                        controller: _codeController,
                        keyboardType: TextInputType.number,
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          letterSpacing: 10,
                          fontWeight: FontWeight.w800,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(5),
                        ],
                        decoration: InputDecoration(
                          hintText: '• • • • •',
                          labelText: 'کد تایید ۵ رقمی دریافتی',
                          prefixIcon: const Icon(Iconsax.key_copy, color: AppColors.primaryDark),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Countdown & Resend
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (_timerSeconds > 0)
                            Text(
                              'ارسال مجدد کد پس از: $_timerSeconds ثانیه',
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            )
                          else
                            TextButton.icon(
                              onPressed: isLoading ? null : _handleSendOtp,
                              icon: const Icon(Iconsax.refresh_copy, size: 16),
                              label: const Text(
                                'ارسال مجدد پیامک',
                                style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12),
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 20),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isLoading ? null : _handleVerifyOtp,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryDark,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                )
                              : const Text(
                                  'تایید نهایی و ورود به سامانه',
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
