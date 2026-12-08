import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/network/api_client.dart';
import 'package:parlink/features/laws/domain/models/law.dart';

class LawsRepository {
  LawsRepository({ApiClient? apiClient}) : _api = apiClient ?? AppServices.apiClient;

  final ApiClient _api;

  Future<LawListResult> fetchLaws({int page = 1, String? query}) async {
    final params = <String, String>{
      'page': '$page',
      'perPage': '20',
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
    };
    final queryString = params.entries
        .map((e) => '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}')
        .join('&');
    final data = await _api.get('/api/laws?$queryString');
    return LawListResult.fromJson(data);
  }

  Future<LawDetail> fetchLaw(int id) async {
    final data = await _api.get('/api/laws/$id');
    return LawDetail.fromJson(data['law'] as Map<String, dynamic>? ?? {});
  }
}
