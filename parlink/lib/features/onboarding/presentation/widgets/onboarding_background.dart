import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';

/// پس‌زمینهٔ ساده و روشن مطابق موکاپ آنبوردینگ.
class OnboardingBackground extends StatelessWidget {
  const OnboardingBackground({
    required this.pageIndex,
    super.key,
  });

  final int pageIndex;

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.pageAccent(pageIndex);
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.surface),
        Positioned(
          top: -80,
          right: -60,
          child: _SoftOrb(
            size: 220,
            color: accent.withValues(alpha: 0.08),
          ),
        ),
        Positioned(
          bottom: 120,
          left: -70,
          child: _SoftOrb(
            size: 180,
            color: AppColors.primary.withValues(alpha: 0.06),
          ),
        ),
      ],
    );
  }
}

class _SoftOrb extends StatelessWidget {
  const _SoftOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}
