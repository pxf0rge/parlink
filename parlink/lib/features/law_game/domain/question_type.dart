/// انواع تعامل سؤال در موتور بازی قوانین.
enum LawGameQuestionType {
  multipleChoice('multiple_choice', 'چندگزینه‌ای'),
  trueFalse('true_false', 'درست / غلط'),
  dial('dial', 'عقربه'),
  slider('slider', 'اسلایدر'),
  ranking('ranking', 'رتبه‌بندی'),
  matching('matching', 'جفت‌سازی'),
  scenario('scenario', 'سناریو'),
  fillBlank('fill_blank', 'جای خالی'),
  multiSelect('multi_select', 'چندانتخابی'),
  ordering('ordering', 'ترتیب‌دهی'),
  findMistake('find_mistake', 'پیدا کردن اشتباه'),
  memoryMatch('memory_match', 'حافظه');

  const LawGameQuestionType(this.key, this.labelFa);

  final String key;
  final String labelFa;

  static LawGameQuestionType fromKey(String? raw) {
    final key = (raw ?? '').trim().toLowerCase();
    for (final type in LawGameQuestionType.values) {
      if (type.key == key) return type;
    }
    // سازگاری با نام‌های قدیمی/مترادف
    return switch (key) {
      'mcq' || 'single' || 'choice' => LawGameQuestionType.multipleChoice,
      'boolean' || 'yes_no' => LawGameQuestionType.trueFalse,
      'rank' => LawGameQuestionType.ranking,
      'match' || 'connect_pairs' => LawGameQuestionType.matching,
      'sequence' => LawGameQuestionType.ordering,
      'multi' || 'multiple' => LawGameQuestionType.multiSelect,
      'blank' || 'fill' => LawGameQuestionType.fillBlank,
      'mistake' => LawGameQuestionType.findMistake,
      'memory' => LawGameQuestionType.memoryMatch,
      _ => LawGameQuestionType.multipleChoice,
    };
  }
}

enum AnswerFeedbackState { idle, selected, correct, incorrect }
