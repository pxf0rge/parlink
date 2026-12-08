import 'package:flutter/material.dart';
import 'package:parlink/core/constants/app_assets.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/brand_logo.dart';
import 'package:parlink/core/widgets/feature_image.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/onboarding/data/models/onboarding_page_model.dart';
import 'package:parlink/features/onboarding/presentation/widgets/onboarding_image_card.dart';

String onboardingIconAsset(String key) => switch (key) {
      'chat' => AppAssets.iconChat,
      'people' => AppAssets.iconPeople,
      'book' => AppAssets.iconBook,
      'meeting' => AppAssets.iconMeeting,
      'my_rep' => AppAssets.iconMyRep,
      'create_suggestion' => AppAssets.iconCreateSuggestion,
      'poll' => AppAssets.iconPoll,
      'award' => AppAssets.iconAward,
      'participate' => AppAssets.iconParticipate,
      _ => AppAssets.iconChat,
    };

class OnboardingSlide extends StatefulWidget {
  const OnboardingSlide({
    required this.page,
    required this.pageIndex,
    super.key,
  });

  final OnboardingPageModel page;
  final int pageIndex;

  @override
  State<OnboardingSlide> createState() => _OnboardingSlideState();
}

class _OnboardingSlideState extends State<OnboardingSlide>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _imageOpacity;
  late final Animation<Offset> _imageOffset;
  late final Animation<double> _titleOpacity;
  late final Animation<Offset> _titleOffset;
  late final Animation<double> _bodyOpacity;
  late final Animation<Offset> _bodyOffset;
  late final Animation<double> _chipsOpacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _imageOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.4, curve: Curves.easeOut),
    );
    _imageOffset = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.45, curve: Curves.easeOutCubic),
      ),
    );

    _titleOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.2, 0.55, curve: Curves.easeOut),
    );
    _titleOffset = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.2, 0.58, curve: Curves.easeOutCubic),
      ),
    );

    _bodyOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.35, 0.75, curve: Curves.easeOut),
    );
    _bodyOffset = Tween<Offset>(
      begin: const Offset(0, 0.16),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.35, 0.8, curve: Curves.easeOutCubic),
      ),
    );

    _chipsOpacity = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.5, 1, curve: Curves.easeOut),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final page = widget.page;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Column(
            children: [
              FadeTransition(
                opacity: _imageOpacity,
                child: SlideTransition(
                  position: _imageOffset,
                  child: OnboardingImageCard(
                    imagePath: page.pageImg,
                    pageIndex: widget.pageIndex,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              FadeTransition(
                opacity: _titleOpacity,
                child: SlideTransition(
                  position: _titleOffset,
                  child: Text(
                    page.pageTitle,
                    textAlign: TextAlign.center,
                    style: textTheme.headlineSmall?.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w800,
                      fontSize: 24,
                      height: 1.35,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              FadeTransition(
                opacity: _bodyOpacity,
                child: SlideTransition(
                  position: _bodyOffset,
                  child: Text(
                    page.pageText,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.65,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              FadeTransition(
                opacity: _chipsOpacity,
                child: page.badge != null
                    ? _BadgeCard(badge: page.badge!)
                    : _FeatureRow(features: page.features),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.features});

  final List<OnboardingFeatureModel> features;

  @override
  Widget build(BuildContext context) {
    if (features.isEmpty) return const SizedBox.shrink();
    return Row(
      children: [
        for (var i = 0; i < features.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: _FeatureChip(feature: features[i])),
        ],
      ],
    );
  }
}

class _FeatureChip extends StatelessWidget {
  const _FeatureChip({required this.feature});

  final OnboardingFeatureModel feature;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
      radius: 16,
      child: Column(
        children: [
          FeatureImage(
            asset: onboardingIconAsset(feature.iconKey),
            size: 36,
          ),
          const SizedBox(height: 8),
          Text(
            feature.label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                  fontSize: 11.5,
                ),
          ),
        ],
      ),
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({required this.badge});

  final OnboardingBadgeModel badge;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      radius: 18,
      child: Row(
        children: [
          FeatureImage(
            asset: onboardingIconAsset(badge.iconKey),
            size: 44,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  badge.title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  badge.subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// هدر آنبوردینگ: رد کردن + لوگو
class OnboardingTopBar extends StatelessWidget {
  const OnboardingTopBar({
    required this.showSkip,
    required this.onSkip,
    super.key,
  });

  final bool showSkip;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
      child: Row(
        children: [
          if (showSkip)
            Semantics(
              identifier: 'onboarding.button.skip',
              button: true,
              label: 'رد کردن',
              child: TextButton(
                onPressed: onSkip,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textMuted,
                ),
                child: const Text(
                  'رد کردن',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            )
          else
            const SizedBox(width: 72),
          const Spacer(),
          const BrandLogo.light(height: 34),
          const SizedBox(width: 8),
          Text(
            'پارلینک',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}
