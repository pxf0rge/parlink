import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/network/api_client.dart';
import 'package:parlink/features/home/presentation/models/home_models.dart';

class HomeRepository {
  HomeRepository({ApiClient? apiClient}) : _api = apiClient ?? AppServices.apiClient;

  final ApiClient _api;

  Future<HomePayload> fetchHome() async {
    final data = await _api.get('/api/home');
    return HomePayload.fromJson(data);
  }

  Future<FeedPreferences> fetchPreferences() async {
    final data = await _api.get('/api/home/preferences');
    return FeedPreferences.fromJson(
      data['preferences'] as Map<String, dynamic>? ?? {},
    );
  }

  Future<FeedPreferences> updatePreferences(FeedPreferences prefs) async {
    final data = await _api.patch('/api/home/preferences', body: prefs.toJson());
    return FeedPreferences.fromJson(
      data['preferences'] as Map<String, dynamic>? ?? {},
    );
  }
}
