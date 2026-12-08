class RepVoteStance {
  const RepVoteStance({
    required this.id,
    required this.repUserId,
    required this.entryType,
    required this.title,
    this.body,
    this.voteResult,
    this.stageLabel,
    this.sourceLabel,
    this.sourceUrl,
    this.actionLabel,
    this.publishedAt,
    this.createdAt,
  });

  final int id;
  final int repUserId;

  /// `vote` | `stance`
  final String entryType;
  final String title;
  final String? body;

  /// `for` | `against` | `abstain` | `unavailable`
  final String? voteResult;
  final String? stageLabel;
  final String? sourceLabel;
  final String? sourceUrl;
  final String? actionLabel;
  final String? publishedAt;
  final String? createdAt;

  bool get isVote => entryType == 'vote';
  bool get isStance => entryType == 'stance';

  String get typeLabel => isVote ? 'رأی ثبت‌شده' : 'موضع‌گیری';

  String get voteResultLabel {
    switch (voteResult) {
      case 'for':
        return 'موافق';
      case 'against':
        return 'مخالف';
      case 'abstain':
        return 'ممتنع';
      case 'unavailable':
        return 'در دسترس نیست';
      default:
        return '—';
    }
  }

  factory RepVoteStance.fromJson(Map<String, dynamic> json) {
    return RepVoteStance(
      id: _asInt(json['id']),
      repUserId: _asInt(json['repUserId'] ?? json['rep_user_id']),
      entryType: (json['entryType'] ?? json['entry_type'] ?? 'vote') as String,
      title: (json['title'] as String?) ?? '',
      body: (json['body'] ?? json['description']) as String?,
      voteResult: (json['voteResult'] ?? json['vote_result']) as String?,
      stageLabel: (json['stageLabel'] ?? json['stage_label']) as String?,
      sourceLabel: (json['sourceLabel'] ?? json['source_label']) as String?,
      sourceUrl: (json['sourceUrl'] ?? json['source_url']) as String?,
      actionLabel: (json['actionLabel'] ?? json['action_label']) as String?,
      publishedAt: (json['publishedAt'] ?? json['published_at']) as String?,
      createdAt: (json['createdAt'] ?? json['created_at']) as String?,
    );
  }

  static int _asInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    return int.tryParse('$v') ?? 0;
  }
}
