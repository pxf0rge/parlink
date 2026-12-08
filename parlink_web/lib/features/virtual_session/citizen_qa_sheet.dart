import 'package:flutter/material.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/core/utils.dart';
import 'package:parlink_web/features/virtual_session/virtual_session_interaction_models.dart';
import 'package:parlink_web/features/virtual_session/virtual_sessions_repository.dart';

/// باتم‌شیت پرسش و پاسخ (Q&A) برای شهروند در نسخه وب.
class CitizenQaSheet extends StatefulWidget {
  const CitizenQaSheet({
    required this.sessionId,
    super.key,
  });

  final int sessionId;

  static Future<void> show(BuildContext context, int sessionId) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CitizenQaSheet(sessionId: sessionId),
    );
  }

  @override
  State<CitizenQaSheet> createState() => _CitizenQaSheetState();
}

class _CitizenQaSheetState extends State<CitizenQaSheet> {
  final VirtualSessionsRepository _repo = VirtualSessionsRepository();
  final TextEditingController _questionController = TextEditingController();

  List<VirtualSessionQuestionItem> _questions = [];
  bool _loading = true;
  bool _submitting = false;
  final Set<int> _likingIds = {};

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  Future<void> _loadQuestions() async {
    setState(() => _loading = true);
    try {
      final list = await _repo.fetchQuestions(widget.sessionId);
      if (!mounted) return;
      list.sort((a, b) {
        if (a.isAnswered != b.isAnswered) {
          return a.isAnswered ? 1 : -1;
        }
        return b.likeCount.compareTo(a.likeCount);
      });
      setState(() {
        _questions = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _askQuestion() async {
    final text = _questionController.text.trim();
    if (text.isEmpty || _submitting) return;

    setState(() => _submitting = true);
    try {
      await _repo.askQuestion(widget.sessionId, text);
      if (!mounted) return;
      _questionController.clear();
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('پرسش شما با موفقیت ثبت شد.'),
          backgroundColor: AppColors.primaryDark,
        ),
      );
      _loadQuestions();
    } catch (_) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('خطا در ثبت پرسش.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _toggleLike(VirtualSessionQuestionItem q) async {
    if (_likingIds.contains(q.id)) return;
    setState(() => _likingIds.add(q.id));

    try {
      final res = await _repo.toggleQuestionLike(q.id);
      if (!mounted) return;
      final liked = res['liked'] == true;
      final likeCount = (res['likeCount'] as num?)?.toInt() ?? (liked ? q.likeCount + 1 : q.likeCount - 1);

      setState(() {
        final idx = _questions.indexWhere((item) => item.id == q.id);
        if (idx != -1) {
          _questions[idx] = _questions[idx].copyWith(
            likedByMe: liked,
            likeCount: likeCount.clamp(0, 999999),
          );
        }
      });
    } catch (_) {
    } finally {
      if (mounted) {
        setState(() => _likingIds.remove(q.id));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Center(
      child: Container(
        constraints: BoxConstraints(
          maxWidth: 600,
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        margin: EdgeInsets.only(bottom: bottomInset),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.help_outline_rounded, color: AppColors.primary, size: 20),
                  const SizedBox(width: 8),
                  const Text(
                    'پرسش و پاسخ جلسه (Q&A)',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: _loadQuestions,
                    icon: const Icon(Icons.refresh_rounded, size: 20, color: AppColors.textSecondary),
                    tooltip: 'تازه‌سازی',
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _questionController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: 'پرسش خود را برای پاسخگویی نماینده بنویسید...',
                      hintStyle: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                      filled: true,
                      fillColor: AppColors.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      onPressed: _submitting ? null : _askQuestion,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      icon: _submitting
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.send_rounded, size: 16),
                      label: const Text('ثبت پرسش', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
                  : _questions.isEmpty
                      ? const Center(
                          child: Text(
                            'هنوز پرسشی ثبت نشده است.\nاولین پرسش را شما مطرح کنید!',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.5),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          itemCount: _questions.length,
                          itemBuilder: (context, index) {
                            final q = _questions[index];
                            return _buildQuestionCard(q);
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionCard(VirtualSessionQuestionItem q) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: q.isAnswered ? AppColors.primary.withValues(alpha: 0.35) : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.border,
                child: Text(
                  q.authorName.isNotEmpty ? q.authorName[0] : 'ش',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  q.authorName,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
              ),
              InkWell(
                onTap: () => _toggleLike(q),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: q.likedByMe
                        ? Colors.amber.withValues(alpha: 0.2)
                        : AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: q.likedByMe ? Colors.amber : AppColors.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        q.likedByMe ? Icons.thumb_up_alt_rounded : Icons.thumb_up_alt_outlined,
                        size: 14,
                        color: q.likedByMe ? Colors.amber : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        toPersianDigits(q.likeCount.toString()),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: q.likedByMe ? Colors.amber[900] : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            q.body,
            style: const TextStyle(fontSize: 13.5, height: 1.45, color: AppColors.textPrimary),
          ),
          if (q.isAnswered && q.answerText != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.check_circle_rounded, size: 14, color: AppColors.primaryDark),
                      SizedBox(width: 5),
                      Text(
                        'پاسخ نماینده:',
                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppColors.primaryDark),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    q.answerText!,
                    style: const TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.textPrimary),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
