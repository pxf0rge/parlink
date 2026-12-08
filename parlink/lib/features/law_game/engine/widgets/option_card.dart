import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink/features/law_game/domain/question_type.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_glass_card.dart';

class OptionCard extends StatelessWidget {
  const OptionCard({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.feedback = AnswerFeedbackState.idle,
    this.enabled = true,
    this.leading,
    this.compact = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final AnswerFeedbackState feedback;
  final bool enabled;
  final Widget? leading;
  final bool compact;

  Color get _border {
    return switch (feedback) {
      AnswerFeedbackState.correct => LawGameColors.success,
      AnswerFeedbackState.incorrect => LawGameColors.danger,
      _ => selected ? LawGameColors.accentSoft : LawGameColors.glassBorder,
    };
  }

  Color? get _glow {
    return switch (feedback) {
      AnswerFeedbackState.correct => LawGameColors.success,
      AnswerFeedbackState.incorrect => LawGameColors.danger,
      _ => selected ? LawGameColors.accent : null,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: compact ? 8 : 10),
      child: LawGameGlassCard(
        onTap: enabled
            ? () {
                HapticFeedback.selectionClick();
                onTap();
              }
            : null,
        borderColor: _border,
        glowColor: _glow,
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 12 : 16,
          vertical: compact ? 12 : 14,
        ),
        child: Row(
          children: [
            leading ??
                Icon(
                  switch (feedback) {
                    AnswerFeedbackState.correct => Icons.check_circle_rounded,
                    AnswerFeedbackState.incorrect => Icons.cancel_rounded,
                    _ => selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                  },
                  color: switch (feedback) {
                    AnswerFeedbackState.correct => LawGameColors.success,
                    AnswerFeedbackState.incorrect => LawGameColors.danger,
                    _ => selected
                        ? LawGameColors.accentSoft
                        : LawGameColors.textMuted,
                  },
                ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: LawGameColors.textPrimary,
                  fontWeight: selected || feedback != AnswerFeedbackState.idle
                      ? FontWeight.w800
                      : FontWeight.w500,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FeedbackBanner extends StatelessWidget {
  const FeedbackBanner({
    super.key,
    required this.state,
    required this.explanation,
    this.sourceLabel,
  });

  final AnswerFeedbackState state;
  final String explanation;
  final String? sourceLabel;

  @override
  Widget build(BuildContext context) {
    if (state != AnswerFeedbackState.correct &&
        state != AnswerFeedbackState.incorrect) {
      return const SizedBox.shrink();
    }
    final correct = state == AnswerFeedbackState.correct;
    final color = correct ? LawGameColors.success : LawGameColors.danger;
    return LawGameGlassCard(
      borderColor: color.withValues(alpha: 0.5),
      glowColor: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                correct ? Icons.celebration_rounded : Icons.lightbulb_rounded,
                color: color,
              ),
              const SizedBox(width: 8),
              Text(
                correct ? 'آفرین، درست بود!' : 'هنوز نه — دوباره یاد بگیر',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          if (explanation.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              explanation,
              style: const TextStyle(
                color: LawGameColors.textSecondary,
                height: 1.55,
              ),
            ),
          ],
          if (sourceLabel != null && sourceLabel!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              sourceLabel!,
              style: const TextStyle(
                color: LawGameColors.gold,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
