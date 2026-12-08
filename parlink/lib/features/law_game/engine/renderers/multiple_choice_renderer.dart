import 'package:flutter/material.dart';
import 'package:parlink/features/law_game/domain/answer_value.dart';
import 'package:parlink/features/law_game/domain/interactive_question.dart';
import 'package:parlink/features/law_game/domain/question_type.dart';
import 'package:parlink/features/law_game/engine/question_renderer.dart';
import 'package:parlink/features/law_game/engine/widgets/option_card.dart';

class MultipleChoiceRenderer implements QuestionRenderer {
  const MultipleChoiceRenderer();

  @override
  LawGameQuestionType get type => LawGameQuestionType.multipleChoice;

  @override
  Widget build({
    required BuildContext context,
    required InteractiveQuestion question,
    required AnswerValue? value,
    required AnswerFeedbackState feedback,
    required AnswerChanged onChanged,
    required bool enabled,
  }) {
    final selectedId = value is OptionAnswer ? value.optionId : null;
    final correctId = question.correctKey == null
        ? null
        : int.tryParse('${question.correctKey!['optionId'] ?? ''}');

    return Column(
      children: [
        for (final option in question.effectiveOptions)
          OptionCard(
            label: option.label,
            selected: selectedId == option.id,
            enabled: enabled,
            feedback: _optionFeedback(
              optionId: option.id,
              selectedId: selectedId,
              correctId: correctId,
              feedback: feedback,
            ),
            onTap: () => onChanged(OptionAnswer(option.id)),
          ),
      ],
    );
  }
}

AnswerFeedbackState _optionFeedback({
  required int optionId,
  required int? selectedId,
  required int? correctId,
  required AnswerFeedbackState feedback,
}) {
  if (feedback == AnswerFeedbackState.idle ||
      feedback == AnswerFeedbackState.selected) {
    return selectedId == optionId
        ? AnswerFeedbackState.selected
        : AnswerFeedbackState.idle;
  }
  if (correctId != null) {
    if (optionId == correctId) return AnswerFeedbackState.correct;
    if (optionId == selectedId && selectedId != correctId) {
      return AnswerFeedbackState.incorrect;
    }
    return AnswerFeedbackState.idle;
  }
  if (optionId == selectedId) return feedback;
  return AnswerFeedbackState.idle;
}
