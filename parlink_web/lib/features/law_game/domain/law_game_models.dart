class LawGameStats {
  const LawGameStats({
    required this.totalXp,
    required this.level,
    required this.levelTitle,
    required this.xpToNextLevel,
    required this.currentStreak,
    required this.longestStreak,
    required this.completedLevels,
    this.badgeCount = 0,
  });

  factory LawGameStats.fromJson(Map<String, dynamic> json) {
    return LawGameStats(
      totalXp: _asInt(json['totalXp']),
      level: _asInt(json['level'], fallback: 1),
      levelTitle: json['levelTitle'] as String? ?? '',
      xpToNextLevel: _asInt(json['xpToNextLevel']),
      currentStreak: _asInt(json['currentStreak']),
      longestStreak: _asInt(json['longestStreak']),
      completedLevels: _asInt(json['completedLevels']),
      badgeCount: _asInt(json['badgeCount']),
    );
  }

  final int totalXp;
  final int level;
  final String levelTitle;
  final int xpToNextLevel;
  final int currentStreak;
  final int longestStreak;
  final int completedLevels;
  final int badgeCount;
}

class LawGameDailyLaw {
  const LawGameDailyLaw({
    required this.title,
    required this.summary,
    required this.route,
  });

  factory LawGameDailyLaw.fromJson(Map<String, dynamic> json) {
    return LawGameDailyLaw(
      title: json['title'] as String? ?? '',
      summary: json['summary'] as String? ?? '',
      route: json['route'] as String? ?? 'law_game',
    );
  }

  final String title;
  final String summary;
  final String route;
}

class LawGameCategorySummary {
  const LawGameCategorySummary({
    required this.id,
    required this.slug,
    required this.title,
    required this.description,
    required this.icon,
    required this.colorHex,
    required this.levelCount,
    required this.completedCount,
    required this.progressPercent,
  });

  factory LawGameCategorySummary.fromJson(Map<String, dynamic> json) {
    return LawGameCategorySummary(
      id: _asInt(json['id']),
      slug: json['slug'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      icon: json['icon'] as String? ?? 'menu_book',
      colorHex: json['colorHex'] as String? ?? '#00A898',
      levelCount: _asInt(json['levelCount']),
      completedCount: _asInt(json['completedCount']),
      progressPercent: _asInt(json['progressPercent']),
    );
  }

  final int id;
  final String slug;
  final String title;
  final String description;
  final String icon;
  final String colorHex;
  final int levelCount;
  final int completedCount;
  final int progressPercent;
}

class LawGameOverview {
  const LawGameOverview({
    required this.stats,
    required this.categories,
    this.dailyLaw,
    this.badges = const [],
  });

  factory LawGameOverview.fromJson(Map<String, dynamic> json) {
    return LawGameOverview(
      stats: LawGameStats.fromJson(json['stats'] as Map<String, dynamic>? ?? {}),
      dailyLaw: json['dailyLaw'] == null
          ? null
          : LawGameDailyLaw.fromJson(json['dailyLaw'] as Map<String, dynamic>),
      categories: (json['categories'] as List<dynamic>? ?? [])
          .map((e) => LawGameCategorySummary.fromJson(e as Map<String, dynamic>))
          .toList(),
      badges: (json['badges'] as List<dynamic>? ?? [])
          .map((e) => LawGameBadge.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  final LawGameStats stats;
  final LawGameDailyLaw? dailyLaw;
  final List<LawGameCategorySummary> categories;
  final List<LawGameBadge> badges;
}

class LawGameBadge {
  const LawGameBadge({
    required this.id,
    required this.slug,
    required this.title,
    required this.description,
    required this.icon,
    this.earnedAt,
    this.xpBonus = 0,
  });

  factory LawGameBadge.fromJson(Map<String, dynamic> json) {
    return LawGameBadge(
      id: _asInt(json['id']),
      slug: json['slug'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      icon: json['icon'] as String? ?? 'emoji_events',
      earnedAt: json['earnedAt'] as String?,
      xpBonus: _asInt(json['xpBonus']),
    );
  }

  final int id;
  final String slug;
  final String title;
  final String description;
  final String icon;
  final String? earnedAt;
  final int xpBonus;
}

class LawGameCategoryDetail {
  const LawGameCategoryDetail({
    required this.category,
    required this.levels,
  });

  factory LawGameCategoryDetail.fromJson(Map<String, dynamic> json) {
    return LawGameCategoryDetail(
      category: LawGameCategorySummary.fromJson(
        json['category'] as Map<String, dynamic>? ?? {},
      ),
      levels: (json['levels'] as List<dynamic>? ?? [])
          .map((e) => LawGameLevelNode.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  final LawGameCategorySummary category;
  final List<LawGameLevelNode> levels;
}

class LawGameLevelNode {
  const LawGameLevelNode({
    required this.id,
    required this.title,
    required this.sortOrder,
    required this.xpReward,
    required this.status,
  });

  factory LawGameLevelNode.fromJson(Map<String, dynamic> json) {
    return LawGameLevelNode(
      id: _asInt(json['id']),
      title: json['title'] as String? ?? '',
      sortOrder: _asInt(json['sortOrder']),
      xpReward: _asInt(json['xpReward']),
      status: json['status'] as String? ?? 'locked',
    );
  }

  final int id;
  final String title;
  final int sortOrder;
  final int xpReward;
  final String status;

  bool get isLocked => status == 'locked';
  bool get isCompleted => status == 'completed';
  bool get isAvailable => status == 'available' || status == 'in_progress';
}

class LawGameQuestionOption {
  const LawGameQuestionOption({required this.id, required this.label});

  factory LawGameQuestionOption.fromJson(Map<String, dynamic> json) {
    return LawGameQuestionOption(
      id: _asInt(json['id']),
      label: json['label'] as String? ?? '',
    );
  }

  final int id;
  final String label;
}

class LawGameQuestion {
  const LawGameQuestion({
    required this.id,
    required this.text,
    required this.options,
    this.type = 'multiple_choice',
    this.help,
    this.explanation,
    this.payload = const {},
    this.difficulty = 1,
    this.baseXp = 10,
    this.lawName,
    this.lawArticle,
    this.sourceNote,
    this.correctKey,
  });

  factory LawGameQuestion.fromJson(Map<String, dynamic> json) {
    return LawGameQuestion(
      id: _asInt(json['id']),
      text: (json['text'] ?? json['prompt'] ?? json['questionText'] ?? '') as String,
      type: (json['type'] as String?) ?? 'multiple_choice',
      help: json['help'] as String?,
      explanation: json['explanation'] as String?,
      options: (json['options'] as List<dynamic>? ?? [])
          .map((e) => LawGameQuestionOption.fromJson(e as Map<String, dynamic>))
          .toList(),
      payload: _asStringKeyedMap(json['payload']),
      difficulty: _asInt(json['difficulty'], fallback: 1),
      baseXp: _asInt(json['baseXp'] ?? json['xp'], fallback: 10),
      lawName: json['lawName'] as String?,
      lawArticle: json['lawArticle'] as String?,
      sourceNote: json['sourceNote'] as String?,
      correctKey: (json['correctKey'] as Map?)?.cast<String, dynamic>(),
    );
  }

  final int id;
  final String text;
  final String type;
  final String? help;
  final String? explanation;
  final List<LawGameQuestionOption> options;
  final Map<String, dynamic> payload;
  final int difficulty;
  final int baseXp;
  final String? lawName;
  final String? lawArticle;
  final String? sourceNote;
  final Map<String, dynamic>? correctKey;
}

class LawGameLevelDetail {
  const LawGameLevelDetail({
    required this.id,
    required this.title,
    required this.lessonText,
    required this.xpReward,
    required this.status,
    required this.categoryId,
    required this.categoryTitle,
    required this.questions,
  });

  factory LawGameLevelDetail.fromJson(Map<String, dynamic> json) {
    final level = json['level'] as Map<String, dynamic>? ?? {};
    return LawGameLevelDetail(
      id: _asInt(level['id']),
      title: level['title'] as String? ?? '',
      lessonText: level['lessonText'] as String? ?? '',
      xpReward: _asInt(level['xpReward']),
      status: level['status'] as String? ?? 'available',
      categoryId: _asInt(level['categoryId']),
      categoryTitle: level['categoryTitle'] as String? ?? '',
      questions: (json['questions'] as List<dynamic>? ?? [])
          .map((e) => LawGameQuestion.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  final int id;
  final String title;
  final String lessonText;
  final int xpReward;
  final String status;
  final int categoryId;
  final String categoryTitle;
  final List<LawGameQuestion> questions;
}

class LawGameAnswerResult {
  const LawGameAnswerResult({
    required this.questionId,
    required this.isCorrect,
    required this.explanation,
    this.type,
    this.selectedOptionId,
    this.correctOptionId,
    this.lawName,
    this.lawArticle,
    this.sourceNote,
    this.correctReveal,
  });

  factory LawGameAnswerResult.fromJson(Map<String, dynamic> json) {
    final reveal = json['correctReveal'];
    return LawGameAnswerResult(
      questionId: _asInt(json['questionId']),
      type: json['type'] as String?,
      selectedOptionId: json['selectedOptionId'] as int?,
      correctOptionId: json['correctOptionId'] == null
          ? null
          : _asInt(json['correctOptionId']),
      isCorrect: json['isCorrect'] == true,
      explanation: json['explanation'] as String? ?? '',
      lawName: json['lawName'] as String?,
      lawArticle: json['lawArticle'] as String?,
      sourceNote: json['sourceNote'] as String?,
      correctReveal: reveal is Map
          ? Map<String, dynamic>.from(reveal.cast<String, dynamic>())
          : null,
    );
  }

  final int questionId;
  final String? type;
  final int? selectedOptionId;
  final int? correctOptionId;
  final bool isCorrect;
  final String explanation;
  final String? lawName;
  final String? lawArticle;
  final String? sourceNote;
  final Map<String, dynamic>? correctReveal;
}

class LawGameCheckResult {
  const LawGameCheckResult({
    required this.questionId,
    required this.type,
    required this.isCorrect,
    required this.explanation,
    this.lawName,
    this.lawArticle,
    this.sourceNote,
    this.sourceUrl,
    this.correctReveal,
    this.baseXp = 10,
    this.difficulty = 1,
  });

  factory LawGameCheckResult.fromJson(Map<String, dynamic> json) {
    final reveal = json['correctReveal'];
    return LawGameCheckResult(
      questionId: _asInt(json['questionId']),
      type: json['type'] as String? ?? 'multiple_choice',
      isCorrect: json['isCorrect'] == true,
      explanation: json['explanation'] as String? ?? '',
      lawName: json['lawName'] as String?,
      lawArticle: json['lawArticle'] as String?,
      sourceNote: json['sourceNote'] as String?,
      sourceUrl: json['sourceUrl'] as String?,
      correctReveal: reveal is Map
          ? Map<String, dynamic>.from(reveal.cast<String, dynamic>())
          : null,
      baseXp: _asInt(json['baseXp'], fallback: 10),
      difficulty: _asInt(json['difficulty'], fallback: 1),
    );
  }

  final int questionId;
  final String type;
  final bool isCorrect;
  final String explanation;
  final String? lawName;
  final String? lawArticle;
  final String? sourceNote;
  final String? sourceUrl;
  final Map<String, dynamic>? correctReveal;
  final int baseXp;
  final int difficulty;
}

class LawGameSubmitResult {
  const LawGameSubmitResult({
    required this.phase,
    required this.completed,
    required this.needsReview,
    required this.results,
    required this.wrongQuestionIds,
    required this.xpEarned,
    this.stats,
    this.comboMax = 0,
    this.practiceOnly = false,
    this.newBadges = const [],
  });

  factory LawGameSubmitResult.fromJson(Map<String, dynamic> json) {
    return LawGameSubmitResult(
      phase: json['phase'] as String? ?? 'first',
      completed: json['completed'] == true,
      needsReview: json['needsReview'] == true,
      results: (json['results'] as List<dynamic>? ?? [])
          .map((e) => LawGameAnswerResult.fromJson(e as Map<String, dynamic>))
          .toList(),
      wrongQuestionIds: (json['wrongQuestionIds'] as List<dynamic>? ?? [])
          .map((e) => _asInt(e))
          .toList(),
      xpEarned: _asInt(json['xpEarned']),
      stats: json['stats'] == null
          ? null
          : LawGameStats.fromJson(json['stats'] as Map<String, dynamic>),
      comboMax: _asInt(json['comboMax']),
      practiceOnly: json['practiceOnly'] == true,
      newBadges: (json['newBadges'] as List<dynamic>? ?? [])
          .map((e) => LawGameBadge.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  final String phase;
  final bool completed;
  final bool needsReview;
  final List<LawGameAnswerResult> results;
  final List<int> wrongQuestionIds;
  final int xpEarned;
  final LawGameStats? stats;
  final int comboMax;
  final bool practiceOnly;
  final List<LawGameBadge> newBadges;
}

int _asInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

/// API گاهی `payload` را به‌صورت `[]` (لیست خالی) می‌فرستد؛ آن را Map خالی می‌گیریم.
Map<String, dynamic> _asStringKeyedMap(Object? value) {
  if (value is Map) {
    return Map<String, dynamic>.from(value.cast<String, dynamic>());
  }
  return const {};
}
