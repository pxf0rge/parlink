import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/features/city_council/data/city_council_repository.dart';

/// فرم ثبت پیشنهاد جدید برای شورای اسلامی شهر — کاملاً مجزا از پیشنهادهای مجلس
class CreateCouncilSuggestionPage extends StatefulWidget {
  const CreateCouncilSuggestionPage({this.cityId, super.key});

  final int? cityId;

  @override
  State<CreateCouncilSuggestionPage> createState() =>
      _CreateCouncilSuggestionPageState();
}

class _CreateCouncilSuggestionPageState
    extends State<CreateCouncilSuggestionPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _districtController = TextEditingController();

  final _repo = CityCouncilRepository();
  bool _submitting = false;

  static const _commissions = [
    'عمران و حمل‌ونقل',
    'خدمات و سلامت شهری',
    'فرهنگی و امور اجتماعی',
    'برنامه و بودجه',
    'نظارت و حقوقی',
  ];

  String _selectedCommission = 'عمران و حمل‌ونقل';

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _districtController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);

    final ok = await _repo.createSuggestion(
      councilId: widget.cityId,
      commissionTitle: _selectedCommission,
      district: _districtController.text.trim().isEmpty
          ? null
          : _districtController.text.trim(),
      title: _titleController.text.trim(),
      description: _descController.text.trim(),
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('پیشنهاد شما برای شورای اسلامی شهر با موفقیت ثبت شد.'),
          backgroundColor: AppColors.moduleGreen,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'خطا در ثبت پیشنهاد. لطفاً اتصال اینترنت را بررسی و دوباره تلاش کنید.',
          ),
          backgroundColor: AppColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: parlinkAppBar(
          context,
          title: 'ثبت پیشنهاد به شورای شهر',
        ),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // بنر راهنما
                SurfaceCard(
                  padding: const EdgeInsets.all(16),
                  radius: 18,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.moduleOrange.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          ParlinkIcons.lamp,
                          color: AppColors.moduleOrange,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'پیشنهاد ویژه مدیریت شهری و شورا',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                                color: AppColors.primaryDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'پیشنهاد شما مستقیماً در حوزه شهری، محله‌ای و کمیسیون‌های مربوطه در شورای اسلامی شهر بررسی می‌شود و سایر شهروندان نیز می‌توانند از آن حمایت کنند.',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // انتخاب کمیسیون
                Text(
                  'کمیسیون تخصصی مرتبط',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _commissions.map((c) {
                    final isSel = c == _selectedCommission;
                    return ChoiceChip(
                      label: Text(c),
                      selected: isSel,
                      onSelected: (val) {
                        if (val) setState(() => _selectedCommission = c);
                      },
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isSel ? Colors.white : AppColors.textSecondary,
                      ),
                      backgroundColor: AppColors.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: isSel ? AppColors.primary : AppColors.border,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),

                // منطقه / محله
                Text(
                  'منطقه یا محله شهری (اختیاری)',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _districtController,
                  decoration: InputDecoration(
                    hintText: 'مثلاً: منطقه ۶، خیابان کارگر شمالی',
                    hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
                    prefixIcon: const Icon(Icons.location_on_outlined, size: 20),
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // عنوان پیشنهاد
                Text(
                  'عنوان پیشنهاد',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _titleController,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'لطفاً عنوان پیشنهاد را بنویسید.';
                    }
                    if (v.trim().length < 5) {
                      return 'عنوان باید حداقل ۵ حرف داشته باشد.';
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    hintText: 'مثلاً: ایجاد خط اتوبوس تندرو در مسیر جدید',
                    hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
                    prefixIcon: const Icon(Icons.title_rounded, size: 20),
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // شرح کامل
                Text(
                  'شرح کامل پیشنهاد یا مطالبه',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _descController,
                  maxLines: 5,
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) {
                      return 'لطفاً شرح پیشنهاد خود را وارد کنید.';
                    }
                    if (v.trim().length < 15) {
                      return 'شرح پیشنهاد باید حداقل ۱۵ حرف باشد.';
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    hintText:
                        'مشکل وضع موجود را توضیح دهید و راه‌حل پیشنهادی خود را بنویسید...',
                    hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding: const EdgeInsets.all(16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: AppColors.primary),
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                // دکمه ثبت
                FilledButton.icon(
                  onPressed: _submitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primaryDark,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 20),
                  label: Text(
                    _submitting ? 'در حال ارسال...' : 'ثبت نهایی پیشنهاد شهری',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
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
