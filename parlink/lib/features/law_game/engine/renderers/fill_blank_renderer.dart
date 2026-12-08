import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink/features/law_game/domain/answer_value.dart';
import 'package:parlink/features/law_game/domain/interactive_question.dart';
import 'package:parlink/features/law_game/domain/question_type.dart';
import 'package:parlink/features/law_game/engine/question_renderer.dart';
import 'package:parlink/features/law_game/engine/widgets/option_card.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_glass_card.dart';

class FillBlankRenderer implements QuestionRenderer {
  const FillBlankRenderer();

  @override
  LawGameQuestionType get type => LawGameQuestionType.fillBlank;

  @override
  Widget build({
    required BuildContext context,
    required InteractiveQuestion question,
    required AnswerValue? value,
    required AnswerFeedbackState feedback,
    required AnswerChanged onChanged,
    required bool enabled,
  }) {
    return _FillBlankView(
      question: question,
      value: value,
      feedback: feedback,
      onChanged: onChanged,
      enabled: enabled,
    );
  }
}

class _FillBlankView extends StatefulWidget {
  const _FillBlankView({
    required this.question,
    required this.value,
    required this.feedback,
    required this.onChanged,
    required this.enabled,
  });

  final InteractiveQuestion question;
  final AnswerValue? value;
  final AnswerFeedbackState feedback;
  final AnswerChanged onChanged;
  final bool enabled;

  @override
  State<_FillBlankView> createState() => _FillBlankViewState();
}

class _FillBlankViewState extends State<_FillBlankView> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    final text = widget.value is TextAnswer ? (widget.value! as TextAnswer).value : '';
    _controller = TextEditingController(text: text);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final template =
        widget.question.payload['template'] as String? ?? widget.question.prompt;
    final choices = widget.question.effectiveOptions;
    final textValue =
        widget.value is TextAnswer ? (widget.value! as TextAnswer).value : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LawGameGlassCard(
          borderColor: widget.feedback == AnswerFeedbackState.correct
              ? LawGameColors.success
              : widget.feedback == AnswerFeedbackState.incorrect
                  ? LawGameColors.danger
                  : null,
          child: Text(
            template,
            style: const TextStyle(
              color: LawGameColors.textPrimary,
              fontWeight: FontWeight.w700,
              height: 1.7,
              fontSize: 16,
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (choices.isNotEmpty)
          ...choices.map(
            (option) => OptionCard(
              label: option.label,
              selected: textValue == option.label,
              enabled: widget.enabled,
              feedback: widget.feedback == AnswerFeedbackState.idle
                  ? (textValue == option.label
                      ? AnswerFeedbackState.selected
                      : AnswerFeedbackState.idle)
                  : (textValue == option.label
                      ? widget.feedback
                      : AnswerFeedbackState.idle),
              onTap: () => widget.onChanged(TextAnswer(option.label)),
            ),
          )
        else
          LawGameGlassCard(
            child: TextField(
              enabled: widget.enabled,
              controller: _controller,
              style: const TextStyle(color: LawGameColors.textPrimary),
              decoration: const InputDecoration(
                hintText: 'پاسخ را بنویس…',
                hintStyle: TextStyle(color: LawGameColors.textMuted),
                border: InputBorder.none,
              ),
              onChanged: (v) {
                HapticFeedback.selectionClick();
                widget.onChanged(TextAnswer(v));
              },
            ),
          ),
      ],
    );
  }
}
