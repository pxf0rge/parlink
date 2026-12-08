import 'package:flutter/material.dart';
import 'package:parlink/features/law_game/domain/answer_value.dart';
import 'package:parlink/features/law_game/domain/interactive_question.dart';
import 'package:parlink/features/law_game/domain/question_type.dart';
import 'package:parlink/features/law_game/engine/question_renderer.dart';
import 'package:parlink/features/law_game/engine/renderers/multiple_choice_renderer.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_glass_card.dart';

class ScenarioRenderer implements QuestionRenderer {
  const ScenarioRenderer();

  @override
  LawGameQuestionType get type => LawGameQuestionType.scenario;

  @override
  Widget build({
    required BuildContext context,
    required InteractiveQuestion question,
    required AnswerValue? value,
    required AnswerFeedbackState feedback,
    required AnswerChanged onChanged,
    required bool enabled,
  }) {
    final scene = question.payload['scene'] as String? ?? question.help ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (scene.trim().isNotEmpty)
          LawGameGlassCard(
            glowColor: LawGameColors.accent,
            borderColor: LawGameColors.accentSoft.withValues(alpha: 0.4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'موقعیت',
                  style: TextStyle(
                    color: LawGameColors.gold,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  scene,
                  style: const TextStyle(
                    color: LawGameColors.textSecondary,
                    height: 1.65,
                  ),
                ),
              ],
            ),
          ),
        if (scene.trim().isNotEmpty) const SizedBox(height: 12),
        const MultipleChoiceRenderer().build(
          context: context,
          question: question,
          value: value,
          feedback: feedback,
          onChanged: onChanged,
          enabled: enabled,
        ),
      ],
    );
  }
}
