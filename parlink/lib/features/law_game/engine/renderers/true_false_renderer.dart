import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink/features/law_game/domain/answer_value.dart';
import 'package:parlink/features/law_game/domain/interactive_question.dart';
import 'package:parlink/features/law_game/domain/question_type.dart';
import 'package:parlink/features/law_game/engine/question_renderer.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_glass_card.dart';

class TrueFalseRenderer implements QuestionRenderer {
  const TrueFalseRenderer();

  @override
  LawGameQuestionType get type => LawGameQuestionType.trueFalse;

  @override
  Widget build({
    required BuildContext context,
    required InteractiveQuestion question,
    required AnswerValue? value,
    required AnswerFeedbackState feedback,
    required AnswerChanged onChanged,
    required bool enabled,
  }) {
    final options = question.effectiveOptions.isNotEmpty
        ? question.effectiveOptions
        : const [
            // idهای قراردادی برای دمو وقتی options خالی است
          ];

    // اگر options از API آمد استفاده کن؛ وگرنه از payload true/false ids
    final trueId = options.length >= 2
        ? options.first.id
        : (question.payload['trueOptionId'] as int? ?? 1);
    final falseId = options.length >= 2
        ? options[1].id
        : (question.payload['falseOptionId'] as int? ?? 2);
    final trueLabel =
        options.length >= 2 ? options.first.label : (question.payload['trueLabel'] as String? ?? 'درست');
    final falseLabel =
        options.length >= 2 ? options[1].label : (question.payload['falseLabel'] as String? ?? 'غلط');

    final selectedId = value is OptionAnswer ? value.optionId : null;

    return Row(
      children: [
        Expanded(
          child: _BigChoice(
            label: trueLabel,
            icon: Icons.check_rounded,
            color: LawGameColors.success,
            selected: selectedId == trueId,
            feedback: feedback,
            enabled: enabled,
            onTap: () {
              HapticFeedback.selectionClick();
              onChanged(OptionAnswer(trueId));
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _BigChoice(
            label: falseLabel,
            icon: Icons.close_rounded,
            color: LawGameColors.danger,
            selected: selectedId == falseId,
            feedback: feedback,
            enabled: enabled,
            onTap: () {
              HapticFeedback.selectionClick();
              onChanged(OptionAnswer(falseId));
            },
          ),
        ),
      ],
    );
  }
}

class _BigChoice extends StatelessWidget {
  const _BigChoice({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.feedback,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final AnswerFeedbackState feedback;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final emphasize = selected ||
        feedback == AnswerFeedbackState.correct ||
        feedback == AnswerFeedbackState.incorrect;
    return LawGameGlassCard(
      onTap: enabled ? onTap : null,
      borderColor: emphasize ? color : LawGameColors.glassBorder,
      glowColor: emphasize ? color : null,
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
      child: Column(
        children: [
          Icon(icon, color: color, size: 36),
          const SizedBox(height: 10),
          Text(
            label,
            style: TextStyle(
              color: LawGameColors.textPrimary,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}
