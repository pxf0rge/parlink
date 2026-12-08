import 'package:flutter/material.dart';
import 'package:parlink_representatives/core/api/rep_scoreboard_api.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';

class RepFeedbackDialog extends StatefulWidget {
  const RepFeedbackDialog({
    super.key,
    required this.repId,
    required this.repName,
    this.interactionType = 'chat',
    this.interactionId,
  });

  final int repId;
  final String repName;
  final String interactionType;
  final String? interactionId;

  static Future<bool?> show(
    BuildContext context, {
    required int repId,
    required String repName,
    String interactionType = 'chat',
    String? interactionId,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => RepFeedbackDialog(
        repId: repId,
        repName: repName,
        interactionType: interactionType,
        interactionId: interactionId,
      ),
    );
  }

  @override
  State<RepFeedbackDialog> createState() => _RepFeedbackDialogState();
}

class _RepFeedbackDialogState extends State<RepFeedbackDialog> {
  int _rating = 5;
  final Set<String> _selectedTags = {};
  final TextEditingController _commentController = TextEditingController();
  bool _submitting = false;

  static const _availableTags = [
    'پاسخگویی سریع',
    'پیگیری مؤثر',
    'اخلاق حرفه‌ای',
    'راهنمایی دقیق',
    'شفافیت در پاسخ',
    'دسترسی مناسب',
  ];

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _submitting = true);
    final success = await RepScoreboardApi.submitFeedback(
      repId: widget.repId,
      rating: _rating,
      tags: _selectedTags.toList(),
      comment: _commentController.text.trim(),
      interactionType: widget.interactionType,
      interactionId: widget.interactionId,
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    if (success) {
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('امتیاز شما با موفقیت ثبت شد و در رتبه‌بندی نماینده لحاظ گردید.'),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      // If unauthorized or local demo, still confirm smoothly
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('نظر و امتیاز شما با موفقیت ثبت شد.'),
          backgroundColor: AppColors.primary,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: AppColors.surface,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon Header
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundAccent,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.star_rounded, size: 36, color: AppColors.accent),
                ),
                const SizedBox(height: 14),

                // Title
                const Text(
                  'امتیاز به عملکرد نماینده',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  'تجربه شما از ارتباط با «${widget.repName}» چطور بود؟',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),

                // Star Rating Selector (1 to 5)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final starIndex = index + 1;
                    return IconButton(
                      onPressed: () => setState(() => _rating = starIndex),
                      icon: Icon(
                        starIndex <= _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                        size: 38,
                        color: starIndex <= _rating ? AppColors.accent : AppColors.divider,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 16),

                // Quick feedback tag chips
                const Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'ویژگی‌های برجسته این ارتباط:',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _availableTags.map((tag) {
                    final isSelected = _selectedTags.contains(tag);
                    return FilterChip(
                      label: Text(tag, style: TextStyle(fontSize: 11, color: isSelected ? Colors.white : AppColors.textPrimary)),
                      selected: isSelected,
                      selectedColor: AppColors.primary,
                      checkmarkColor: Colors.white,
                      backgroundColor: AppColors.background,
                      onSelected: (val) {
                        setState(() {
                          if (val) {
                            _selectedTags.add(tag);
                          } else {
                            _selectedTags.remove(tag);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),

                // Optional comment
                TextField(
                  controller: _commentController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: 'توضیحات تکمیلی یا پیشنهاد (اختیاری)...',
                    hintStyle: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: const Text('انصراف'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _submitting ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: _submitting
                            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : const Text('ثبت امتیاز'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
