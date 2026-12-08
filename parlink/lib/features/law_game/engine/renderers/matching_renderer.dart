import 'package:flutter/material.dart';
import 'package:parlink/features/law_game/domain/answer_value.dart';
import 'package:parlink/features/law_game/domain/interactive_question.dart';
import 'package:parlink/features/law_game/domain/law_game_shuffle.dart';
import 'package:parlink/features/law_game/domain/question_type.dart';
import 'package:parlink/features/law_game/engine/question_renderer.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_feedback.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_glass_card.dart';

class MatchingRenderer implements QuestionRenderer {
  const MatchingRenderer();

  @override
  LawGameQuestionType get type => LawGameQuestionType.matching;

  @override
  Widget build({
    required BuildContext context,
    required InteractiveQuestion question,
    required AnswerValue? value,
    required AnswerFeedbackState feedback,
    required AnswerChanged onChanged,
    required bool enabled,
  }) {
    return _MatchingBoard(
      question: question,
      value: value is MatchingAnswer ? value : null,
      feedback: feedback,
      enabled: enabled,
      onChanged: onChanged,
    );
  }
}

class _MatchingBoard extends StatefulWidget {
  const _MatchingBoard({
    required this.question,
    required this.value,
    required this.feedback,
    required this.enabled,
    required this.onChanged,
  });

  final InteractiveQuestion question;
  final MatchingAnswer? value;
  final AnswerFeedbackState feedback;
  final bool enabled;
  final AnswerChanged onChanged;

  @override
  State<_MatchingBoard> createState() => _MatchingBoardState();
}

class _MatchingBoardState extends State<_MatchingBoard> {
  String? _selectedLeft;
  late List<Map<String, String>> _rightItems;

  List<Map<String, String>> get _pairs {
    final raw = widget.question.payload['pairs'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map(
          (e) => {
            'leftId': '${e['leftId']}',
            'left': '${e['left'] ?? ''}',
            'rightId': '${e['rightId']}',
            'right': '${e['right'] ?? ''}',
          },
        )
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _rightItems = lawGameShuffled(
      _pairs.map((e) => {'id': e['rightId']!, 'label': e['right']!}).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pairs = _pairs;
    final current = Map<String, String>.from(widget.value?.pairs ?? {});
    final lefts = pairs;

    return LawGameGlassCard(
      borderColor: widget.feedback == AnswerFeedbackState.correct
          ? LawGameColors.success
          : widget.feedback == AnswerFeedbackState.incorrect
              ? LawGameColors.danger
              : null,
      child: Column(
        children: [
          for (final left in lefts) ...[
            Row(
              children: [
                Expanded(
                  child: _Chip(
                    label: left['left']!,
                    selected: _selectedLeft == left['leftId'],
                    matched: current.containsKey(left['leftId']),
                    onTap: widget.enabled
                        ? () => setState(() => _selectedLeft = left['leftId'])
                        : null,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.swap_horiz_rounded, color: LawGameColors.textMuted),
                ),
                Expanded(
                  child: Text(
                    current[left['leftId']] == null
                        ? 'انتخاب کن'
                        : _rightItems
                            .firstWhere(
                              (r) => r['id'] == current[left['leftId']],
                              orElse: () => {'label': '—'},
                            )['label']!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: current[left['leftId']] == null
                          ? LawGameColors.textMuted
                          : LawGameColors.teal,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          const Divider(color: Colors.white12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final right in _rightItems)
                _Chip(
                  label: right['label']!,
                  selected: false,
                  matched: current.containsValue(right['id']),
                  onTap: widget.enabled && _selectedLeft != null
                      ? () {
                          LawGameFeedback.tap();
                          final next = Map<String, String>.from(current);
                          next.removeWhere((_, v) => v == right['id']);
                          next[_selectedLeft!] = right['id']!;
                          setState(() => _selectedLeft = null);
                          widget.onChanged(MatchingAnswer(next));
                        }
                      : null,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.selected,
    required this.matched,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool matched;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected
            ? LawGameColors.accent.withValues(alpha: 0.35)
            : matched
                ? LawGameColors.teal.withValues(alpha: 0.2)
                : LawGameColors.glass,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Align(
                alignment: Alignment.centerRight,
                child: Text(
                  label,
                  style: const TextStyle(
                    color: LawGameColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
