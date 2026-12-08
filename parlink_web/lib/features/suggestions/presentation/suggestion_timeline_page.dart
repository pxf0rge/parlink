import 'package:flutter/material.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/features/suggestions/domain/suggestion_models.dart';

class SuggestionTimelineWebPage extends StatelessWidget {
  const SuggestionTimelineWebPage({required this.suggestion, super.key});

  final Suggestion suggestion;

  @override
  Widget build(BuildContext context) {
    final steps = [
      (
        'ثبت پیشنهاد و احراز هویت',
        'پیشنهاد با موفقیت در سامانه پارلینک ثبت و در صف ارزیابی اولیه قرار گرفت.',
        true,
        '۱۴۰۴/۰۶/۱۰',
      ),
      (
        'ارزیابی و انطباق حقوقی',
        'بررسی موضوع در دفتر مشورتی نماینده از نظر تداخل با قوانین بالادستی و اولویت منطقه.',
        suggestion.status != SuggestionStatus.pending,
        '۱۴۰۴/۰۶/۱۲',
      ),
      (
        'ارجاع به کمیسیون تخصصی',
        'ارجاع به کارگروه تخصصی جهت تدوین گزارش توجیهی و تهیه پیش‌نویس طرح.',
        suggestion.status == SuggestionStatus.underReview ||
            suggestion.status == SuggestionStatus.approved ||
            suggestion.status == SuggestionStatus.published,
        '۱۴۰۴/۰۶/۱۸',
      ),
      (
        'طرح و تصمیم‌گیری',
        'بررسی نهایی با حضور کارشناسان دستگاه اجرایی ذی‌ربط جهت اقدام قانونی.',
        suggestion.status == SuggestionStatus.approved ||
            suggestion.status == SuggestionStatus.published,
        'در انتظار تکمیل',
      ),
      (
        'ابلاغ نتیجه و بازخورد نهایی',
        'انتشار گزارش عملکرد و اعلام تصمیم نهایی به شهروند پیشنهاددهنده.',
        suggestion.status == SuggestionStatus.published,
        'در انتظار',
      ),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('مسیر بررسی و پیگیری (کد ${suggestion.id})'),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 1,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          suggestion.title,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.thumb_up_alt_rounded, size: 16, color: AppColors.primary),
                            const SizedBox(width: 6),
                            Text(
                              '${suggestion.supportCount} حمایت مردمی ثبت‌شده',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'مراحل گردش کار و تصمیم‌گیری:',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                ),
                const SizedBox(height: 16),
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: List.generate(steps.length, (index) {
                        final s = steps[index];
                        final isLast = index == steps.length - 1;
                        final done = s.$3;

                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Column(
                              children: [
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor: done ? AppColors.moduleGreen : const Color(0xFFCBD5E1),
                                  child: Icon(
                                    done ? Icons.check : Icons.circle,
                                    size: done ? 16 : 8,
                                    color: Colors.white,
                                  ),
                                ),
                                if (!isLast)
                                  Container(
                                    width: 2,
                                    height: 50,
                                    color: done ? AppColors.moduleGreen : const Color(0xFFE2E8F0),
                                  ),
                              ],
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(bottom: isLast ? 0 : 20),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          s.$1,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: done ? const Color(0xFF1E293B) : const Color(0xFF94A3B8),
                                          ),
                                        ),
                                        Text(
                                          s.$4,
                                          style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      s.$2,
                                      style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        );
                      }),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
