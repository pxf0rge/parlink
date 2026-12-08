import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';

class SharafAddPostDialog extends StatefulWidget {
  final SharafRepository repository;
  final VoidCallback onPostAdded;

  const SharafAddPostDialog({
    super.key,
    required this.repository,
    required this.onPostAdded,
  });

  static Future<void> show(BuildContext context, {
    required SharafRepository repository,
    required VoidCallback onPostAdded,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SharafAddPostDialog(
        repository: repository,
        onPostAdded: onPostAdded,
      ),
    );
  }

  @override
  State<SharafAddPostDialog> createState() => _SharafAddPostDialogState();
}

class _SharafAddPostDialogState extends State<SharafAddPostDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();

  String _format = 'یادداشت';
  String _audience = 'all';
  bool _isSubmitting = false;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      await widget.repository.addPost(
        title: _titleController.text.trim(),
        body: _bodyController.text.trim(),
        format: _format,
        audience: _audience,
      );

      if (!mounted) return;
      widget.onPostAdded();
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('یادداشت تخصصی شما با موفقیت منتشر شد.'),
          backgroundColor: Color(0xFF059669),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطا در انتشار یادداشت: $e'),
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
                  Icon(Iconsax.edit_2_copy, color: AppColors.primaryDark, size: 22),
                  SizedBox(width: 8),
                  Text(
                    'انتشار یادداشت یا تحلیل تخصصی',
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
                  labelText: 'عنوان یادداشت *',
                  filled: true,
                  fillColor: const Color(0xFFF9FAFB),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'عنوان را وارد کنید' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _format,
                decoration: InputDecoration(
                  labelText: 'قالب نوشته',
                  filled: true,
                  fillColor: const Color(0xFFF9FAFB),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: const [
                  DropdownMenuItem(value: 'یادداشت', child: Text('یادداشت کوتاه')),
                  DropdownMenuItem(value: 'گزارش تحلیلی', child: Text('گزارش تحلیلی')),
                  DropdownMenuItem(value: 'نقد سیاستی', child: Text('نقد و تحلیل سیاستی')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _format = val);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _bodyController,
                maxLines: 5,
                decoration: InputDecoration(
                  labelText: 'متن یادداشت تخصصی *',
                  filled: true,
                  fillColor: const Color(0xFFF9FAFB),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'متن یادداشت را وارد کنید' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _audience,
                decoration: InputDecoration(
                  labelText: 'سطح دسترسی و مخاطبان',
                  filled: true,
                  fillColor: const Color(0xFFF9FAFB),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('عمومی (همه اعضا و نمایندگان)')),
                  DropdownMenuItem(value: 'rep', child: Text('فقط نمایندگان مجلس و دفاتر')),
                  DropdownMenuItem(value: 'peer', child: Text('فقط اعضای شبکه نخبگان')),
                  DropdownMenuItem(value: 'private', child: Text('شخصی (پیش‌نویس خودم)')),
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
                          'انتشار در پروفایل شبکه شرف',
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
