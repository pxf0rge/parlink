import 'package:flutter/material.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/features/law_game/data/law_game_repository.dart';
import 'package:parlink/features/law_game/domain/answer_value.dart';
import 'package:parlink/features/law_game/domain/interactive_question.dart';
import 'package:parlink/features/law_game/domain/law_game_models.dart';
import 'package:parlink/features/law_game/domain/question_type.dart';
import 'package:parlink/features/law_game/engine/question_player.dart';
import 'package:parlink/features/law_game/presentation/shell/law_game_shell.dart';
import 'package:parlink/features/law_game/presentation/theme/law_game_colors.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_background.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_button.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_feedback.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_glass_card.dart';
import 'package:parlink/features/law_game/presentation/widgets/law_game_hud.dart';

class LawGameLevelPage extends StatefulWidget {
  const LawGameLevelPage({required this.levelId, super.key});

  final int levelId;

  @override
  State<LawGameLevelPage> createState() => _LawGameLevelPageState();
}

class _LawGameLevelPageState extends State<LawGameLevelPage> {
  final _repo = LawGameRepository();
  LawGameLevelDetail? _level;
  bool _loading = true;
  String? _error;

  int _step = 0;
  final Map<int, AnswerValue?> _answers = {};
  final Map<int, InteractiveQuestion> _interactive = {};
  bool _submitting = false;
  LawGameSubmitResult? _firstResult;
  bool _reviewMode = false;
  int _combo = 0;
  int _comboMax = 0;
  AnswerFeedbackState _feedback = AnswerFeedbackState.idle;
  LawGameCheckResult? _lastCheck;
  bool _awaitingContinue = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final level = await _repo.fetchLevel(widget.levelId);
      if (!mounted) return;
      final map = <int, InteractiveQuestion>{};
      for (final q in level.questions) {
        map[q.id] = InteractiveQuestion.fromApi(q);
      }
      setState(() {
        _level = level;
        _interactive
          ..clear()
          ..addAll(map);
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } on Object catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'بارگذاری مرحله ناموفق بود.';
        _loading = false;
      });
    }
  }

  List<LawGameQuestion> get _activeQuestions {
    if (!_reviewMode || _firstResult == null) {
      return _level?.questions ?? [];
    }
    final wrong = _firstResult!.wrongQuestionIds.toSet();
    return (_level?.questions ?? [])
        .where((q) => wrong.contains(q.id))
        .toList();
  }

  LawGameQuestion? get _currentQuestion {
    final questions = _activeQuestions;
    if (_step <= 0 || _step > questions.length) return null;
    return questions[_step - 1];
  }

  InteractiveQuestion? get _currentInteractive {
    final q = _currentQuestion;
    if (q == null) return null;
    return _interactive[q.id] ?? InteractiveQuestion.fromApi(q);
  }

  Future<void> _submitFirstRound() async {
    setState(() => _submitting = true);
    try {
      final result = await _repo.submitAnswers(
        levelId: widget.levelId,
        phase: 'first',
        answers: _answers,
        questions: _interactive,
      );
      if (!mounted) return;
      if (result.completed) {
        await _showCompletion(result);
        if (mounted) Navigator.of(context).pop(true);
        return;
      }
      setState(() {
        _firstResult = result;
        _reviewMode = true;
        _step = 1;
        _submitting = false;
        _feedback = AnswerFeedbackState.idle;
        _lastCheck = null;
        _awaitingContinue = false;
        for (final id in result.wrongQuestionIds) {
          _answers.remove(id);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('چند پاسخ نیاز به مرور دارد. دوباره تلاش کن.'),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } on Object catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ثبت پاسخ‌ها ناموفق بود.')),
      );
    }
  }

  Future<void> _submitReview() async {
    setState(() => _submitting = true);
    try {
      final wrongIds = _firstResult?.wrongQuestionIds ?? [];
      final reviewOnly = <int, AnswerValue?>{
        for (final id in wrongIds) id: _answers[id],
      };
      final result = await _repo.submitAnswers(
        levelId: widget.levelId,
        phase: 'review',
        answers: reviewOnly,
        questions: _interactive,
      );
      if (!mounted) return;
      await _showCompletion(result);
      if (mounted) Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } on Object catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ثبت مرور ناموفق بود.')),
      );
    }
  }

  Future<void> _showCompletion(LawGameSubmitResult result) async {
    await LawGameFeedback.celebrate();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          backgroundColor: LawGameColors.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
          title: Row(
            children: [
              Icon(
                result.practiceOnly
                    ? Icons.fitness_center_rounded
                    : Icons.auto_awesome_rounded,
                color: LawGameColors.gold,
              ),
              const SizedBox(width: 10),
              Text(
                result.practiceOnly ? 'تمرین کامل شد' : 'آفرین!',
                style: const TextStyle(
                  color: LawGameColors.textPrimary,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _CompletionStat(
                label: 'XP کسب‌شده',
                value: '+${toPersianDigits('${result.xpEarned}')}',
                color: LawGameColors.accentSoft,
              ),
              const SizedBox(height: 10),
              _CompletionStat(
                label: 'بهترین کمبو',
                value: toPersianDigits('${result.comboMax}'),
                color: LawGameColors.gold,
              ),
              if (result.practiceOnly) ...[
                const SizedBox(height: 12),
                const Text(
                  'حالت تمرین — XP جدید اضافه نشد.',
                  style: TextStyle(color: LawGameColors.textMuted, fontSize: 12.5),
                ),
              ],
              if (result.newBadges.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Text(
                  'نشان‌های تازه',
                  style: TextStyle(
                    color: LawGameColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                ...result.newBadges.map(
                  (b) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.emoji_events_rounded,
                          color: LawGameColors.gold,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            b.title,
                            style: const TextStyle(
                              color: LawGameColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('ادامه'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _onPrimaryAction() async {
    final total = _activeQuestions.length;
    if (_step == 0) {
      setState(() => _step = 1);
      return;
    }

    if (_awaitingContinue) {
      final isLast = _step >= total;
      setState(() {
        _awaitingContinue = false;
        _feedback = AnswerFeedbackState.idle;
        _lastCheck = null;
        if (!isLast) {
          _step++;
        }
      });
      if (isLast) {
        if (_reviewMode) {
          await _submitReview();
        } else {
          await _submitFirstRound();
        }
      }
      return;
    }

    final question = _currentInteractive;
    if (question == null) return;
    final answer = _answers[question.id];
    if (answer == null || answer.isEmpty) {
      await LawGameFeedback.incorrect();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('لطفاً پاسخ را مشخص کن.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final check = await _repo.checkAnswer(
        levelId: widget.levelId,
        question: question,
        answer: answer,
      );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _lastCheck = check;
        _feedback = check.isCorrect
            ? AnswerFeedbackState.correct
            : AnswerFeedbackState.incorrect;
        _awaitingContinue = true;
        if (check.isCorrect) {
          _combo += 1;
          _comboMax = _combo > _comboMax ? _combo : _comboMax;
        } else {
          _combo = 0;
        }
      });
      if (check.isCorrect) {
        await LawGameFeedback.correct();
      } else {
        await LawGameFeedback.incorrect();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } on Object catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      await LawGameFeedback.incorrect();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('بررسی پاسخ ممکن نشد. اتصال را چک کن و دوباره بزن.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = _currentInteractive;
    final enriched = current == null
        ? null
        : InteractiveQuestion(
            id: current.id,
            type: current.type,
            prompt: current.prompt,
            help: current.help,
            explanation: _lastCheck?.explanation ?? current.explanation,
            options: current.options,
            payload: current.payload,
            difficulty: current.difficulty,
            baseXp: current.baseXp,
            lawName: _lastCheck?.lawName ?? current.lawName,
            lawArticle: _lastCheck?.lawArticle ?? current.lawArticle,
            sourceNote: _lastCheck?.sourceNote ?? current.sourceNote,
            correctKey: _lastCheck?.correctReveal,
          );

    return LawGameShell(
      backdrop: LawGameBackdrop.soft,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(color: LawGameColors.accent),
              )
            : _error != null
                ? LawGameErrorView(message: _error!, onRetry: _load)
                : (_level?.questions.isEmpty ?? true)
                    ? const LawGameEmptyView(
                        title: 'سؤالی در این مرحله نیست',
                        subtitle: 'از پنل ادمین سؤال اضافه کنید.',
                        icon: Icons.quiz_outlined,
                      )
                    : Column(
                    children: [
                      LawGameHudBar(
                        title: _level?.title ?? 'مرحله',
                        subtitle: _level?.categoryTitle,
                        onBack: () => Navigator.of(context).maybePop(),
                        xpLabel: _level == null
                            ? null
                            : '+${toPersianDigits('${_level!.xpReward}')}',
                        streakLabel: _combo > 1
                            ? '×${toPersianDigits('$_combo')}'
                            : null,
                      ),
                      if (_combo > 1)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                          child: LawGameGlassCard(
                            glowColor: LawGameColors.gold,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.bolt_rounded, color: LawGameColors.gold),
                                const SizedBox(width: 8),
                                Text(
                                  'کمبو ${toPersianDigits('$_combo')} · بهترین ${toPersianDigits('$_comboMax')}',
                                  style: const TextStyle(
                                    color: LawGameColors.gold,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                        child: _ProgressBar(
                          step: _step,
                          total: _activeQuestions.length,
                          reviewMode: _reviewMode,
                        ),
                      ),
                      Expanded(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 280),
                          child: _step == 0
                              ? _LessonView(
                                  key: const ValueKey('lesson'),
                                  title: _level!.title,
                                  text: _level!.lessonText,
                                  categoryTitle: _level!.categoryTitle,
                                )
                              : QuestionPlayer(
                                  key: ValueKey(
                                    'q-${_currentQuestion!.id}-$_reviewMode-$_feedback',
                                  ),
                                  question: enriched!,
                                  value: _answers[_currentQuestion!.id],
                                  externalFeedback: _feedback,
                                  locked: _awaitingContinue,
                                  onChanged: (value) {
                                    setState(() {
                                      _answers[_currentQuestion!.id] = value;
                                    });
                                  },
                                ),
                        ),
                      ),
                      SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                          child: LawGameButton(
                            label: _submitting
                                ? 'لطفاً صبر کن…'
                                : _step == 0
                                    ? 'شروع سؤالات'
                                    : _awaitingContinue
                                        ? (_step == _activeQuestions.length
                                            ? (_reviewMode
                                                ? 'ثبت نهایی مرور'
                                                : 'ثبت نهایی مرحله')
                                            : 'سؤال بعدی')
                                        : 'بررسی پاسخ',
                            icon: _step == 0
                                ? Icons.play_arrow_rounded
                                : _awaitingContinue
                                    ? Icons.arrow_forward_rounded
                                    : Icons.verified_rounded,
                            iconAfter: _step > 0 && _awaitingContinue,
                            onPressed: _submitting ? null : _onPrimaryAction,
                          ),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({
    required this.step,
    required this.total,
    required this.reviewMode,
  });

  final int step;
  final int total;
  final bool reviewMode;

  @override
  Widget build(BuildContext context) {
    final value = total == 0 || step == 0 ? 0.0 : step / total;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (reviewMode)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(
              'مرور سؤالات اشتباه',
              style: TextStyle(
                color: LawGameColors.gold,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: value.clamp(0.0, 1.0),
            minHeight: 9,
            backgroundColor: LawGameColors.voidLift.withValues(alpha: 0.55),
            valueColor: const AlwaysStoppedAnimation(LawGameColors.accentSoft),
          ),
        ),
      ],
    );
  }
}

class _LessonView extends StatelessWidget {
  const _LessonView({
    required this.title,
    required this.text,
    required this.categoryTitle,
    super.key,
  });

  final String title;
  final String text;
  final String categoryTitle;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LawGameGlassCard(
            glowColor: LawGameColors.accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  categoryTitle,
                  style: TextStyle(
                    color: LawGameColors.accentGlow.withValues(alpha: 0.95),
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: const TextStyle(
                    color: LawGameColors.textPrimary,
                    fontWeight: FontWeight.w900,
                    fontSize: 22,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          LawGameGlassCard(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 15,
                height: 1.85,
                color: LawGameColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompletionStat extends StatelessWidget {
  const _CompletionStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(color: LawGameColors.textMuted, fontSize: 13),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
        ],
      ),
    );
  }
}
