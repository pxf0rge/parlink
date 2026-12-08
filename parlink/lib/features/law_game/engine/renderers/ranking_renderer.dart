import 'package:flutter/material.dart';
import 'package:parlink/features/law_game/domain/answer_value.dart';
import 'package:parlink/features/law_game/domain/interactive_question.dart';
import 'package:parlink/features/law_game/domain/law_game_shuffle.dart';
import 'package:parlink/features/law_game/domain/question_type.dart';
import 'package:parlink/features/law_game/engine/question_renderer.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_feedback.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_glass_card.dart';

class RankingRenderer implements QuestionRenderer {
  const RankingRenderer();

  @override
  LawGameQuestionType get type => LawGameQuestionType.ranking;

  @override
  Widget build({
    required BuildContext context,
    required InteractiveQuestion question,
    required AnswerValue? value,
    required AnswerFeedbackState feedback,
    required AnswerChanged onChanged,
    required bool enabled,
  }) {
    return _RankingBoard(
      question: question,
      value: value is OrderedIdsAnswer ? value : null,
      feedback: feedback,
      enabled: enabled,
      onChanged: onChanged,
    );
  }
}

class _RankingBoard extends StatefulWidget {
  const _RankingBoard({
    required this.question,
    required this.value,
    required this.feedback,
    required this.enabled,
    required this.onChanged,
  });

  final InteractiveQuestion question;
  final OrderedIdsAnswer? value;
  final AnswerFeedbackState feedback;
  final bool enabled;
  final AnswerChanged onChanged;

  @override
  State<_RankingBoard> createState() => _RankingBoardState();
}

class _RankingBoardState extends State<_RankingBoard> {
  late List<String> _order;
  bool _seeded = false;

  List<_Item> get _items => _parseItems(widget.question);

  @override
  void initState() {
    super.initState();
    final items = _items;
    if (widget.value != null) {
      _order = List<String>.from(widget.value!.orderedIds);
      _seeded = true;
    } else {
      _order = lawGameShuffled(items.map((e) => e.id).toList());
    }
  }

  @override
  void didUpdateWidget(covariant _RankingBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != null) {
      _order = List<String>.from(widget.value!.orderedIds);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_seeded && widget.value == null && _order.isNotEmpty) {
      _seeded = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        widget.onChanged(OrderedIdsAnswer(_order));
      });
    }

    return LawGameGlassCard(
      borderColor: widget.feedback == AnswerFeedbackState.correct
          ? LawGameColors.success
          : widget.feedback == AnswerFeedbackState.incorrect
              ? LawGameColors.danger
              : null,
      child: ReorderableListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        buildDefaultDragHandles: false,
        itemCount: _order.length,
        onReorderItem: (oldIndex, newIndex) {
          if (!widget.enabled) return;
          LawGameFeedback.tap();
          final next = List<String>.from(_order);
          final item = next.removeAt(oldIndex);
          next.insert(newIndex, item);
          setState(() => _order = next);
          widget.onChanged(OrderedIdsAnswer(next));
        },
        itemBuilder: (context, index) {
          final id = _order[index];
          final label =
              _items.firstWhere((e) => e.id == id, orElse: () => _Item(id, id)).label;
          return Semantics(
            key: ValueKey(id),
            label: 'رتبه ${index + 1}: $label',
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: LawGameColors.accent.withValues(alpha: 0.25),
                child: Text(
                  '${index + 1}'.replaceAllMapped(RegExp(r'\d'), (m) {
                    const fa = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
                    return fa[int.parse(m[0]!)];
                  }),
                  style: const TextStyle(
                    color: LawGameColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              title: Text(
                label,
                style: const TextStyle(color: LawGameColors.textPrimary),
              ),
              trailing: widget.enabled
                  ? ReorderableDragStartListener(
                      index: index,
                      child: const Icon(
                        Icons.drag_handle_rounded,
                        color: LawGameColors.textMuted,
                      ),
                    )
                  : null,
            ),
          );
        },
      ),
    );
  }
}

class _Item {
  const _Item(this.id, this.label);
  final String id;
  final String label;
}

List<_Item> _parseItems(InteractiveQuestion question) {
  final raw = question.payload['items'];
  if (raw is List) {
    return raw
        .whereType<Map>()
        .map((e) => _Item('${e['id']}', '${e['label'] ?? ''}'))
        .toList();
  }
  return question.effectiveOptions
      .map((o) => _Item('${o.id}', o.label))
      .toList();
}
