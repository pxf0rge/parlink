import 'package:flutter/material.dart';
import 'package:parlink/features/law_game/domain/answer_value.dart';
import 'package:parlink/features/law_game/domain/interactive_question.dart';
import 'package:parlink/features/law_game/domain/question_type.dart';

typedef AnswerChanged = void Function(AnswerValue? value);

/// قرارداد مشترک همه رندررهای سؤال.
abstract class QuestionRenderer {
  LawGameQuestionType get type;

  Widget build({
    required BuildContext context,
    required InteractiveQuestion question,
    required AnswerValue? value,
    required AnswerFeedbackState feedback,
    required AnswerChanged onChanged,
    required bool enabled,
  });
}
