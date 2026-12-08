import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/features/law_game/domain/answer_value.dart';
import 'package:parlink/features/law_game/domain/interactive_question.dart';
import 'package:parlink/features/law_game/domain/question_type.dart';
import 'package:parlink/features/law_game/engine/question_renderer.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_glass_card.dart';

class DialRenderer implements QuestionRenderer {
  const DialRenderer();

  @override
  LawGameQuestionType get type => LawGameQuestionType.dial;

  @override
  Widget build({
    required BuildContext context,
    required InteractiveQuestion question,
    required AnswerValue? value,
    required AnswerFeedbackState feedback,
    required AnswerChanged onChanged,
    required bool enabled,
  }) {
    final min = _asDouble(question.payload['min'], fallback: 0);
    final max = _asDouble(question.payload['max'], fallback: 100);
    final step = _asDouble(question.payload['step'], fallback: 1);
    final unit = '${question.payload['unit'] ?? ''}';
    final current = value is NumberAnswer
        ? value.value
        : _asDouble(question.payload['defaultValue'], fallback: (min + max) / 2);

    return LawGameGlassCard(
      borderColor: feedback == AnswerFeedbackState.correct
          ? LawGameColors.success
          : feedback == AnswerFeedbackState.incorrect
              ? LawGameColors.danger
              : LawGameColors.glassBorder,
      child: Column(
        children: [
          Text(
            '${toPersianDigits('${current.round()}')}${unit.isEmpty ? '' : ' $unit'}',
            style: const TextStyle(
              color: LawGameColors.gold,
              fontWeight: FontWeight.w900,
              fontSize: 28,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            question.payload['instruction'] as String? ?? 'عقربه را بچرخان',
            style: const TextStyle(color: LawGameColors.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: 220,
            height: 220,
            child: _DialPad(
              min: min,
              max: max,
              value: current,
              enabled: enabled,
              onChanged: (v) {
                final snapped = _snap(v, min, max, step);
                HapticFeedback.selectionClick();
                onChanged(NumberAnswer(snapped));
              },
            ),
          ),
        ],
      ),
    );
  }
}

double _snap(double value, double min, double max, double step) {
  if (step <= 0) return value.clamp(min, max);
  final snapped = (value / step).round() * step;
  return snapped.clamp(min, max);
}

double _asDouble(Object? value, {double fallback = 0}) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

class _DialPad extends StatelessWidget {
  const _DialPad({
    required this.min,
    required this.max,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final double min;
  final double max;
  final double value;
  final bool enabled;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanUpdate: enabled
          ? (details) {
              final box = context.findRenderObject() as RenderBox?;
              if (box == null) return;
              final local = box.globalToLocal(details.globalPosition);
              final center = Offset(box.size.width / 2, box.size.height / 2);
              final angle = math.atan2(local.dy - center.dy, local.dx - center.dx);
              // map -pi..pi to 0..1 starting from top
              var t = (angle + math.pi / 2) / (2 * math.pi);
              if (t < 0) t += 1;
              onChanged(min + t * (max - min));
            }
          : null,
      child: CustomPaint(
        painter: _DialPainter(
          progress: max == min ? 0 : ((value - min) / (max - min)).clamp(0.0, 1.0),
        ),
      ),
    );
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 10;
    final track = Paint()
      ..color = Colors.white12
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    final active = Paint()
      ..shader = SweepGradient(
        startAngle: -math.pi / 2,
        colors: const [
          LawGameColors.accentSoft,
          LawGameColors.gold,
          LawGameColors.accent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, track);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      active,
    );

    final angle = -math.pi / 2 + 2 * math.pi * progress;
    final needleEnd = Offset(
      center.dx + math.cos(angle) * (radius - 8),
      center.dy + math.sin(angle) * (radius - 8),
    );
    final needle = Paint()
      ..color = LawGameColors.gold
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, needleEnd, needle);
    canvas.drawCircle(center, 8, Paint()..color = LawGameColors.textPrimary);
  }

  @override
  bool shouldRepaint(covariant _DialPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
