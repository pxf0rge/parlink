import 'package:flutter/material.dart';
import 'package:parlink/features/law_game/domain/answer_value.dart';
import 'package:parlink/features/law_game/domain/interactive_question.dart';
import 'package:parlink/features/law_game/domain/question_type.dart';
import 'package:parlink/features/law_game/engine/question_renderer.dart';
import 'package:parlink/features/law_game/engine/renderers/ranking_renderer.dart';

class OrderingRenderer implements QuestionRenderer {
  const OrderingRenderer();

  @override
  LawGameQuestionType get type => LawGameQuestionType.ordering;

  @override
  Widget build({
    required BuildContext context,
    required InteractiveQuestion question,
    required AnswerValue? value,
    required AnswerFeedbackState feedback,
    required AnswerChanged onChanged,
    required bool enabled,
  }) {
    return const RankingRenderer().build(
      context: context,
      question: question,
      value: value,
      feedback: feedback,
      onChanged: onChanged,
      enabled: enabled,
    );
  }
}
