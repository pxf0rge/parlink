import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink/features/law_game/domain/answer_value.dart';
import 'package:parlink/features/law_game/domain/interactive_question.dart';
import 'package:parlink/features/law_game/domain/question_type.dart';
import 'package:parlink/features/law_game/engine/question_renderer.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_glass_card.dart';

class MemoryMatchRenderer implements QuestionRenderer {
  const MemoryMatchRenderer();

  @override
  LawGameQuestionType get type => LawGameQuestionType.memoryMatch;

  @override
  Widget build({
    required BuildContext context,
    required InteractiveQuestion question,
    required AnswerValue? value,
    required AnswerFeedbackState feedback,
    required AnswerChanged onChanged,
    required bool enabled,
  }) {
    return _MemoryBoard(
      question: question,
      value: value is MemoryPairsAnswer ? value : null,
      feedback: feedback,
      enabled: enabled,
      onChanged: onChanged,
    );
  }
}

class _MemoryBoard extends StatefulWidget {
  const _MemoryBoard({
    required this.question,
    required this.value,
    required this.feedback,
    required this.enabled,
    required this.onChanged,
  });

  final InteractiveQuestion question;
  final MemoryPairsAnswer? value;
  final AnswerFeedbackState feedback;
  final bool enabled;
  final AnswerChanged onChanged;

  @override
  State<_MemoryBoard> createState() => _MemoryBoardState();
}

class _CardItem {
  _CardItem({required this.id, required this.pairId, required this.label});
  final String id;
  final String pairId;
  final String label;
}

class _MemoryBoardState extends State<_MemoryBoard> {
  late final List<_CardItem> _cards;
  final Set<String> _flipped = {};
  final Set<String> _matched = {};
  String? _firstId;

  @override
  void initState() {
    super.initState();
    final pairs = (widget.question.payload['pairs'] as List? ?? const [])
        .whereType<Map>()
        .toList();
    final cards = <_CardItem>[];
    for (final pair in pairs) {
      final pairId = '${pair['id'] ?? pair['pairId']}';
      cards.add(_CardItem(id: '${pairId}_a', pairId: pairId, label: '${pair['a'] ?? pair['left'] ?? ''}'));
      cards.add(_CardItem(id: '${pairId}_b', pairId: pairId, label: '${pair['b'] ?? pair['right'] ?? ''}'));
    }
    cards.shuffle();
    _cards = cards;
    if (widget.value != null) {
      _matched.addAll(widget.value!.matchedPairIds);
    }
  }

  void _tap(String cardId) {
    if (!widget.enabled || _matched.contains(_cards.firstWhere((c) => c.id == cardId).pairId)) {
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      if (_firstId == null) {
        _flipped
          ..clear()
          ..add(cardId);
        _firstId = cardId;
        return;
      }
      if (_firstId == cardId) return;
      _flipped.add(cardId);
      final first = _cards.firstWhere((c) => c.id == _firstId);
      final second = _cards.firstWhere((c) => c.id == cardId);
      if (first.pairId == second.pairId) {
        _matched.add(first.pairId);
        widget.onChanged(MemoryPairsAnswer(_matched.toList()));
        _firstId = null;
      } else {
        final reopen = _firstId;
        _firstId = null;
        Future<void>.delayed(const Duration(milliseconds: 650), () {
          if (!mounted) return;
          setState(() {
            _flipped.remove(reopen);
            _flipped.remove(cardId);
          });
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return LawGameGlassCard(
      borderColor: widget.feedback == AnswerFeedbackState.correct
          ? LawGameColors.success
          : widget.feedback == AnswerFeedbackState.incorrect
              ? LawGameColors.danger
              : null,
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: _cards.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.45,
        ),
        itemBuilder: (context, index) {
          final card = _cards[index];
          final open = _flipped.contains(card.id) || _matched.contains(card.pairId);
          return GestureDetector(
            onTap: () => _tap(card.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: open
                    ? LawGameColors.accentGradient
                    : const LinearGradient(
                        colors: [LawGameColors.voidLift, LawGameColors.card],
                      ),
                border: Border.all(color: LawGameColors.glassBorder),
              ),
              alignment: Alignment.center,
              padding: const EdgeInsets.all(10),
              child: Text(
                open ? card.label : '؟',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: LawGameColors.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: open ? 13 : 22,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
