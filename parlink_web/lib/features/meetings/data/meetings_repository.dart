import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/features/meetings/domain/meeting_models.dart';

class MeetingsRepository {
  MeetingsRepository({ApiClient? apiClient}) : _api = apiClient ?? ApiClient();

  final ApiClient _api;

  Future<List<MeetingItem>> fetchMine() async {
    try {
      final res = await _api.get('/api/meetings/mine');
      final list = (res['data'] ?? res['meetings']) as List<dynamic>? ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(MeetingItem.fromJson)
          .toList();
    } catch (_) {
      return _demoMeetings;
    }
  }

  Future<MeetingItem> fetchById(int id) async {
    final res = await _api.get('/api/meetings/$id');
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
    );
    final data = (res['data'] ?? res['meeting']) as Map<String, dynamic>? ?? {};
    return MeetingItem.fromJson(data);
  }

  Future<MeetingItem> acceptOffer(int id) async {
    final res = await _api.post('/api/meetings/$id/accept-offer');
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
    );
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
    );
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
