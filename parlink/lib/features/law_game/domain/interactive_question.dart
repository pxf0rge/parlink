import 'package:parlink/features/law_game/domain/law_game_models.dart';
import 'package:parlink/features/law_game/domain/question_type.dart';

/// مدل یکپارچه سؤال برای موتور تعامل (مستقل از جزئیات API قدیمی).
class InteractiveQuestion {
  const InteractiveQuestion({
    required this.id,
    required this.type,
    required this.prompt,
    this.help,
    this.explanation,
    this.options = const [],
    this.payload = const {},
    this.difficulty = 1,
    this.baseXp = 10,
    this.lawName,
    this.lawArticle,
    this.sourceNote,
    this.correctKey,
  });

  factory InteractiveQuestion.fromApi(LawGameQuestion question) {
    final type = LawGameQuestionType.fromKey(question.type);
    final payload = Map<String, dynamic>.from(question.payload);
    if (question.options.isNotEmpty && !payload.containsKey('options')) {
      payload['options'] = question.options
          .map((o) => {'id': o.id, 'label': o.label})
          .toList();
    }
    return InteractiveQuestion(
      id: question.id,
      type: type,
      prompt: question.text,
      help: question.help,
      explanation: question.explanation,
      options: question.options,
      payload: payload,
      difficulty: question.difficulty,
      baseXp: question.baseXp,
      lawName: question.lawName,
      lawArticle: question.lawArticle,
      sourceNote: question.sourceNote,
      correctKey: question.correctKey,
    );
  }

  final int id;
  final LawGameQuestionType type;
  final String prompt;
  final String? help;
  final String? explanation;
  final List<LawGameQuestionOption> options;
  final Map<String, dynamic> payload;
  final int difficulty;
  final int baseXp;
  final String? lawName;
  final String? lawArticle;
  final String? sourceNote;

  /// فقط برای دمو/پیش‌نمایش محلی — از GET سرور نباید بیاید.
  final Map<String, dynamic>? correctKey;

  List<LawGameQuestionOption> get effectiveOptions {
    if (options.isNotEmpty) return options;
    final raw = payload['options'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map(
          (e) => LawGameQuestionOption(
            id: _asInt(e['id']),
            label: '${e['label'] ?? ''}',
          ),
        )
        .toList();
  }
}

int _asInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}
