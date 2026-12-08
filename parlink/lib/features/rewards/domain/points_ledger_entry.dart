class PointsLedgerEntry {
  const PointsLedgerEntry({
    required this.id,
    required this.delta,
    required this.balanceAfter,
    required this.reason,
    required this.label,
    required this.createdAt,
    this.refType,
    this.refId,
  });

  final int id;
  final int delta;
  final int balanceAfter;
  final String reason;
  final String label;
  final String createdAt;
  final String? refType;
  final String? refId;

  factory PointsLedgerEntry.fromJson(Map<String, dynamic> json) {
    return PointsLedgerEntry(
      id: (json['id'] as num?)?.toInt() ?? 0,
      delta: (json['delta'] as num?)?.toInt() ?? 0,
      balanceAfter: (json['balanceAfter'] as num?)?.toInt() ?? 0,
      reason: (json['reason'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      createdAt: (json['createdAt'] ?? '').toString(),
      refType: json['refType']?.toString(),
      refId: json['refId']?.toString(),
    );
  }

  bool get isCredit => delta > 0;
  bool get isDebit => delta < 0;
}
