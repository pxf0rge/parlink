import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/auth/data/auth_repository.dart';
import 'package:parlink/features/auth/presentation/widgets/auth_widgets.dart';
import 'package:parlink/features/profile/presentation/pages/link_phone_otp_page.dart';
import 'package:parlink/features/splash/presentation/widgets/splash_background.dart';

/// Step 1: collect phone number for linking or changing on an authenticated account.
class LinkPhonePage extends StatefulWidget {
  const LinkPhonePage({super.key, this.isChange = false});

  final bool isChange;

  @override
  State<LinkPhonePage> createState() => _LinkPhonePageState();
}

class _LinkPhonePageState extends State<LinkPhonePage>
    with SingleTickerProviderStateMixin {
  final _auth = AuthRepository();
  final _phoneController = TextEditingController();
  final _focusNode = FocusNode();
  bool _loading = false;
  late final AnimationController _anim;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _fade = CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutCubic));
    _anim.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _anim.dispose();
    _phoneController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    final phone = _phoneController.text.trim();
    if (phone.length < 11) {
      _showError('شماره موبایل را به‌صورت ۱۱ رقمی وارد کنید.');
      return;
    }

    setState(() => _loading = true);
    try {
      if (widget.isChange) {
        await _auth.sendChangePhoneOtp(phoneNumber: phone);
      } else {
        await _auth.sendLinkPhoneOtp(phoneNumber: phone);
      }
      if (!mounted) return;
      final linked = await Navigator.of(context).push<bool>(
        PageRouteBuilder<bool>(
          pageBuilder: (_, animation, secondaryAnimation) => LinkPhoneOtpPage(
            phoneNumber: phone,
            isChange: widget.isChange,
          ),
          transitionsBuilder: (_, animation, secondaryAnimation, child) {
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0.04, 0),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(parent: animation, curve: Curves.easeOutCubic),
                ),
                child: child,
              ),
            );
          },
        ),
      );
      if (linked == true && mounted) {
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (error) {
      _showError(error.message);
    } on Exception catch (error) {
      _showError(error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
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
      appBar: parlinkAppBar(
        context,
        title: widget.isChange ? 'تغییر شماره موبایل' : 'ثبت شماره موبایل',
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const SplashBackground(),
          SafeArea(
            child: FadeTransition(
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                  child: AuthGlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const _StepDots(activeIndex: 0),
                        const SizedBox(height: 28),
                        Center(
                          child: Container(
                            width: 88,
                            height: 88,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  AppColors.primaryLight.withValues(alpha: 0.35),
                                  AppColors.primary.withValues(alpha: 0.18),
                                  AppColors.secondary.withValues(alpha: 0.12),
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(alpha: 0.18),
                                  blurRadius: 24,
                                  offset: const Offset(0, 10),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.smartphone_rounded,
                              size: 40,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Text(
                          widget.isChange
                              ? 'شماره موبایل جدید خود را وارد کنید'
                              : 'شماره موبایل خود را وارد کنید',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'کد تأیید به این شماره ارسال می‌شود و پس از تأیید، به حساب شما متصل خواهد شد.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: AppColors.textSecondary,
                                height: 1.65,
                              ),
                        ),
                        const SizedBox(height: 28),
                        TextField(
                          controller: _phoneController,
                          focusNode: _focusNode,
                          keyboardType: TextInputType.phone,
                          textDirection: TextDirection.ltr,
                          textAlign: TextAlign.center,
                          maxLength: 11,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: '09xxxxxxxxx',
                            hintStyle: TextStyle(
                              color: AppColors.textMuted.withValues(alpha: 0.7),
                              fontWeight: FontWeight.w500,
                              letterSpacing: 1,
                            ),
                            prefixIcon: const Icon(
                              Icons.phone_iphone_rounded,
                              color: AppColors.primary,
                            ),
                            filled: true,
                            fillColor: AppColors.background,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide: const BorderSide(
                                color: AppColors.primary,
                                width: 2,
                              ),
                            ),
                          ),
                          onSubmitted: (_) => _sendOtp(),
                        ),
                        const SizedBox(height: 24),
                        AuthPrimaryButton(
                          label: 'ارسال کد تأیید',
                          loading: _loading,
                          icon: Icons.send_rounded,
                          onPressed: _sendOtp,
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

class _StepDots extends StatelessWidget {
  const _StepDots({required this.activeIndex});

  final int activeIndex;

  @override
  Widget build(BuildContext context) {
    const labels = ['شماره', 'تأیید'];
    return Row(
      children: List.generate(labels.length * 2 - 1, (i) {
        if (i.isOdd) {
          return Expanded(
            child: Container(
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: activeIndex >= (i + 1) ~/ 2
                    ? AppColors.primary
                    : AppColors.divider,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
          );
        }
        final step = i ~/ 2;
        final active = step <= activeIndex;
        return Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 280),
              width: 32,
              height: 32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? AppColors.primary : Colors.white,
                border: Border.all(
                  color: active ? AppColors.primary : AppColors.divider,
                  width: 2,
                ),
              ),
              child: Text(
                '${step + 1}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: active ? Colors.white : AppColors.textMuted,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              labels[step],
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: active ? AppColors.primaryDark : AppColors.textMuted,
              ),
            ),
          ],
        );
      }),
    );
  }
}
