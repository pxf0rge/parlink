class LawSummary {
  const LawSummary({
    required this.id,
    required this.sourceId,
    required this.title,
    this.titleRaw,
    this.subject,
    this.approvalDateJalali,
    this.announcementDateJalali,
    this.approvingAuthority,
    this.status,
    this.summary,
    this.isRewritten = false,
  });

  factory LawSummary.fromJson(Map<String, dynamic> json) {
    return LawSummary(
      id: _asInt(json['id']),
      sourceId: json['sourceId']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      titleRaw: json['titleRaw'] as String?,
      subject: json['subject'] as String?,
      approvalDateJalali: json['approvalDateJalali'] as String?,
      announcementDateJalali: json['announcementDateJalali'] as String?,
      approvingAuthority: json['approvingAuthority'] as String?,
      status: json['status'] as String?,
      summary: json['summary'] as String?,
      isRewritten: json['isRewritten'] == true,
    );
  }

  static int _asInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  final int id;
  final String sourceId;

  /// Display title (روان‌شده after rewrite).
  final String title;

  /// Official scraped title when different from [title].
  final String? titleRaw;
  final String? subject;
  final String? approvalDateJalali;
  final String? announcementDateJalali;
  final String? approvingAuthority;
  final String? status;
  final String? summary;
  final bool isRewritten;
}

class LawDetail extends LawSummary {
  const LawDetail({
    required super.id,
    required super.sourceId,
    required super.title,
    super.titleRaw,
    super.subject,
    super.approvalDateJalali,
    super.announcementDateJalali,
    super.approvingAuthority,
    super.status,
    super.summary,
    super.isRewritten = false,
    this.announcementNumber,
    this.gazetteNumber,
    this.bodyText = '',
    this.bodyTextRaw,
    this.sourceUrl,
    this.printUrl,
  });

  factory LawDetail.fromJson(Map<String, dynamic> json) {
    return LawDetail(
      id: LawSummary._asInt(json['id']),
      sourceId: json['sourceId']?.toString() ?? '',
      title: json['title'] as String? ?? '',
      titleRaw: json['titleRaw'] as String?,
      subject: json['subject'] as String?,
      approvalDateJalali: json['approvalDateJalali'] as String?,
      announcementDateJalali: json['announcementDateJalali'] as String?,
      approvingAuthority: json['approvingAuthority'] as String?,
      status: json['status'] as String?,
      summary: json['summary'] as String?,
      isRewritten: json['isRewritten'] == true,
      announcementNumber: json['announcementNumber'] as String?,
      gazetteNumber: json['gazetteNumber'] as String?,
      bodyText: json['bodyText'] as String? ?? '',
      bodyTextRaw: json['bodyTextRaw'] as String?,
      sourceUrl: json['sourceUrl'] as String?,
      printUrl: json['printUrl'] as String?,
    );
  }

  final String? announcementNumber;
  final String? gazetteNumber;

  /// Plain-language (روان‌شده) body from AI rewrite.
  final String bodyText;

  /// Official scraped text (optional).
  final String? bodyTextRaw;
  final String? sourceUrl;
  final String? printUrl;

  /// Parsed sections from the structured rewrite format.
  LawRewrittenSections get rewrittenSections =>
      LawRewrittenSections.parse(bodyText, fallbackSummary: summary);
}

class LawRewrittenSections {
  const LawRewrittenSections({
    this.summary,
    this.simplifiedBody,
    this.keyPoints = const [],
  });

  factory LawRewrittenSections.parse(
    String text, {
    String? fallbackSummary,
  }) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return LawRewrittenSections(summary: fallbackSummary);
    }

    String? section(String title) {
      final pattern = RegExp(
        '##\\s*${RegExp.escape(title)}\\s*\\r?\\n+([\\s\\S]*?)(?=\\r?\\n##\\s|\\z)',
        multiLine: true,
      );
      final match = pattern.firstMatch(trimmed);
      final value = match?.group(1)?.trim();
      return (value == null || value.isEmpty) ? null : value;
    }

    final summary = section('خلاصه') ?? fallbackSummary;
    final body = section('متن بازنویسی‌شده') ??
        section('متن بازنویسی شده') ??
        (trimmed.contains(RegExp(r'^##\s', multiLine: true)) ? null : trimmed);
    final tipsRaw = section('نکات مهم');
    final tips = tipsRaw == null
        ? const <String>[]
        : tipsRaw
            .split(RegExp(r'\r?\n'))
            .map((line) => line.replaceFirst(RegExp(r'^[-•*]\s*'), '').trim())
            .where((line) => line.isNotEmpty)
            .toList();

    return LawRewrittenSections(
      summary: summary,
      simplifiedBody: body,
      keyPoints: tips,
    );
  }

  final String? summary;
  final String? simplifiedBody;
  final List<String> keyPoints;

  bool get hasContent =>
      (summary != null && summary!.trim().isNotEmpty) ||
      (simplifiedBody != null && simplifiedBody!.trim().isNotEmpty) ||
      keyPoints.isNotEmpty;
}

class LawListResult {
  const LawListResult({
    required this.items,
    required this.total,
    required this.page,
    required this.perPage,
  });

  factory LawListResult.fromJson(Map<String, dynamic> json) {
    return LawListResult(
      items: (json['items'] as List<dynamic>? ?? [])
          .map((e) => LawSummary.fromJson(e as Map<String, dynamic>))
          .toList(),
      total: LawSummary._asInt(json['total']),
      page: LawSummary._asInt(json['page']) == 0
          ? 1
          : LawSummary._asInt(json['page']),
      perPage: LawSummary._asInt(json['perPage']) == 0
          ? 20
          : LawSummary._asInt(json['perPage']),
    );
  }

  final List<LawSummary> items;
  final int total;
  final int page;
  final int perPage;

  bool get hasMore => page * perPage < total;
}
