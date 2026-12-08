import 'dart:async';

import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/network/api_client.dart';
import 'package:parlink/features/virtual_session/domain/virtual_session_interaction_models.dart';
import 'package:parlink/features/virtual_session/domain/virtual_session_model.dart';

/// دسترسی کلاینت شهروند به جلسات مجازی حوزه و جلسات من.
class VirtualSessionsRepository {
  VirtualSessionsRepository({ApiClient? apiClient})
      : _api = apiClient ?? AppServices.apiClient;

  final ApiClient _api;

  static const Duration _timeout = Duration(seconds: 8);

  /// فهرست جلسات حوزه بیننده یا شورای شهر — جلسات زنده اول، سپس زمان‌بندی‌شده.
  Future<List<VirtualSessionItem>> fetchFeed({
    int? repUserId,
    bool isCouncil = false,
    int? cityId,
  }) async {
    String query;
    if (isCouncil) {
      query = '?scope=council${cityId != null && cityId > 0 ? '&cityId=$cityId' : ''}';
    } else if (repUserId != null) {
      query = '?repUserId=$repUserId';
    } else {
      query = '?scope=parliament';
    }
    final data = await _api.get('/api/virtual-sessions$query').timeout(_timeout);
    final list = data['sessions'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(VirtualSessionItem.fromJson)
        .toList(growable: false);
  }

  /// جلساتی که کاربر جاری عضو آن‌هاست.
  Future<List<VirtualSessionItem>> fetchMine() async {
    final data = await _api.get('/api/virtual-sessions/mine').timeout(_timeout);
    final list = data['sessions'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(VirtualSessionItem.fromJson)
        .toList(growable: false);
  }

  /// دریافت جزئیات غنی‌شده یک جلسه مشخص.
  Future<VirtualSessionItem> fetchSession(int id) async {
    final data = await _api.get('/api/virtual-sessions/$id').timeout(_timeout);
    final raw = data['session'] as Map<String, dynamic>? ?? const {};
    return VirtualSessionItem.fromJson(raw);
  }

  /// ثبت یا لغو یادآوری برای جلسه زمان‌بندی‌شده.
  Future<bool> toggleReminder(int id) async {
    final data = await _api
        .post('/api/virtual-sessions/$id/reminder')
        .timeout(_timeout);
    return data['reminded'] == true;
  }

  /// ورود به جلسه زنده و دریافت اطلاعات جلسه + توکن LiveKit.
  Future<Map<String, dynamic>> join(int id) async {
    final data = await _api
        .post('/api/virtual-sessions/$id/join')
        .timeout(_timeout);
    return data;
  }

  /// خروج از جلسه.
  Future<void> leave(int id) async {
    await _api.post('/api/virtual-sessions/$id/leave').timeout(_timeout);
  }

  /// دریافت پیام‌های گفتگوی زنده جلسه.
  Future<List<VirtualSessionChatMessage>> fetchMessages(
    int sessionId, {
    int limit = 50,
    int afterId = 0,
  }) async {
    final data = await _api
        .get('/api/virtual-sessions/$sessionId/messages?limit=$limit&afterId=$afterId')
        .timeout(_timeout);
    final list = data['messages'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(VirtualSessionChatMessage.fromJson)
        .toList();
  }

  /// ارسال پیام جدید در گفتگوی زنده.
  Future<VirtualSessionChatMessage> sendMessage(int sessionId, String text) async {
    final data = await _api
        .post('/api/virtual-sessions/$sessionId/messages', body: {'message': text})
        .timeout(_timeout);
    final raw = data['message'] as Map<String, dynamic>? ?? const {};
    return VirtualSessionChatMessage.fromJson(raw);
  }

  /// دریافت پرسش‌های ثبت‌شده جلسه.
  Future<List<VirtualSessionQuestionItem>> fetchQuestions(int sessionId) async {
    final data = await _api
        .get('/api/virtual-sessions/$sessionId/questions')
        .timeout(_timeout);
    final list = data['questions'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map<String, dynamic>>()
        .map(VirtualSessionQuestionItem.fromJson)
        .toList();
  }

  /// ثبت پرسش جدید توسط شهروند.
  Future<Map<String, dynamic>> askQuestion(int sessionId, String text) async {
    final data = await _api
        .post('/api/virtual-sessions/$sessionId/questions', body: {'question': text})
        .timeout(_timeout);
    return data;
  }

  /// لایک یا لغو لایک یک پرسش.
  Future<Map<String, dynamic>> toggleQuestionLike(int questionId) async {
    final data = await _api
        .post('/api/virtual-sessions/questions/$questionId/like')
        .timeout(_timeout);
    return data;
  }
}
