import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/network/api_client.dart';
import 'package:parlink/features/meetings/domain/models/meeting_models.dart';

class MeetingsRepository {
  MeetingsRepository({ApiClient? apiClient})
      : _api = apiClient ?? AppServices.apiClient;

  final ApiClient _api;
  static const Duration _timeout = Duration(seconds: 12);

  Future<List<MeetingItem>> fetchMine() async {
    try {
      final res = await _api.get('/api/meetings/mine').timeout(_timeout);
      final list = (res['data'] ?? res['meetings']) as List<dynamic>? ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(MeetingItem.fromJson)
          .toList();
    } catch (_) {
      // Fallback demo items if backend unreachable or empty in demo
      return _demoMeetings;
    }
  }

  Future<({bool hasPending, MeetingItem? pendingMeeting})> checkPending({
    int? repUserId,
  }) async {
    try {
      final query = repUserId != null && repUserId > 0
          ? '?rep_user_id=$repUserId'
          : '';
      final res = await _api.get('/api/meetings/check-pending$query').timeout(_timeout);
      final data = (res['data'] as Map<String, dynamic>?) ?? {};
      final hasPending = data['has_pending'] == true;
      final pendingRaw = data['pending_meeting'] as Map<String, dynamic>?;
      final pending =
          pendingRaw != null ? MeetingItem.fromJson(pendingRaw) : null;
      return (hasPending: hasPending, pendingMeeting: pending);
    } catch (_) {
      final list = await fetchMine();
      final pending =
          list.where((m) => m.status == MeetingStatus.pending).firstOrNull;
      return (hasPending: pending != null, pendingMeeting: pending);
    }
  }

  Future<MeetingItem> fetchById(int id) async {
    final res = await _api.get('/api/meetings/$id').timeout(_timeout);
    final data = (res['data'] ?? res['meeting']) as Map<String, dynamic>? ?? {};
    return MeetingItem.fromJson(data);
  }

  Future<MeetingItem> createRequest({
    required MeetingMethod method,
    required String subject,
    String? note,
    String? preferredDay,
    String? preferredSlot,
    String? attachmentUrl,
    int repUserId = 1,
  }) async {
    final res = await _api.post(
      '/api/meetings',
      body: {
        'method': method.value,
        'subject': subject,
        if (note != null && note.isNotEmpty) 'note': note,
        if (preferredDay != null) 'meeting_day': preferredDay,
        if (preferredSlot != null) 'meeting_slot': preferredSlot,
        if (attachmentUrl != null) 'attachment_url': attachmentUrl,
        'rep_user_id': repUserId,
      },
    ).timeout(_timeout);
    final data = (res['data'] ?? res['meeting']) as Map<String, dynamic>? ?? {};
    return MeetingItem.fromJson(data);
  }

  Future<MeetingItem> acceptOffer(int id) async {
    final res = await _api.post('/api/meetings/$id/accept-offer').timeout(_timeout);
    final data = (res['data'] ?? res['meeting']) as Map<String, dynamic>? ?? {};
    return MeetingItem.fromJson(data);
  }

  Future<MeetingItem> reschedule({
    required int id,
    required String reason,
    String? newDay,
    String? newSlot,
  }) async {
    final res = await _api.post(
      '/api/meetings/$id/reschedule',
      body: {
        'reason': reason,
        if (newDay != null) 'meeting_day': newDay,
        if (newSlot != null) 'meeting_slot': newSlot,
      },
    ).timeout(_timeout);
    final data = (res['data'] ?? res['meeting']) as Map<String, dynamic>? ?? {};
    return MeetingItem.fromJson(data);
  }

  Future<MeetingItem> cancel({
    required int id,
    required String reason,
  }) async {
    final res = await _api.post(
      '/api/meetings/$id/cancel',
      body: {'reason': reason},
    ).timeout(_timeout);
    final data = (res['data'] ?? res['meeting']) as Map<String, dynamic>? ?? {};
    return MeetingItem.fromJson(data);
  }

  static const List<MeetingItem> _demoMeetings = [
    MeetingItem(
      id: 1,
      requestNumber: '۲۴۸۱',
      method: MeetingMethod.inPerson,
      status: MeetingStatus.confirmed,
      subject: 'پیگیری احداث زیرگذر بلوار کشاورز و پل عابر',
      meetingDay: '۱۴۰۵/۰۷/۱۵',
      meetingSlot: '۱۰:۳۰ - ۱۱:۳۰',
      coordinatorName: 'مهندس احمدی (مسئول دفتر)',
      coordinatorPhone: '۰۲۱-۳۹۹۳۱',
      locationAddress: 'تهران، بهارستان، ساختمان مراجعات مردمی، سالن شماره ۲',
      repName: 'دکتر مریم راد',
      logs: [
        MeetingLogItem(id: 1, action: 'created', description: 'ثبت درخواست توسط شهروند'),
        MeetingLogItem(id: 2, action: 'offer_accepted', description: 'تأیید نهایی زمان جلسه توسط طرفین'),
      ],
    ),
    MeetingItem(
      id: 2,
      requestNumber: '۲۴۸۲',
      method: MeetingMethod.online,
      status: MeetingStatus.awaitingUser,
      subject: 'بررسی راهکارهای حمایت از استارتاپ‌های فناور استان',
      meetingDay: '۱۴۰۵/۰۷/۱۸',
      meetingSlot: '۱۵:۰۰ - ۱۵:۴۵',
      offeredDay: '۱۴۰۵/۰۷/۱۹',
      offeredSlot: '۱۶:۳۰ - ۱۷:۱۵',
      deadlineAt: 'تا ۱۲ ساعت آینده',
      onlineLobbyRoom: 'lobby-2482',
      repName: 'دکتر مریم راد',
      logs: [
        MeetingLogItem(id: 1, action: 'created', description: 'ثبت درخواست ملاقات آنلاین'),
        MeetingLogItem(id: 2, action: 'slot_offered', description: 'دفتر نماینده زمان جایگزین پیشنهاد داد'),
      ],
    ),
    MeetingItem(
      id: 3,
      requestNumber: '۲۴۸۳',
      method: MeetingMethod.phone,
      status: MeetingStatus.pending,
      subject: 'ارائه گزارش تخلف زیست‌محیطی در شهرک صنعتی',
      meetingDay: '۱۴۰۵/۰۷/۲۱',
      meetingSlot: '۰۹:۰۰ - ۰۹:۳۰',
      repName: 'دکتر مریم راد',
      logs: [
        MeetingLogItem(id: 1, action: 'created', description: 'در حال بررسی توسط دفتر ارتباطات'),
      ],
    ),
  ];
}
