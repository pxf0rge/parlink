import 'package:flutter/material.dart';
import 'package:parlink/features/law_game/domain/answer_value.dart';
import 'package:parlink/features/law_game/domain/interactive_question.dart';
import 'package:parlink/features/law_game/domain/question_type.dart';
import 'package:parlink/features/law_game/engine/question_renderer.dart';
import 'package:parlink/features/law_game/engine/widgets/option_card.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';

class MultiSelectRenderer implements QuestionRenderer {
  const MultiSelectRenderer();

  @override
  LawGameQuestionType get type => LawGameQuestionType.multiSelect;

  @override
  Widget build({
    required BuildContext context,
    required InteractiveQuestion question,
    required AnswerValue? value,
    required AnswerFeedbackState feedback,
    required AnswerChanged onChanged,
    required bool enabled,
  }) {
    final selected = value is MultiOptionAnswer
        ? {...value.optionIds}
        : <int>{};
    final max = question.payload['max'] is num
        ? (question.payload['max'] as num).toInt()
        : question.effectiveOptions.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'می‌توانی تا $max مورد انتخاب کنی',
          style: const TextStyle(color: LawGameColors.textMuted, fontSize: 12),
        ),
        const SizedBox(height: 8),
        for (final option in question.effectiveOptions)
          OptionCard(
            label: option.label,
            selected: selected.contains(option.id),
            enabled: enabled,
            feedback: selected.contains(option.id) &&
                    feedback != AnswerFeedbackState.idle
                ? feedback
                : selected.contains(option.id)
                    ? AnswerFeedbackState.selected
                    : AnswerFeedbackState.idle,
            leading: Icon(
              selected.contains(option.id)
                  ? Icons.check_box_rounded
                  : Icons.check_box_outline_blank_rounded,
              color: selected.contains(option.id)
                  ? LawGameColors.accentSoft
                  : LawGameColors.textMuted,
            ),
            onTap: () {
              final next = {...selected};
              if (next.contains(option.id)) {
                next.remove(option.id);
              } else if (next.length < max) {
                next.add(option.id);
              }
              onChanged(MultiOptionAnswer(next.toList()));
            },
          ),
      ],
    );
  }
}
