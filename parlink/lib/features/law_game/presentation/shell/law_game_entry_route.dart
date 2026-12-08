import 'package:flutter/material.dart';
import 'package:parlink/features/law_game/presentation/pages/law_game_hub_page.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_feedback.dart';

/// انتقال ورود از UI رسمی پارلینک به دنیای بازی قوانین.
class LawGameEntryRoute extends PageRouteBuilder<void> {
  LawGameEntryRoute({bool reduceMotion = false})
      : super(
          transitionDuration: reduceMotion
              ? const Duration(milliseconds: 180)
              : const Duration(milliseconds: 900),
          reverseTransitionDuration: reduceMotion
              ? const Duration(milliseconds: 120)
              : const Duration(milliseconds: 420),
          pageBuilder: (context, animation, secondaryAnimation) {
            return const LawGameHubPage();
          },
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            if (MediaQuery.disableAnimationsOf(context) || reduceMotion) {
              return FadeTransition(opacity: animation, child: child);
            }
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOutCubic,
            );
            final scale = Tween<double>(begin: 1.18, end: 1).animate(curved);
            final fade = Tween<double>(begin: 0, end: 1).animate(
              CurvedAnimation(
                parent: animation,
                curve: const Interval(0.15, 1, curve: Curves.easeOut),
              ),
            );

            return AnimatedBuilder(
              animation: animation,
              builder: (context, _) {
                final t = curved.value;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    IgnorePointer(
                      child: CustomPaint(
                        painter: _PortalPainter(progress: t),
                      ),
                    ),
                    FadeTransition(
                      opacity: fade,
                      child: ScaleTransition(
                        scale: scale,
                        child: child,
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );

  static Future<void> open(BuildContext context) {
    LawGameFeedback.portal();
    final reduce = MediaQuery.disableAnimationsOf(context);
    return Navigator.of(context, rootNavigator: true).push(
      LawGameEntryRoute(reduceMotion: reduce),
    );
  }
}

class _PortalPainter extends CustomPainter {
  _PortalPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.42);
    final maxRadius = size.longestSide * 1.15;
    final radius = maxRadius * progress.clamp(0.0, 1.0);

    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          LawGameColors.accent.withValues(alpha: 0.95),
          LawGameColors.voidMid.withValues(alpha: 0.92),
          LawGameColors.voidDeep,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawCircle(center, radius, paint);

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = LawGameColors.gold.withValues(alpha: (1 - progress) * 0.8);
    canvas.drawCircle(center, radius * 0.72, ring);
  }

  @override
  bool shouldRepaint(covariant _PortalPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}
