import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/network/api_client.dart';
import 'package:parlink/features/law_game/domain/answer_value.dart';
import 'package:parlink/features/law_game/domain/interactive_question.dart';
import 'package:parlink/features/law_game/domain/law_game_models.dart';

class LawGameRepository {
  LawGameRepository({ApiClient? apiClient})
      : _api = apiClient ?? AppServices.apiClient;

  final ApiClient _api;

  Future<LawGameOverview> fetchOverview() async {
    final data = await _api.get('/api/law-game');
    return LawGameOverview.fromJson(data);
  }

  Future<LawGameCategoryDetail> fetchCategory(int id) async {
    final data = await _api.get('/api/law-game/categories/$id');
    return LawGameCategoryDetail.fromJson(data);
  }

  Future<LawGameLevelDetail> fetchLevel(int id) async {
    final data = await _api.get('/api/law-game/levels/$id');
    return LawGameLevelDetail.fromJson(data);
  }

  Future<LawGameCheckResult> checkAnswer({
    required int levelId,
    required InteractiveQuestion question,
    required AnswerValue answer,
  }) async {
    final data = await _api.post(
      '/api/law-game/levels/$levelId/check',
      body: {
        'questionId': question.id,
        'type': question.type.key,
        'value': answer.toJson(),
      },
    );
    return LawGameCheckResult.fromJson(data);
  }

  Future<LawGameSubmitResult> submitAnswers({
    required int levelId,
    required String phase,
    required Map<int, AnswerValue?> answers,
    required Map<int, InteractiveQuestion> questions,
  }) async {
    final payload = <Map<String, dynamic>>[];
    for (final entry in answers.entries) {
      final value = entry.value;
      if (value == null || value.isEmpty) continue;
      final question = questions[entry.key];
      payload.add({
        'questionId': entry.key,
        'type': question?.type.key ?? 'multiple_choice',
        'value': value.toJson(),
      });
    }

    final data = await _api.post(
      '/api/law-game/levels/$levelId/submit',
      body: {
        'phase': phase,
        'answers': payload,
      },
    );
    return LawGameSubmitResult.fromJson(data);
  }
}
