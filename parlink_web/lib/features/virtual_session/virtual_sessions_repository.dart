import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/features/virtual_session/virtual_session_interaction_models.dart';
import 'package:parlink_web/features/virtual_session/virtual_session_models.dart';

/// مخزن داده جلسات مجازی شهروندان.
class VirtualSessionsRepository {
  VirtualSessionsRepository({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  /// دریافت فهرست جلسات حوزه انتخابیه بیننده (جلسات زنده در صدر).
  Future<List<VirtualSessionItem>> fetchFeed() async {
    final data = await _client.get('/api/virtual-sessions');
    final rawList = data['sessions'] as List<dynamic>? ?? const [];
    return rawList
        .whereType<Map>()
        .map((m) => VirtualSessionItem.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  /// دریافت جلساتی که کاربر در آن‌ها عضو شده یا یادآوری تعیین کرده است.
  Future<List<VirtualSessionItem>> fetchMine() async {
    final data = await _client.get('/api/virtual-sessions/mine');
    final rawList = data['sessions'] as List<dynamic>? ?? const [];
    return rawList
        .whereType<Map>()
        .map((m) => VirtualSessionItem.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  /// دریافت اطلاعات یک جلسه مشخص با شناسه.
  Future<VirtualSessionItem> fetchSession(int id) async {
    final data = await _client.get('/api/virtual-sessions/$id');
    final raw = data['session'] as Map? ?? const {};
    return VirtualSessionItem.fromJson(Map<String, dynamic>.from(raw));
  }

  /// تغییر وضعیت یادآوری جلسه (فعال / غیرفعال).
  Future<bool> toggleReminder(int id) async {
    final data = await _client.post('/api/virtual-sessions/$id/reminder');
    if (data['reminded'] is bool) {
      return data['reminded'] as bool;
    }
    return false;
  }

  /// پیوستن به جلسه زنده و دریافت اطلاعات نشست و توکن اتصال.
  Future<Map<String, dynamic>> join(int id) async {
    final data = await _client.post('/api/virtual-sessions/$id/join');
    return data;
  }

  /// خروج از جلسه.
  Future<void> leave(int id) async {
    await _client.post('/api/virtual-sessions/$id/leave');
  }

  /// دریافت پیام‌های گفتگوی زنده جلسه.
  Future<List<VirtualSessionChatMessage>> fetchMessages(
    int sessionId, {
    int limit = 50,
    int afterId = 0,
  }) async {
    final data = await _client.get('/api/virtual-sessions/$sessionId/messages?limit=$limit&afterId=$afterId');
    final list = data['messages'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map>()
        .map((m) => VirtualSessionChatMessage.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  /// ارسال پیام جدید در گفتگوی زنده.
  Future<VirtualSessionChatMessage> sendMessage(int sessionId, String text) async {
    final data = await _client.post('/api/virtual-sessions/$sessionId/messages', body: {'message': text});
    final raw = data['message'] as Map? ?? const {};
    return VirtualSessionChatMessage.fromJson(Map<String, dynamic>.from(raw));
  }

  /// دریافت پرسش‌های ثبت‌شده جلسه.
  Future<List<VirtualSessionQuestionItem>> fetchQuestions(int sessionId) async {
    final data = await _client.get('/api/virtual-sessions/$sessionId/questions');
    final list = data['questions'] as List<dynamic>? ?? const [];
    return list
        .whereType<Map>()
        .map((q) => VirtualSessionQuestionItem.fromJson(Map<String, dynamic>.from(q)))
        .toList();
  }

  /// ثبت پرسش جدید توسط شهروند.
  Future<Map<String, dynamic>> askQuestion(int sessionId, String text) async {
    final data = await _client.post('/api/virtual-sessions/$sessionId/questions', body: {'question': text});
    return data;
  }

  /// لایک یا لغو لایک یک پرسش.
  Future<Map<String, dynamic>> toggleQuestionLike(int questionId) async {
    final data = await _client.post('/api/virtual-sessions/questions/$questionId/like');
    return data;
  }
}
