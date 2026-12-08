import 'package:parlink/features/law_game/domain/interactive_question.dart';
import 'package:parlink/features/law_game/domain/law_game_models.dart';
import 'package:parlink/features/law_game/domain/question_type.dart';

/// نمونه‌های محلی برای آزمایش همه انواع سؤال (فاز ۳).
abstract final class LawGameDemoQuestions {
  static List<InteractiveQuestion> all() => [
        InteractiveQuestion(
          id: 9001,
          type: LawGameQuestionType.multipleChoice,
          prompt: 'طبق قانون اساسی، قوه مقننه از چه ارکانی تشکیل می‌شود؟',
          options: const [
            LawGameQuestionOption(id: 1, label: 'مجلس شورای اسلامی و شورای نگهبان'),
            LawGameQuestionOption(id: 2, label: 'فقط مجلس شورای اسلامی'),
            LawGameQuestionOption(id: 3, label: 'مجلس و هیئت دولت'),
            LawGameQuestionOption(id: 4, label: 'مجلس خبرگان و ریاست‌جمهوری'),
          ],
          explanation: 'قوه مقننه شامل مجلس شورای اسلامی و شورای نگهبان است.',
          lawName: 'قانون اساسی',
          lawArticle: '۵۷ و ۹۱',
          correctKey: const {'optionId': 1},
        ),
        InteractiveQuestion(
          id: 9002,
          type: LawGameQuestionType.trueFalse,
          prompt: 'هر شهروند می‌تواند برای احقاق حق خود به مراجع صالح قضایی مراجعه کند.',
          options: const [
            LawGameQuestionOption(id: 1, label: 'درست'),
            LawGameQuestionOption(id: 2, label: 'غلط'),
          ],
          explanation: 'حق دادخواهی از حقوق بنیادین شهروندی است.',
          correctKey: const {'optionId': 1},
        ),
        InteractiveQuestion(
          id: 9003,
          type: LawGameQuestionType.dial,
          prompt: 'مهلت اعتراض به رأی کمیسیون ماده ۱۰۰ تقریباً چند روز است؟',
          payload: const {
            'min': 1,
            'max': 30,
            'step': 1,
            'unit': 'روز',
            'defaultValue': 10,
            'instruction': 'عقربه را روی عدد درست بگذار',
          },
          explanation: 'مهلت اعتراض معمولاً ۱۰ روز است (بسته به متن مصوب محلی بررسی شود).',
          correctKey: const {'correctValue': 10, 'tolerance': 0},
        ),
        InteractiveQuestion(
          id: 9004,
          type: LawGameQuestionType.slider,
          prompt: 'حداقل سن رأی‌دادن در انتخابات مجلس چند سال است؟',
          payload: const {
            'min': 15,
            'max': 25,
            'step': 1,
            'unit': 'سال',
            'defaultValue': 18,
          },
          explanation: 'حداقل سن رأی‌دهندگان ۱۸ سال تمام است.',
          correctKey: const {'correctValue': 18},
        ),
        InteractiveQuestion(
          id: 9005,
          type: LawGameQuestionType.ranking,
          prompt: 'مراحل طرح یک لایحه را به ترتیب درست بچین.',
          payload: const {
            'items': [
              {'id': 'a', 'label': 'تهیه لایحه در دولت'},
              {'id': 'b', 'label': 'ارسال به مجلس'},
              {'id': 'c', 'label': 'بررسی در کمیسیون'},
              {'id': 'd', 'label': 'تصویب در صحن'},
            ],
          },
          explanation: 'ترتیب منطقی از تهیه تا تصویب در صحن است.',
          correctKey: const {
            'correctOrder': ['a', 'b', 'c', 'd'],
          },
        ),
        InteractiveQuestion(
          id: 9006,
          type: LawGameQuestionType.matching,
          prompt: 'هر نهاد را به وظیفه اصلی‌اش وصل کن.',
          payload: const {
            'pairs': [
              {
                'leftId': 'l1',
                'left': 'شورای نگهبان',
                'rightId': 'r1',
                'right': 'نظارت بر مصوبات و انتخابات',
              },
              {
                'leftId': 'l2',
                'left': 'دیوان محاسبات',
                'rightId': 'r2',
                'right': 'نظارت بر هزینه‌های عمومی',
              },
              {
                'leftId': 'l3',
                'left': 'مجلس',
                'rightId': 'r3',
                'right': 'قانون‌گذاری',
              },
            ],
          },
          correctKey: const {
            'pairs': {'l1': 'r1', 'l2': 'r2', 'l3': 'r3'},
          },
        ),
        InteractiveQuestion(
          id: 9007,
          type: LawGameQuestionType.scenario,
          prompt: 'کدام اقدام مناسب‌تر است؟',
          help: 'فرض کن مأمور شهرداری بدون حکم معتبر وارد ملک خصوصی‌ات شده است.',
          payload: const {
            'scene':
                'فرض کن مأمور شهرداری بدون حکم معتبر وارد ملک خصوصی‌ات شده است. در این شرایط کدام اقدام قانونی مناسب‌تر است؟',
          },
          options: const [
            LawGameQuestionOption(id: 1, label: 'مقاومت فیزیکی فوری'),
            LawGameQuestionOption(id: 2, label: 'مستندسازی و پیگیری از مراجع صالح'),
            LawGameQuestionOption(id: 3, label: 'نادیده گرفتن موضوع'),
            LawGameQuestionOption(id: 4, label: 'تهدید مأمور'),
          ],
          explanation: 'مسیر قانونی، مستندسازی و مراجعه به مرجع صالح است.',
          correctKey: const {'optionId': 2},
        ),
        InteractiveQuestion(
          id: 9008,
          type: LawGameQuestionType.fillBlank,
          prompt: 'جای خالی را کامل کن',
          payload: const {
            'template': 'نمایندگان مجلس برای مدت ___ سال انتخاب می‌شوند.',
          },
          options: const [
            LawGameQuestionOption(id: 1, label: '۲'),
            LawGameQuestionOption(id: 2, label: '۴'),
            LawGameQuestionOption(id: 3, label: '۶'),
            LawGameQuestionOption(id: 4, label: '۸'),
          ],
          explanation: 'دوره نمایندگی مجلس چهار سال است.',
          correctKey: const {'correct': '۴'},
        ),
        InteractiveQuestion(
          id: 9009,
          type: LawGameQuestionType.multiSelect,
          prompt: 'کدام موارد از حقوق شهروندی محسوب می‌شوند؟',
          payload: const {'max': 3},
          options: const [
            LawGameQuestionOption(id: 1, label: 'آزادی بیان در چارچوب قانون'),
            LawGameQuestionOption(id: 2, label: 'حق دادخواهی'),
            LawGameQuestionOption(id: 3, label: 'حق تصرف عدوانی'),
            LawGameQuestionOption(id: 4, label: 'حق امنیت شخصی'),
          ],
          explanation: 'تصرف عدوانی حق نیست؛ بقیه از حقوق شهروندی‌اند.',
          correctKey: const {
            'optionIds': [1, 2, 4],
          },
        ),
        InteractiveQuestion(
          id: 9010,
          type: LawGameQuestionType.ordering,
          prompt: 'ترتیب مراحل رسیدگی کیفری را مرتب کن.',
          payload: const {
            'items': [
              {'id': '1', 'label': 'شکایت / کشف جرم'},
              {'id': '2', 'label': 'تحقیقات دادسرا'},
              {'id': '3', 'label': 'کیفرخواست'},
              {'id': '4', 'label': 'محاکمه در دادگاه'},
            ],
          },
          correctKey: const {
            'correctOrder': ['1', '2', '3', '4'],
          },
        ),
        InteractiveQuestion(
          id: 9011,
          type: LawGameQuestionType.findMistake,
          prompt: 'بخش نادرست این جمله حقوقی را لمس کن.',
          payload: const {
            'segments': [
              {'id': 's1', 'text': 'طبق قانون،'},
              {'id': 's2', 'text': 'هر حکمی'},
              {'id': 's3', 'text': 'بدون امکان اعتراض'},
              {'id': 's4', 'text': 'قطعی و لازم‌الاجرا است.'},
            ],
          },
          explanation: 'اصل بر امکان اعتراض است مگر استثنای قانونی.',
          correctKey: const {'segmentId': 's3'},
        ),
        InteractiveQuestion(
          id: 9012,
          type: LawGameQuestionType.memoryMatch,
          prompt: 'کارت‌های مرتبط را پیدا کن.',
          payload: const {
            'pairs': [
              {'id': 'p1', 'a': 'اصل ۳۴', 'b': 'دادخواهی'},
              {'id': 'p2', 'a': 'اصل ۶', 'b': 'حاکمیت مردم'},
              {'id': 'p3', 'a': 'اصل ۵۷', 'b': 'تفکیک قوا'},
            ],
          },
          correctKey: const {
            'matchedPairIds': ['p1', 'p2', 'p3'],
          },
        ),
      ];
}
