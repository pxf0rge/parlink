import 'package:parlink/features/law_game/domain/question_type.dart';
import 'package:parlink/features/law_game/engine/question_renderer.dart';
import 'package:parlink/features/law_game/engine/renderers/dial_renderer.dart';
import 'package:parlink/features/law_game/engine/renderers/fill_blank_renderer.dart';
import 'package:parlink/features/law_game/engine/renderers/find_mistake_renderer.dart';
import 'package:parlink/features/law_game/engine/renderers/matching_renderer.dart';
import 'package:parlink/features/law_game/engine/renderers/memory_match_renderer.dart';
import 'package:parlink/features/law_game/engine/renderers/multi_select_renderer.dart';
import 'package:parlink/features/law_game/engine/renderers/multiple_choice_renderer.dart';
import 'package:parlink/features/law_game/engine/renderers/ordering_renderer.dart';
import 'package:parlink/features/law_game/engine/renderers/ranking_renderer.dart';
import 'package:parlink/features/law_game/engine/renderers/scenario_renderer.dart';
import 'package:parlink/features/law_game/engine/renderers/slider_renderer.dart';
import 'package:parlink/features/law_game/engine/renderers/true_false_renderer.dart';

class QuestionRendererRegistry {
  QuestionRendererRegistry._(this._byType);

  factory QuestionRendererRegistry.standard() {
    final renderers = <QuestionRenderer>[
      const MultipleChoiceRenderer(),
      const TrueFalseRenderer(),
      const DialRenderer(),
      const SliderRenderer(),
      const RankingRenderer(),
      const MatchingRenderer(),
      const ScenarioRenderer(),
      const FillBlankRenderer(),
      const MultiSelectRenderer(),
      const OrderingRenderer(),
      const FindMistakeRenderer(),
      const MemoryMatchRenderer(),
    ];
    return QuestionRendererRegistry._({
      for (final renderer in renderers) renderer.type: renderer,
    });
  }

  final Map<LawGameQuestionType, QuestionRenderer> _byType;

  QuestionRenderer resolve(LawGameQuestionType type) {
    return _byType[type] ?? _byType[LawGameQuestionType.multipleChoice]!;
  }

  bool supports(LawGameQuestionType type) => _byType.containsKey(type);

  List<LawGameQuestionType> get supportedTypes =>
      LawGameQuestionType.values.where(supports).toList(growable: false);
}
