import 'package:flutter/material.dart';
import 'package:parlink/features/onboarding/data/models/onboarding_page_model.dart';
import 'package:parlink/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:parlink/features/onboarding/presentation/widgets/onboarding_background.dart';
import 'package:parlink/features/onboarding/presentation/widgets/onboarding_bottom_bar.dart';
import 'package:parlink/features/onboarding/presentation/widgets/onboarding_slide.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  late Future<List<OnboardingPageModel>> _pagesFuture;

  int _currentIndex = 0;
  int _slideDirection = 1;
  List<OnboardingPageModel> _pages = const [];

  @override
  void initState() {
    super.initState();
    _pagesFuture = OnboardingRepository.loadPages();
  }

  void _goToPage(int index) {
    if (index < 0 || index >= _pages.length || index == _currentIndex) {
      return;
    }

    setState(() {
      _slideDirection = index > _currentIndex ? -1 : 1;
      _currentIndex = index;
    });
  }

  Future<void> _goToNextPage() async {
    if (_currentIndex >= _pages.length - 1) {
      await OnboardingRepository.markOnboardingCompleted();
      if (!mounted) {
        return;
      }
      Navigator.of(context).pushReplacementNamed('/login');
      return;
    }

    _goToPage(_currentIndex + 1);
  }

  void _goToPreviousPage() {
    _goToPage(_currentIndex - 1);
  }

  Future<void> _skipOnboarding() async {
    await OnboardingRepository.markOnboardingCompleted();
    if (!mounted) {
      return;
    }
    Navigator.of(context).pushReplacementNamed('/login');
  }

  void _handleHorizontalDrag(DragEndDetails details) {
    final velocity = details.primaryVelocity;
    if (velocity == null) {
      return;
    }

    // RTL: swipe right (positive) → next
    if (velocity > 280) {
      _goToNextPage();
    } else if (velocity < -280) {
      _goToPreviousPage();
    }
  }

  Widget _buildSlideTransition(Widget child, Animation<double> animation) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );

    final slideIn = Tween<Offset>(
      begin: Offset(_slideDirection * 0.18, 0.02),
      end: Offset.zero,
    ).animate(curved);

    final fade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: animation,
        curve: const Interval(0.08, 1, curve: Curves.easeOut),
      ),
    );

    final scale = Tween<double>(begin: 0.97, end: 1).animate(curved);

    return FadeTransition(
      opacity: fade,
      child: SlideTransition(
        position: slideIn,
        child: ScaleTransition(scale: scale, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<List<OnboardingPageModel>>(
        future: _pagesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'بارگذاری آنبوردینگ با خطا مواجه شد.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            );
          }

          _pages = snapshot.data!;
          final isLast = _currentIndex >= _pages.length - 1;

          return Stack(
            fit: StackFit.expand,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 420),
                child: OnboardingBackground(
                  key: ValueKey('bg_$_currentIndex'),
                  pageIndex: _currentIndex,
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    OnboardingTopBar(
                      showSkip: !isLast,
                      onSkip: _skipOnboarding,
                    ),
                    Expanded(
                      child: GestureDetector(
                        onHorizontalDragEnd: _handleHorizontalDrag,
                        behavior: HitTestBehavior.translucent,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 480),
                          reverseDuration: const Duration(milliseconds: 340),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: _buildSlideTransition,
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
                          child: OnboardingSlide(
                            key: ValueKey('slide_$_currentIndex'),
                            page: _pages[_currentIndex],
                            pageIndex: _currentIndex,
                          ),
                        ),
                      ),
                    ),
                    OnboardingBottomBar(
                      pageCount: _pages.length,
                      currentIndex: _currentIndex,
                      buttonText: _pages[_currentIndex].btnText,
                      showBack: _currentIndex > 0,
                      onBack: _goToPreviousPage,
                      onNext: _goToNextPage,
                      onSkip: _skipOnboarding,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
