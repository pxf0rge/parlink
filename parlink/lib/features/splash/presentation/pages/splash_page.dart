import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/splash/presentation/bloc/splash_cubit.dart';
import 'package:parlink/features/splash/presentation/bloc/splash_state.dart';
import 'package:parlink/features/splash/presentation/widgets/splash_background.dart';
import 'package:parlink/features/splash/presentation/widgets/splash_brand_section.dart';
import 'package:parlink/features/splash/presentation/widgets/splash_loading_indicator.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _contentSlide;
  late final Animation<double> _loaderOpacity;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _logoOpacity = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
    );

    _contentSlide = Tween<double>(begin: 18, end: 0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.15, 0.75, curve: Curves.easeOutCubic),
      ),
    );

    _loaderOpacity = CurvedAnimation(
      parent: _animationController,
      curve: const Interval(0.45, 1.0, curve: Curves.easeOut),
    );

    _animationController.forward();
    context.read<SplashCubit>().initialize();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SplashCubit, SplashState>(
      listener: (context, state) {
        if (state is SplashCompleted) {
          Navigator.of(context).pushReplacementNamed(state.nextRoute);
        }
      },
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            const SplashBackground(),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: BlocBuilder<SplashCubit, SplashState>(
                  builder: (context, state) {
                    final showContent = state is SplashLoading ||
                        state is SplashCompleted ||
                        state is SplashFailed;

                    return Column(
                      children: [
                        const Spacer(flex: 3),
                        if (showContent)
                          SplashBrandSection(
                            logoOpacity: _logoOpacity,
                            contentSlide: _contentSlide,
                          )
                        else
                          const SizedBox(height: 220),
                        const Spacer(flex: 2),
                        if (showContent && state is! SplashFailed)
                          SplashLoadingIndicator(progress: _loaderOpacity)
                        else
                          const SizedBox(height: 72),
                        const SizedBox(height: 48),
                      ],
                    );
                  },
                ),
              ),
            ),
            BlocBuilder<SplashCubit, SplashState>(
              builder: (context, state) {
                if (state is! SplashFailed) {
                  return const SizedBox.shrink();
                }

                return Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.cloud_off_rounded,
                          size: 40,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          state.message,
                          textAlign: TextAlign.center,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: () =>
                              context.read<SplashCubit>().retry(),
                          child: const Text('تلاش مجدد'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
