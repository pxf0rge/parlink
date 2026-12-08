import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink/features/law_game/domain/answer_value.dart';
import 'package:parlink/features/law_game/domain/interactive_question.dart';
import 'package:parlink/features/law_game/domain/question_type.dart';
import 'package:parlink/features/law_game/engine/question_renderer.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_glass_card.dart';

class FindMistakeRenderer implements QuestionRenderer {
  const FindMistakeRenderer();

  @override
  LawGameQuestionType get type => LawGameQuestionType.findMistake;

  @override
  Widget build({
    required BuildContext context,
    required InteractiveQuestion question,
    required AnswerValue? value,
    required AnswerFeedbackState feedback,
    required AnswerChanged onChanged,
    required bool enabled,
  }) {
    final segments = (question.payload['segments'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (e) => (
            id: '${e['id']}',
            text: '${e['text'] ?? ''}',
          ),
        )
        .toList();
    final selected = value is SegmentAnswer ? value.segmentId : null;
    final mistakeId = '${question.correctKey?['segmentId'] ?? ''}';

    return LawGameGlassCard(
      child: Wrap(
        spacing: 6,
        runSpacing: 8,
        children: [
          for (final segment in segments)
            GestureDetector(
              onTap: enabled
                  ? () {
                      HapticFeedback.selectionClick();
                      onChanged(SegmentAnswer(segment.id));
                    }
                  : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: _bg(
                    selected: selected == segment.id,
                    feedback: feedback,
                    isMistake: mistakeId.isNotEmpty && segment.id == mistakeId,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: selected == segment.id
                        ? LawGameColors.accentSoft
                        : LawGameColors.glassBorder,
                  ),
                ),
                child: Text(
                  segment.text,
                  style: const TextStyle(
                    color: LawGameColors.textPrimary,
                    height: 1.4,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Color _bg({
    required bool selected,
    required AnswerFeedbackState feedback,
    required bool isMistake,
  }) {
    if (feedback == AnswerFeedbackState.correct && isMistake) {
      return LawGameColors.success.withValues(alpha: 0.25);
    }
    if (feedback == AnswerFeedbackState.incorrect && selected) {
      return LawGameColors.danger.withValues(alpha: 0.25);
    }
    if (selected) return LawGameColors.accent.withValues(alpha: 0.25);
    return LawGameColors.glass;
  }
}
