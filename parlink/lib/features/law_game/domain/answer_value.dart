/// پاسخ تایپ‌شده کاربر برای ارسال به سرور / ارزیابی محلی.
sealed class AnswerValue {
  const AnswerValue();

  Map<String, dynamic> toJson();

  bool get isEmpty;
  bool get isNotEmpty => !isEmpty;
}

class OptionAnswer extends AnswerValue {
  const OptionAnswer(this.optionId);

  final int optionId;

  @override
  Map<String, dynamic> toJson() => {'optionId': optionId};

  @override
  bool get isEmpty => optionId <= 0;
}

class MultiOptionAnswer extends AnswerValue {
  const MultiOptionAnswer(this.optionIds);

  final List<int> optionIds;

  @override
  Map<String, dynamic> toJson() => {'optionIds': optionIds};

  @override
  bool get isEmpty => optionIds.isEmpty;
}

class NumberAnswer extends AnswerValue {
  const NumberAnswer(this.value);

  final double value;

  @override
  Map<String, dynamic> toJson() => {'selected': value};

  @override
  bool get isEmpty => false;
}

class TextAnswer extends AnswerValue {
  const TextAnswer(this.value);

  final String value;

  @override
  Map<String, dynamic> toJson() => {'text': value};

  @override
  bool get isEmpty => value.trim().isEmpty;
}

class OrderedIdsAnswer extends AnswerValue {
  const OrderedIdsAnswer(this.orderedIds);

  final List<String> orderedIds;

  @override
  Map<String, dynamic> toJson() => {'orderedIds': orderedIds};

  @override
  bool get isEmpty => orderedIds.isEmpty;
}

class MatchingAnswer extends AnswerValue {
  const MatchingAnswer(this.pairs);

  /// leftId -> rightId
  final Map<String, String> pairs;

  @override
  Map<String, dynamic> toJson() => {'pairs': pairs};

  @override
  bool get isEmpty => pairs.isEmpty;
}

class SegmentAnswer extends AnswerValue {
  const SegmentAnswer(this.segmentId);

  final String segmentId;

  @override
  Map<String, dynamic> toJson() => {'segmentId': segmentId};

  @override
  bool get isEmpty => segmentId.isEmpty;
}

class MemoryPairsAnswer extends AnswerValue {
  const MemoryPairsAnswer(this.matchedPairIds);

  final List<String> matchedPairIds;

  @override
  Map<String, dynamic> toJson() => {'matchedPairIds': matchedPairIds};

  @override
  bool get isEmpty => matchedPairIds.isEmpty;
}
