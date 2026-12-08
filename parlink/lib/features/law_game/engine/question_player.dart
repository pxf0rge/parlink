import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink/features/law_game/domain/answer_value.dart';
import 'package:parlink/features/law_game/domain/interactive_question.dart';
import 'package:parlink/features/law_game/domain/local_question_grader.dart';
import 'package:parlink/features/law_game/domain/question_type.dart';
import 'package:parlink/features/law_game/engine/question_renderer_registry.dart';
import 'package:parlink/features/law_game/engine/widgets/option_card.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_button.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_glass_card.dart';

/// پلیر یک سؤال: prompt + renderer + فیدبک.
class QuestionPlayer extends StatefulWidget {
  const QuestionPlayer({
    super.key,
    required this.question,
    required this.value,
    required this.onChanged,
    this.registry,
    this.externalFeedback,
    this.locked = false,
    this.showCheckButton = false,
    this.onChecked,
  });

  final InteractiveQuestion question;
  final AnswerValue? value;
  final ValueChanged<AnswerValue?> onChanged;
  final QuestionRendererRegistry? registry;
  final AnswerFeedbackState? externalFeedback;
  final bool locked;
  final bool showCheckButton;
  final ValueChanged<GradeResult>? onChecked;

  @override
  State<QuestionPlayer> createState() => _QuestionPlayerState();
}

class _QuestionPlayerState extends State<QuestionPlayer> {
  late final QuestionRendererRegistry _registry =
      widget.registry ?? QuestionRendererRegistry.standard();
  AnswerFeedbackState _localFeedback = AnswerFeedbackState.idle;
  String _explanation = '';

  AnswerFeedbackState get _feedback =>
      widget.externalFeedback ?? _localFeedback;

  void _checkLocally() {
    final result = LocalQuestionGrader.grade(
      question: widget.question,
      answer: widget.value,
    );
    if (result == null) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _localFeedback = result.isCorrect
          ? AnswerFeedbackState.correct
          : AnswerFeedbackState.incorrect;
      _explanation = result.explanation;
    });
    widget.onChecked?.call(result);
  }

  @override
  Widget build(BuildContext context) {
    final renderer = _registry.resolve(widget.question.type);
    final source = [
      if (widget.question.lawName?.isNotEmpty == true) widget.question.lawName!,
      if (widget.question.lawArticle?.isNotEmpty == true)
        'ماده ${widget.question.lawArticle}',
    ].join(' · ');

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        LawGameGlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: LawGameColors.accent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  widget.question.type.labelFa,
                  style: const TextStyle(
                    color: LawGameColors.accentGlow,
                    fontWeight: FontWeight.w800,
                    fontSize: 11.5,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.question.prompt,
                style: const TextStyle(
                  color: LawGameColors.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                  height: 1.55,
                ),
              ),
              if (widget.question.help?.trim().isNotEmpty == true) ...[
                const SizedBox(height: 8),
                Text(
                  widget.question.help!,
                  style: const TextStyle(
                    color: LawGameColors.textMuted,
                    height: 1.45,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        renderer.build(
          context: context,
          question: widget.question,
          value: widget.value,
          feedback: _feedback,
          enabled: !widget.locked &&
              _feedback != AnswerFeedbackState.correct &&
              _feedback != AnswerFeedbackState.incorrect,
          onChanged: (v) {
            if (_localFeedback != AnswerFeedbackState.idle &&
                widget.externalFeedback == null) {
              setState(() {
                _localFeedback = AnswerFeedbackState.idle;
                _explanation = '';
              });
            }
            widget.onChanged(v);
          },
        ),
        if (widget.showCheckButton) ...[
          const SizedBox(height: 14),
          LawGameButton(
            label: 'بررسی پاسخ',
            icon: Icons.verified_rounded,
            onPressed: widget.value == null || widget.value!.isEmpty
                ? null
                : _checkLocally,
          ),
        ],
        const SizedBox(height: 12),
        FeedbackBanner(
          state: _feedback,
          explanation: _explanation.isNotEmpty
              ? _explanation
              : (widget.question.explanation ?? ''),
          sourceLabel: source.isEmpty ? widget.question.sourceNote : source,
        ),
      ],
    );
  }
}
