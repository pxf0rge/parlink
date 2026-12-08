import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/features/law_game/domain/answer_value.dart';
import 'package:parlink/features/law_game/domain/interactive_question.dart';
import 'package:parlink/features/law_game/domain/question_type.dart';
import 'package:parlink/features/law_game/engine/question_renderer.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_glass_card.dart';

class SliderRenderer implements QuestionRenderer {
  const SliderRenderer();

  @override
  LawGameQuestionType get type => LawGameQuestionType.slider;

  @override
  Widget build({
    required BuildContext context,
    required InteractiveQuestion question,
    required AnswerValue? value,
    required AnswerFeedbackState feedback,
    required AnswerChanged onChanged,
    required bool enabled,
  }) {
    final min = _d(question.payload['min'], 0);
    final max = _d(question.payload['max'], 100);
    final step = _d(question.payload['step'], 1);
    final unit = '${question.payload['unit'] ?? ''}';
    final current = value is NumberAnswer
        ? value.value
        : _d(question.payload['defaultValue'], (min + max) / 2);

    return LawGameGlassCard(
      borderColor: feedback == AnswerFeedbackState.correct
          ? LawGameColors.success
          : feedback == AnswerFeedbackState.incorrect
              ? LawGameColors.danger
              : null,
      child: Column(
        children: [
          Text(
            '${toPersianDigits('${current.round()}')}${unit.isEmpty ? '' : ' $unit'}',
            style: const TextStyle(
              color: LawGameColors.teal,
              fontWeight: FontWeight.w900,
              fontSize: 26,
            ),
          ),
          const SizedBox(height: 8),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: LawGameColors.accentSoft,
              inactiveTrackColor: Colors.white12,
              thumbColor: LawGameColors.gold,
              overlayColor: LawGameColors.accent.withValues(alpha: 0.2),
            ),
            child: Slider(
              min: min,
              max: max,
              divisions: step <= 0
                  ? null
                  : ((max - min) / step).round().clamp(1, 200),
              value: current.clamp(min, max),
              onChanged: enabled
                  ? (v) {
                      HapticFeedback.selectionClick();
                      onChanged(NumberAnswer(v));
                    }
                  : null,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                toPersianDigits('${min.round()}'),
                style: const TextStyle(color: LawGameColors.textMuted),
              ),
              Text(
                toPersianDigits('${max.round()}'),
                style: const TextStyle(color: LawGameColors.textMuted),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

double _d(Object? value, double fallback) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}
