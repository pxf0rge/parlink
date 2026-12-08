import 'package:flutter/material.dart';
import 'package:parlink_representatives/core/api/virtual_sessions_api.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/utils/persian_digits.dart';
import 'package:parlink_representatives/core/widgets/common.dart';
import 'package:parlink_representatives/domain/models/virtual_session_question.dart';

/// باتم‌شیت پرسش و پاسخ (Q&A) برای نماینده همراه با قابلیت پاسخ‌دهی به سوالات برتر.
class RepQaSheet extends StatefulWidget {
  const RepQaSheet({
    required this.sessionId,
    this.embedded = false,
    super.key,
  });

  final int sessionId;
  final bool embedded;

  static Future<void> show(BuildContext context, int sessionId) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RepQaSheet(sessionId: sessionId),
    );
  }

  @override
  State<RepQaSheet> createState() => _RepQaSheetState();
}

class _RepQaSheetState extends State<RepQaSheet> {
  List<VirtualSessionQuestion> _questions = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    setState(() => _loading = true);
    final list = await VirtualSessionsApi.fetchQuestions(widget.sessionId);
    if (!mounted) return;
    // مرتب‌سازی: سوالات پاسخ‌داده‌نشده با بیشترین لایک در اولویت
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
  }

  Future<void> _answerQuestion(VirtualSessionQuestion q) async {
    final answerController = TextEditingController(text: q.answerText ?? '');
    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('پاسخ به پرسش شهروند', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                q.body,
                style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: answerController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'متن پاسخ نماینده را وارد کنید...',
                hintStyle: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            child: const Text('ثبت پاسخ'),
          ),
        ],
      ),
    );

    if (submitted == true && answerController.text.trim().isNotEmpty) {
      final success = await VirtualSessionsApi.answerQuestion(q.id, answerController.text.trim());
      if (!mounted) return;
      if (success) {
        showToast(context, 'پاسخ با موفقیت ثبت شد.');
        _loadQuestions();
      } else {
        showToast(context, 'خطا در ثبت پاسخ.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final inner = Column(
      children: [
        if (!widget.embedded) ...[
          // دسته بالا
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),

          // عنوان
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const Icon(Icons.help_outline_rounded, color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                const Text(
                  'پرسش‌های شهروندان (Q&A)',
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
          const Divider(height: 1, color: AppColors.divider),
        ],

        // لیست سوالات
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
              : _questions.isEmpty
                  ? Center(
                      child: Text(
                        'هنوز پرسشی توسط شهروندان ثبت نشده است.',
                        style: TextStyle(color: AppColors.textMuted, fontSize: 13),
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
    );

    if (widget.embedded) {
      return inner;
    }

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.8,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: inner,
    );
  }

  Widget _buildQuestionCard(VirtualSessionQuestion q) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: q.isAnswered ? AppColors.primary.withValues(alpha: 0.3) : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.divider,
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.thumb_up_alt_rounded, size: 13, color: Colors.amber),
                    const SizedBox(width: 4),
                    Text(
                      toPersianNumber(q.likeCount),
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Colors.amber),
                    ),
                  ],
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
                color: AppColors.backgroundAccent,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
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
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _answerQuestion(q),
              icon: Icon(
                q.isAnswered ? Icons.edit_outlined : Icons.reply_rounded,
                size: 16,
                color: AppColors.primaryDark,
              ),
              label: Text(
                q.isAnswered ? 'ویرایش پاسخ' : 'پاسخ دادن',
                style: const TextStyle(fontSize: 12, color: AppColors.primaryDark, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
