import 'package:flutter_test/flutter_test.dart';
import 'package:parlink/features/law_game/domain/answer_value.dart';
import 'package:parlink/features/law_game/domain/interactive_question.dart';
import 'package:parlink/features/law_game/domain/law_game_models.dart';
import 'package:parlink/features/law_game/domain/local_question_grader.dart';
import 'package:parlink/features/law_game/domain/question_type.dart';
import 'package:parlink/features/law_game/engine/demo/law_game_demo_questions.dart';
import 'package:parlink/features/law_game/engine/question_renderer_registry.dart';

void main() {
  group('QuestionRendererRegistry', () {
    final registry = QuestionRendererRegistry.standard();

    test('همه ۱۲ نوع سؤال ثبت شده‌اند', () {
      expect(registry.supportedTypes, hasLength(LawGameQuestionType.values.length));
      for (final type in LawGameQuestionType.values) {
        expect(registry.supports(type), isTrue, reason: type.key);
      }
    });
  });

  group('LocalQuestionGrader', () {
    test('MCQ درست را تشخیص می‌دهد', () {
      final q = InteractiveQuestion(
        id: 1,
        type: LawGameQuestionType.multipleChoice,
        prompt: '?',
        options: const [
          LawGameQuestionOption(id: 1, label: 'A'),
          LawGameQuestionOption(id: 2, label: 'B'),
        ],
        correctKey: const {'optionId': 2},
      );
      final ok = LocalQuestionGrader.grade(
        question: q,
        answer: const OptionAnswer(2),
      );
      final bad = LocalQuestionGrader.grade(
        question: q,
        answer: const OptionAnswer(1),
      );
      expect(ok?.isCorrect, isTrue);
      expect(bad?.isCorrect, isFalse);
    });

    test('dial با tolerance درست کار می‌کند', () {
      final q = InteractiveQuestion(
        id: 2,
        type: LawGameQuestionType.dial,
        prompt: '?',
        payload: const {'min': 0, 'max': 20},
        correctKey: const {'correctValue': 10, 'tolerance': 0},
      );
      expect(
        LocalQuestionGrader.grade(question: q, answer: const NumberAnswer(10))
            ?.isCorrect,
        isTrue,
      );
      expect(
        LocalQuestionGrader.grade(question: q, answer: const NumberAnswer(11))
            ?.isCorrect,
        isFalse,
      );
    });

    test('نمونه‌های دمو همگی correctKey دارند', () {
      for (final q in LawGameDemoQuestions.all()) {
        expect(q.correctKey, isNotNull, reason: q.type.key);
      }
    });
  });

  test('LawGameQuestion.fromJson type پیش‌فرض multiple_choice دارد', () {
    final q = LawGameQuestion.fromJson({
      'id': 7,
      'text': 'سؤال',
      'options': [
        {'id': 1, 'label': 'الف'},
      ],
    });
    expect(q.type, 'multiple_choice');
    expect(InteractiveQuestion.fromApi(q).type, LawGameQuestionType.multipleChoice);
  });
}
