import 'package:parlink/features/law_game/domain/answer_value.dart';
import 'package:parlink/features/law_game/domain/interactive_question.dart';
import 'package:parlink/features/law_game/domain/question_type.dart';

class GradeResult {
  const GradeResult({
    required this.isCorrect,
    this.explanation = '',
  });

  final bool isCorrect;
  final String explanation;
}

/// ارزیابی محلی وقتی correctKey در دسترس باشد (دمو/پیش‌نمایش).
/// ارزیابی تولید همیشه سمت سرور است.
abstract final class LocalQuestionGrader {
  static GradeResult? grade({
    required InteractiveQuestion question,
    required AnswerValue? answer,
  }) {
    final key = question.correctKey;
    if (key == null || answer == null || answer.isEmpty) return null;

    final explanation = question.explanation ?? '';
    final correct = switch (question.type) {
      LawGameQuestionType.multipleChoice ||
      LawGameQuestionType.trueFalse ||
      LawGameQuestionType.scenario =>
        answer is OptionAnswer &&
            answer.optionId == _asInt(key['optionId'] ?? key['correctOptionId']),
      LawGameQuestionType.multiSelect =>
        answer is MultiOptionAnswer &&
            _sameIntSet(answer.optionIds, _asIntList(key['optionIds'])),
      LawGameQuestionType.dial || LawGameQuestionType.slider =>
        answer is NumberAnswer &&
            (answer.value - _asDouble(key['correctValue'] ?? key['selected']))
                    .abs() <=
                _asDouble(key['tolerance'], fallback: 0),
      LawGameQuestionType.fillBlank =>
        answer is TextAnswer &&
            _normalize(answer.value) ==
                _normalize('${key['correct'] ?? key['text'] ?? ''}'),
      LawGameQuestionType.ranking || LawGameQuestionType.ordering =>
        answer is OrderedIdsAnswer &&
            _listEq(answer.orderedIds, _asStringList(key['correctOrder'])),
      LawGameQuestionType.matching =>
        answer is MatchingAnswer &&
            _mapEq(answer.pairs, _asStringMap(key['pairs'] ?? key['correctPairs'])),
      LawGameQuestionType.findMistake =>
        answer is SegmentAnswer &&
            answer.segmentId == '${key['segmentId'] ?? key['mistakeId'] ?? ''}',
      LawGameQuestionType.memoryMatch =>
        answer is MemoryPairsAnswer &&
            _sameStringSet(
              answer.matchedPairIds,
              _asStringList(key['matchedPairIds'] ?? key['pairIds']),
            ),
    };

    return GradeResult(isCorrect: correct, explanation: explanation);
  }

  static String _normalize(String value) =>
      value.trim().replaceAll('ي', 'ی').replaceAll('ك', 'ک');

  static bool _listEq(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static bool _mapEq(Map<String, String> a, Map<String, String> b) {
    if (a.length != b.length) return false;
    for (final entry in a.entries) {
      if (b[entry.key] != entry.value) return false;
    }
    return true;
  }

  static bool _sameIntSet(List<int> a, List<int> b) {
    final sa = {...a};
    final sb = {...b};
    return sa.length == sb.length && sa.containsAll(sb);
  }

  static bool _sameStringSet(List<String> a, List<String> b) {
    final sa = {...a};
    final sb = {...b};
    return sa.length == sb.length && sa.containsAll(sb);
  }

  static int _asInt(Object? value, {int fallback = 0}) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static double _asDouble(Object? value, {double fallback = 0}) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static List<int> _asIntList(Object? value) {
    if (value is! List) return const [];
    return value.map(_asInt).toList();
  }

  static List<String> _asStringList(Object? value) {
    if (value is! List) return const [];
    return value.map((e) => '$e').toList();
  }

  static Map<String, String> _asStringMap(Object? value) {
    if (value is! Map) return const {};
    return value.map((k, v) => MapEntry('$k', '$v'));
  }
}
