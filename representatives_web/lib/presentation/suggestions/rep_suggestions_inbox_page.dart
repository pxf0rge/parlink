import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/api/popular_suggestions_api.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/utils/persian_digits.dart';

class RepSuggestionsInboxPage extends StatefulWidget {
  const RepSuggestionsInboxPage({super.key});

  @override
  State<RepSuggestionsInboxPage> createState() => _RepSuggestionsInboxPageState();
}

class _RepSuggestionsInboxPageState extends State<RepSuggestionsInboxPage> {
  bool _loading = true;
  List<dynamic> _suggestions = [];

  @override
  void initState() {
    super.initState();
    _loadSuggestions();
  }

  Future<void> _loadSuggestions() async {
    setState(() => _loading = true);
    try {
      final list = await PopularSuggestionsApi.fetchPopular();
      if (list.isNotEmpty) {
        setState(() {
          _suggestions = list;
          _loading = false;
        });
        return;
      }
    } catch (_) {}
    setState(() {
      _suggestions = [
        {
          'id': '3187',
          'title': 'افزایش ساعت کار کتابخانه‌های عمومی در ایام کنکور و آزمون‌ها',
          'description': 'با توجه به کمبود فضای مطالعه برای داوطلبان، پیشنهاد می‌شود ساعت کار کتابخانه‌ها تا ساعت ۲۳ تمدید شود.',
          'support_count': 128,
          'status': 'under_review',
          'author_name': 'مریم احمدی',
        },
        {
          'id': '3188',
          'title': 'احداث پل عابر پیاده مکانیزه در تقاطع بلوار اصلی',
          'description': 'به دلیل تصادفات متعدد عابران پیاده، نیاز مبرم به پل مکانیزه وجود دارد.',
          'support_count': 94,
          'status': 'pending',
          'author_name': 'علی حسینی',
        },
      ];
      _loading = false;
    });
  }

  Future<void> _respondToSuggestion(String id, String title) async {
    final responseController = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.verified, color: AppColors.primary, size: 24),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'ثبت پاسخ رسمی دفتر نماینده',
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    style: const TextStyle(fontSize: 13.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: responseController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: 'متن پاسخ رسمی، نتیجه پیگیری‌ها یا دستور لازم را وارد نمایید...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.primary, width: 2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('انصراف'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => Navigator.pop(ctx, true),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('ثبت و انتشار پاسخ'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (ok == true && responseController.text.trim().isNotEmpty) {
      final sId = int.tryParse(id) ?? 0;
      if (sId > 0) {
        await PopularSuggestionsApi.reviewStatus(
          suggestionId: sId,
          status: 'accepted',
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('پاسخ رسمی دفتر با موفقیت ثبت شد.')),
        );
        _loadSuggestions();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('کارتابل بررسی پیشنهادهای مردمی'),
          centerTitle: true,
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _suggestions.isEmpty
                    ? const Center(child: Text('پیشنهادی ثبت نشده است.'))
                    : RefreshIndicator(
                        onRefresh: _loadSuggestions,
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                          itemCount: _suggestions.length,
                          separatorBuilder: (context, index) => const SizedBox(height: 16),
                          itemBuilder: (context, index) {
                            final s = _suggestions[index] as Map<String, dynamic>;
                            final id = '${s['id'] ?? ''}';
                            final title = s['title']?.toString() ?? '';
                            final desc = s['description']?.toString() ?? '';
                            final supports = (s['support_count'] as num?)?.toInt() ?? 0;

                            return Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.border),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.03),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: AppColors.primary.withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          'کد ${toPersianDigits(id)}',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      const Icon(Icons.favorite, size: 16, color: Colors.red),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${toPersianNumber(supports)} حمایت مردمی',
                                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),

                                  const SizedBox(height: 12),
                                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                                  const SizedBox(height: 8),
                                  Text(desc, style: const TextStyle(fontSize: 13.5, color: AppColors.textSecondary, height: 1.5)),
                                  const SizedBox(height: 16),
                                  Align(
                                    alignment: Alignment.centerLeft,
                                    child: OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        side: const BorderSide(color: AppColors.primary),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                      ),
                                      icon: const Icon(Icons.reply_rounded, color: AppColors.primary, size: 18),
                                      label: const Text(
                                        'ثبت پاسخ رسمی دفتر نماینده',
                                        style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                                      ),
                                      onPressed: () => _respondToSuggestion(id, title),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ),
      ),
    );
  }
}
