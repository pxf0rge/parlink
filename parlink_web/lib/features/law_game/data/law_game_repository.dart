import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/features/law_game/domain/law_game_models.dart';

class LawGameRepository {
  LawGameRepository({ApiClient? apiClient}) : _api = apiClient ?? ApiClient();

  final ApiClient _api;

  Future<LawGameOverview> fetchOverview() async {
    final data = await _api.get('/api/law-game');
    return LawGameOverview.fromJson(data);
  }

  Future<LawGameCategoryDetail> fetchCategory(int id) async {
    final data = await _api.get('/api/law-game/categories/$id');
    return LawGameCategoryDetail.fromJson(data);
  }
}
