import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/constants/app_assets.dart';
import 'package:parlink_representatives_web/core/prefs/app_prefs.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/widgets/brand_logo.dart';

class _Slide {
  const _Slide({
    required this.title,
    required this.subtitle,
    required this.image,
  });

  final String title;
  final String subtitle;
  final String image;
}

const _slides = <_Slide>[
  _Slide(
    title: 'پارلینک نمایندگان',
    subtitle: 'ارتباط مستقیم‌تر با مردم، تصمیم‌گیری آگاهانه‌تر',
    image: AppAssets.onboardingStep1,
  ),
  _Slide(
    title: 'صدای مردم را بشنوید',
    subtitle:
        'پیشنهادها، درخواست‌ها و دیدگاه‌های شهروندان را در یک محیط یکپارچه دنبال کنید.',
    image: AppAssets.onboardingStep2,
  ),
  _Slide(
    title: 'حوزه انتخابیه خود را بهتر مدیریت کنید',
    subtitle:
        'اطلاعات شهروندان، مسائل حوزه انتخابیه و درخواست‌های مردمی را یکجا مشاهده کنید.',
    image: AppAssets.onboardingStep3,
  ),
  _Slide(
    title: 'فعالیت‌های خود را شفاف‌تر دنبال کنید',
    subtitle: 'وضعیت فعالیت‌ها، وعده‌ها، جلسات و عملکرد خود را مشاهده و مدیریت کنید.',
    image: AppAssets.onboardingStep4,
  ),
  _Slide(
    title: 'با مردم در ارتباط باشید',
    subtitle: 'پارلینک، پل ارتباطی شما با شهروندان.',
    image: AppAssets.onboardingStep5,
  ),
];

const _persianDigits = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];

String _toPersianNumber(int value) => value.toString().split('').map((digit) {
      final index = int.tryParse(digit);
      return index == null ? digit : _persianDigits[index];
    }).join();

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  int _currentIndex = 0;
  int _slideDirection = 1;

  void _goToPage(int index) {
    if (index < 0 || index >= _slides.length || index == _currentIndex) return;
    setState(() {
      _slideDirection = index > _currentIndex ? -1 : 1;
      _currentIndex = index;
    });
  }

  Future<void> _finish() async {
    await AppPrefs.markOnboardingCompleted();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed('/login');
  }

  void _goNext() {
    if (_currentIndex >= _slides.length - 1) {
      _finish();
      return;
    }
    _goToPage(_currentIndex + 1);
  }

  void _goBack() => _goToPage(_currentIndex - 1);

  void _skip() => _finish();

  void _handleDrag(DragEndDetails details) {
    final velocity = details.primaryVelocity;
    if (velocity == null) return;
    if (velocity > 280) {
      _goNext();
    } else if (velocity < -280) {
      _goBack();
    }
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_currentIndex];

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          _OnboardingBackground(pageIndex: _currentIndex),
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 8),
                const BrandLogo.dark(height: 40),
                const SizedBox(height: 4),
                Expanded(
                  child: GestureDetector(
                    onHorizontalDragEnd: _handleDrag,
                    behavior: HitTestBehavior.translucent,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 520),
                      reverseDuration: const Duration(milliseconds: 360),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) {
                        final curved = CurvedAnimation(
                          parent: animation,
                          curve: Curves.easeOutCubic,
                          reverseCurve: Curves.easeInCubic,
                        );
                        return FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: Offset(_slideDirection * 0.22, 0.02),
                              end: Offset.zero,
                            ).animate(curved),
                            child: child,
                          ),
                        );
                      },
                      layoutBuilder: (currentChild, previousChildren) {
                        return Stack(
                          fit: StackFit.expand,
                          alignment: Alignment.topCenter,
                          children: [
                            ...previousChildren,
                            ?currentChild,
                          ],
                        );
                      },
                      child: _OnboardingSlide(
                        key: ValueKey(_currentIndex),
                        title: slide.title,
                        subtitle: slide.subtitle,
                        image: slide.image,
                      ),
                    ),
                  ),
                ),
                _OnboardingBottomBar(
                  pageCount: _slides.length,
                  currentIndex: _currentIndex,
                  isLastPage: _currentIndex == _slides.length - 1,
                  showBack: _currentIndex > 0,
                  onBack: _goBack,
                  onNext: _goNext,
                  onSkip: _skip,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingBottomBar extends StatelessWidget {
  const _OnboardingBottomBar({
    required this.pageCount,
    required this.currentIndex,
    required this.isLastPage,
    required this.showBack,
    required this.onBack,
    required this.onNext,
    required this.onSkip,
  });

  final int pageCount;
  final int currentIndex;
  final bool isLastPage;
  final bool showBack;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(pageCount, (index) {
              final isActive = index == currentIndex;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: isActive ? 28 : 8,
                height: 8,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: isActive
                      ? AppColors.primary
                      : AppColors.primary.withValues(alpha: 0.15),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          Text(
            '${_toPersianNumber(currentIndex + 1)} از ${_toPersianNumber(pageCount)}',
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              if (showBack)
                _CircleIconButton(
                  icon: Icons.arrow_forward_rounded,
                  onPressed: onBack,
                )
              else if (!isLastPage)
                TextButton(
                  onPressed: onSkip,
                  child: Text(
                    'رد کردن',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                  ),
                )
              else
                const SizedBox(width: 48),
              const Spacer(),
              _PrimaryButton(
                label: isLastPage ? 'شروع کنید' : 'ادامه',
                isLastPage: isLastPage,
                onPressed: onNext,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.label,
    required this.isLastPage,
    required this.onPressed,
  });

  final String label;
  final bool isLastPage;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.2),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(999),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: AppColors.primaryDark,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isLastPage ? 28 : 24,
                vertical: 14,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    isLastPage ? Icons.check_rounded : Icons.arrow_back_rounded,
                    color: Colors.white,
                    size: 20,
                    textDirection: TextDirection.ltr,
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

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: Ink(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surface,
            border: Border.all(color: AppColors.divider),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(icon, color: AppColors.primary, size: 22),
        ),
      ),
    );
  }
}

class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({
    required this.title,
    required this.subtitle,
    required this.image,
    super.key,
  });

  final String title;
  final String subtitle;
  final String image;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Expanded(
            flex: 11,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420, maxHeight: 340),
                child: Image.asset(
                  image,
                  fit: BoxFit.contain,
                  alignment: Alignment.center,
                  filterQuality: FilterQuality.high,
                  errorBuilder: (context, error, stackTrace) => const Center(
                    child: Icon(
                      Icons.image_outlined,
                      size: 64,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.primaryDark,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: AppColors.textSecondary,
              height: 1.7,
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _OnboardingBackground extends StatelessWidget {
  const _OnboardingBackground({required this.pageIndex});

  final int pageIndex;

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.pageAccent(pageIndex);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white,
            AppColors.background,
            Color.lerp(AppColors.backgroundAccent, accent, 0.18)!,
          ],
        ),
      ),
    );
  }
}
