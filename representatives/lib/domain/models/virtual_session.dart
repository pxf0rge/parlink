/// جلسه مجازی یک‌به‌چند (نماینده ↔ مردم حوزه).
class VirtualSession {
  const VirtualSession({
    required this.id,
    required this.repUserId,
    required this.repName,
    this.repAvatar,
    required this.title,
    this.description,
    this.electoralDistrict,
    required this.status,
    this.scheduledAt,
    this.startedAt,
    this.endedAt,
    this.maxParticipants,
    this.liveParticipants = 0,
    this.totalParticipants = 0,
    this.peakParticipants = 0,
    this.recordingUrl,
    this.joinedByMe = false,
    this.remindedByMe = false,
    this.createdAt = '',
  });

  final int id;
  final int repUserId;
  final String repName;
  final String? repAvatar;
  final String title;
  final String? description;
  final String? electoralDistrict;
  final String status; // scheduled, live, ended, cancelled
  final String? scheduledAt;
  final String? startedAt;
  final String? endedAt;
  final int? maxParticipants;
  final int liveParticipants;
  final int totalParticipants;
  final int peakParticipants;
  final String? recordingUrl;
  final bool joinedByMe;
  final bool remindedByMe;
  final String createdAt;

  bool get isLive => status == 'live';
  bool get isScheduled => status == 'scheduled';
  bool get isEnded => status == 'ended';
  bool get isCancelled => status == 'cancelled';

  /// برچسب وضعیت فارسی.
  String get statusLabel => switch (status) {
        'live' => 'در حال پخش',
        'scheduled' => 'زمان‌بندی‌شده',
        'ended' => 'پایان‌یافته',
        'cancelled' => 'لغو‌شده',
        _ => status,
      };

  VirtualSession copyWith({
    String? status,
    int? liveParticipants,
    int? totalParticipants,
    int? peakParticipants,
    String? recordingUrl,
  }) {
    return VirtualSession(
      id: id,
      repUserId: repUserId,
      repName: repName,
      repAvatar: repAvatar,
      title: title,
      description: description,
      electoralDistrict: electoralDistrict,
      status: status ?? this.status,
      scheduledAt: scheduledAt,
      startedAt: startedAt,
      endedAt: endedAt,
      maxParticipants: maxParticipants,
      liveParticipants: liveParticipants ?? this.liveParticipants,
      totalParticipants: totalParticipants ?? this.totalParticipants,
      peakParticipants: peakParticipants ?? this.peakParticipants,
      recordingUrl: recordingUrl ?? this.recordingUrl,
      joinedByMe: joinedByMe,
      remindedByMe: remindedByMe,
      createdAt: createdAt,
    );
  }

  factory VirtualSession.fromJson(Map<String, dynamic> j) {
    return VirtualSession(
      id: (j['id'] as num?)?.toInt() ?? 0,
      repUserId: (j['repUserId'] as num?)?.toInt() ?? 0,
      repName: (j['repName'] ?? '').toString(),
      repAvatar: j['repAvatar']?.toString(),
      title: (j['title'] ?? '').toString(),
      description: j['description']?.toString(),
      electoralDistrict: j['electoralDistrict']?.toString(),
      status: (j['status'] ?? 'scheduled').toString(),
      scheduledAt: j['scheduledAt']?.toString(),
      startedAt: j['startedAt']?.toString(),
      endedAt: j['endedAt']?.toString(),
      maxParticipants: (j['maxParticipants'] as num?)?.toInt(),
      liveParticipants: (j['liveParticipants'] as num?)?.toInt() ?? 0,
      totalParticipants: (j['totalParticipants'] as num?)?.toInt() ?? 0,
      peakParticipants: (j['peakParticipants'] as num?)?.toInt() ?? 0,
      recordingUrl: j['recordingUrl']?.toString(),
      joinedByMe: j['joinedByMe'] == true,
      remindedByMe: j['remindedByMe'] == true,
      createdAt: (j['createdAt'] ?? '').toString(),
    );
  }
}
