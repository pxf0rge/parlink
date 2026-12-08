import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';

class SharafAddWorkDialog extends StatefulWidget {
  final SharafRepository repository;
  final VoidCallback onWorkAdded;

  const SharafAddWorkDialog({
    super.key,
    required this.repository,
    required this.onWorkAdded,
  });

  static Future<void> show(BuildContext context, {
    required SharafRepository repository,
    required VoidCallback onWorkAdded,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SharafAddWorkDialog(
        repository: repository,
        onWorkAdded: onWorkAdded,
      ),
    );
  }

  @override
  State<SharafAddWorkDialog> createState() => _SharafAddWorkDialogState();
}

class _SharafAddWorkDialogState extends State<SharafAddWorkDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _summaryController = TextEditingController();
  final _resultController = TextEditingController();
  final _roleController = TextEditingController();
  final _urlController = TextEditingController();

  String _workType = 'پروژه';
  String _audience = 'all';
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _summaryController.dispose();
    _resultController.dispose();
    _roleController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      await widget.repository.addPortfolioWork(
        title: _titleController.text.trim(),
        workType: _workType,
        summary: _summaryController.text.trim(),
        result: _resultController.text.trim(),
        roleContribution: _roleController.text.trim(),
        url: _urlController.text.trim().isNotEmpty ? _urlController.text.trim() : null,
        audience: _audience,
      );

      if (!mounted) return;
      widget.onWorkAdded();
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('نمونه‌کار جدید با موفقیت به پروفایل شما افزوده شد.'),
          backgroundColor: Color(0xFF059669),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطا در ثبت نمونه‌کار: $e'),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Iconsax.briefcase_copy, color: AppColors.primaryDark, size: 22),
                  SizedBox(width: 8),
                  Text(
                    'افزودن نمونه‌کار تخصصی به پورتفولیو',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  labelText: 'عنوان نمونه‌کار یا پروژه *',
                  filled: true,
                  fillColor: const Color(0xFFF9FAFB),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'عنوان را وارد کنید' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _workType,
                decoration: InputDecoration(
                  labelText: 'نوع نمونه‌کار',
                  filled: true,
                  fillColor: const Color(0xFFF9FAFB),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: const [
                  DropdownMenuItem(value: 'پروژه', child: Text('پروژه اجرایی')),
                  DropdownMenuItem(value: 'مقاله پژوهشی', child: Text('مقاله یا یادداشت پژوهشی')),
                  DropdownMenuItem(value: 'طرح صنعتی', child: Text('طرح یا پایلوت صنعتی')),
                  DropdownMenuItem(value: 'ثبت اختراع', child: Text('اختراع یا نوآوری')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _workType = val);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _summaryController,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'خلاصه مسئله و راه‌حل',
                  filled: true,
                  fillColor: const Color(0xFFF9FAFB),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _resultController,
                decoration: InputDecoration(
                  labelText: 'دستاورد یا نتیجه عددی/کیفی',
                  filled: true,
                  fillColor: const Color(0xFFF9FAFB),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _roleController,
                decoration: InputDecoration(
                  labelText: 'نقش شما در این کار (مثلاً مدیر پروژه، طراح فنی)',
                  filled: true,
                  fillColor: const Color(0xFFF9FAFB),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _audience,
                decoration: InputDecoration(
                  labelText: 'مخاطب هدف و سطح دسترسی',
                  filled: true,
                  fillColor: const Color(0xFFF9FAFB),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('عمومی (همه اعضا و نمایندگان)')),
                  DropdownMenuItem(value: 'rep', child: Text('فقط نمایندگان مجلس و دفاتر')),
                  DropdownMenuItem(value: 'peer', child: Text('فقط اعضای شبکه نخبگان')),
                  DropdownMenuItem(value: 'private', child: Text('شخصی (فقط خودم)')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _audience = val);
                },
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryDark,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text(
                          'ذخیره نمونه‌کار در پروفایل',
                          style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.w800),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
