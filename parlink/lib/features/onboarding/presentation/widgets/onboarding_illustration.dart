import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';

/// Fallback illustration when onboarding image asset is unavailable.
class OnboardingIllustration extends StatelessWidget {
  const OnboardingIllustration({
    required this.pageIndex,
    super.key,
  });

  final int pageIndex;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _OnboardingIllustrationPainter(pageIndex: pageIndex),
      child: const SizedBox.expand(),
    );
  }
}

class _OnboardingIllustrationPainter extends CustomPainter {
  _OnboardingIllustrationPainter({required this.pageIndex});

  final int pageIndex;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    switch (pageIndex % 6) {
      case 0:
        _drawWelcome(canvas, size, center);
      case 1:
        _drawParliament(canvas, size, center);
      case 2:
        _drawFeed(canvas, size, center);
      case 3:
        _drawNetwork(canvas, size, center);
      case 4:
        _drawVoice(canvas, size, center);
      case 5:
        _drawStart(canvas, size, center);
    }
  }

  void _drawWelcome(Canvas canvas, Size size, Offset center) {
    _drawCircleBadge(canvas, center, 72, AppColors.primaryLight);
    _drawHandWave(canvas, center);
  }

  void _drawParliament(Canvas canvas, Size size, Offset center) {
    final baseY = center.dy + 40;
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [AppColors.primaryLight, AppColors.primary],
      ).createShader(Rect.fromLTWH(0, baseY - 80, size.width, 80));

    final columns = 5;
    final gap = 22.0;
    final totalWidth = (columns - 1) * gap;
    final startX = center.dx - totalWidth / 2;

    for (var i = 0; i < columns; i++) {
      final x = startX + i * gap;
      final height = 36.0 + (i == 2 ? 28 : i == 1 || i == 3 ? 14 : 0);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, baseY - height / 2), width: 14, height: height),
          const Radius.circular(4),
        ),
        paint,
      );
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(center.dx, baseY - 58),
          width: totalWidth + 36,
          height: 12,
        ),
        const Radius.circular(6),
      ),
      paint..shader = null..color = AppColors.primary.withValues(alpha: 0.25),
    );
  }

  void _drawFeed(Canvas canvas, Size size, Offset center) {
    _drawCard(canvas, Offset(center.dx - 40, center.dy - 20), 88, 56, 0.95);
    _drawCard(canvas, Offset(center.dx + 30, center.dy - 40), 88, 56, 0.75);
    _drawCard(canvas, Offset(center.dx, center.dy + 30), 88, 56, 0.55);
  }

  void _drawNetwork(Canvas canvas, Size size, Offset center) {
    final nodes = [
      center,
      Offset(center.dx - 70, center.dy - 30),
      Offset(center.dx + 70, center.dy - 30),
      Offset(center.dx - 50, center.dy + 40),
      Offset(center.dx + 50, center.dy + 40),
    ];

    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = AppColors.primary.withValues(alpha: 0.2);

    for (var i = 1; i < nodes.length; i++) {
      canvas.drawLine(nodes[0], nodes[i], linePaint);
    }

    for (final node in nodes) {
      _drawCircleBadge(
        canvas,
        node,
        node == center ? 28 : 20,
        node == center ? AppColors.primary : AppColors.primaryLight,
      );
    }
  }

  void _drawVoice(Canvas canvas, Size size, Offset center) {
    _drawSpeechBubble(canvas, Offset(center.dx - 20, center.dy - 10), 120, 64);
    _drawSpeechBubble(canvas, Offset(center.dx + 30, center.dy + 30), 90, 52, filled: false);
  }

  void _drawStart(Canvas canvas, Size size, Offset center) {
    _drawCircleBadge(canvas, center, 64, AppColors.primary);
    _drawStar(canvas, Offset(center.dx, center.dy - 4), 22, Colors.white.withValues(alpha: 0.9));
    _drawStar(canvas, Offset(center.dx - 80, center.dy - 50), 12, AppColors.primaryLight.withValues(alpha: 0.5));
    _drawStar(canvas, Offset(center.dx + 75, center.dy + 45), 10, AppColors.primary.withValues(alpha: 0.35));
  }

  void _drawCircleBadge(Canvas canvas, Offset center, double radius, Color color) {
    canvas.drawCircle(
      center,
      radius + 8,
      Paint()..color = color.withValues(alpha: 0.15),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = LinearGradient(
          colors: [color.withValues(alpha: 0.85), AppColors.primaryDark],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  void _drawHandWave(Canvas canvas, Offset center) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.92)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(center.dx - 8, center.dy + 8)
      ..quadraticBezierTo(center.dx - 18, center.dy - 18, center.dx, center.dy - 24)
      ..quadraticBezierTo(center.dx + 18, center.dy - 18, center.dx + 8, center.dy + 8);

    canvas.drawPath(path, paint);
  }

  void _drawCard(Canvas canvas, Offset center, double width, double height, double opacity) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: width, height: height),
      const Radius.circular(14),
    );
    canvas.drawRRect(
      rect,
      Paint()..color = Colors.white.withValues(alpha: opacity),
    );
    canvas.drawRRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AppColors.primary.withValues(alpha: 0.12),
    );

    final barPaint = Paint()..color = AppColors.primary.withValues(alpha: 0.25);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(center.dx - width / 2 + 12, center.dy - 8, width * 0.55, 6),
        const Radius.circular(3),
      ),
      barPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(center.dx - width / 2 + 12, center.dy + 8, width * 0.35, 5),
        const Radius.circular(3),
      ),
      barPaint..color = AppColors.textMuted.withValues(alpha: 0.35),
    );
  }

  void _drawSpeechBubble(Canvas canvas, Offset center, double width, double height, {bool filled = true}) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: width, height: height),
      const Radius.circular(18),
    );

    if (filled) {
      canvas.drawRRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
            colors: [AppColors.primaryLight, AppColors.primary],
          ).createShader(rect.outerRect),
      );
    } else {
      canvas.drawRRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = AppColors.primary.withValues(alpha: 0.25),
      );
    }

    final tail = Path()
      ..moveTo(center.dx - 10, center.dy + height / 2)
      ..lineTo(center.dx - 18, center.dy + height / 2 + 14)
      ..lineTo(center.dx + 4, center.dy + height / 2);
    canvas.drawPath(tail, Paint()..color = filled ? AppColors.primary : AppColors.primary.withValues(alpha: 0.25));
  }

  void _drawStar(Canvas canvas, Offset center, double radius, Color color) {
    const points = 5;
    final path = Path();
    final paint = Paint()..color = color;

    for (var i = 0; i < points * 2; i++) {
      final r = i.isEven ? radius : radius * 0.45;
      final angle = (i * math.pi / points) - math.pi / 2;
      final point = Offset(
        center.dx + r * math.cos(angle),
        center.dy + r * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _OnboardingIllustrationPainter oldDelegate) {
    return oldDelegate.pageIndex != pageIndex;
  }
}
