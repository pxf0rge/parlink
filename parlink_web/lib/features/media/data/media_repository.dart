import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/features/media/domain/media_models.dart';

class MediaRepository {
  MediaRepository({ApiClient? apiClient}) : _api = apiClient ?? ApiClient();

  final ApiClient _api;

  Future<List<MediaOrganization>> fetchVerified() async {
    final data = await _api.get('/api/media', skipAuth: true);
    final list = data['media'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(MediaOrganization.fromJson)
        .toList();
  }

  Future<({MediaOrganization organization, List<MediaPost> posts})> fetchDetail(
    int remoteId,
  ) async {
    final data = await _api.get('/api/media/$remoteId');
    final orgJson = data['media'] as Map<String, dynamic>? ?? const {};
    final postsRaw = orgJson['posts'] as List<dynamic>? ?? const [];
    final org = MediaOrganization.fromJson(orgJson);
    final posts = postsRaw
        .whereType<Map<String, dynamic>>()
        .map((p) => MediaPost.fromJson(p, org))
        .toList();
    return (organization: org, posts: posts);
  }

  Future<void> toggleLike(int postId, bool currentLiked) async {
    if (currentLiked) {
      await _api.delete('/api/media/posts/$postId/like');
    } else {
      await _api.post('/api/media/posts/$postId/like');
    }
  }
}
