import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';

/// فرم ثبت دستی «مسکن» توسط نماینده — نام، استان، شهر، آدرس، تلفن، ظرفیت خالی
/// و چند پارامتر اختیاری (هزینه، شرایط استفاده، توضیح).
class HousingFormPage extends StatefulWidget {
  const HousingFormPage({super.key});

  @override
  State<HousingFormPage> createState() => _HousingFormPageState();
}

class _HousingFormPageState extends State<HousingFormPage> {
  final _nameController = TextEditingController();
  final _provinceController = TextEditingController();
  final _cityController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _capacityController = TextEditingController();
  final _costController = TextEditingController();
  final _eligibilityController = TextEditingController();
  final _descriptionController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _provinceController.dispose();
    _cityController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _capacityController.dispose();
    _costController.dispose();
    _eligibilityController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  /// تبدیل ارقام فارسی/عربی به انگلیسی برای عدد ظرفیت.
  static int _parseCapacity(String raw) {
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    var normalized = raw.trim();
    for (var i = 0; i < 10; i++) {
      normalized = normalized.replaceAll(persian[i], '$i');
      normalized = normalized.replaceAll(arabic[i], '$i');
    }
    final onlyDigits = normalized.replaceAll(RegExp(r'[^\d]'), '');
    final value = int.tryParse(onlyDigits);
    return value == null || value < 0 ? 0 : value;
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _toast('نام مسکن را وارد کنید.');
      return;
    }
    final capacity = _parseCapacity(_capacityController.text);
    if (_capacityController.text.trim().isNotEmpty && capacity == 0) {
      _toast('ظرفیت خالی باید عددی بزرگ‌تر از صفر باشد.');
      return;
    }

    setState(() => _saving = true);
    try {
      final housing = await MockStore.instance.addHousingResource(
        name: name,
        province: _provinceController.text.trim(),
        city: _cityController.text.trim(),
        address: _addressController.text.trim(),
        phone: _phoneController.text.trim(),
        capacity: capacity,
        costLabel: _costController.text.trim(),
        eligibility: _eligibilityController.text.trim(),
        description: _descriptionController.text.trim(),
      );
      if (!mounted) return;
      _toast('مسکن «${housing.name}» ثبت شد و در اپ شهروندان نمایش داده می‌شود.');
      Navigator.of(context).pop(housing);
    } catch (_) {
      if (!mounted) return;
      _toast('ثبت مسکن ناموفق بود. اتصال را بررسی کنید.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('افزودن مسکن'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.backgroundAccent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 20,
                    color: AppColors.primaryDark,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'این مسکن بلافاصله در فهرست «مسکن‌ها» ثبت می‌شود و شهروندان '
                      'در اپ پارلینک با فیلتر استان/شهر می‌توانند روی آن درخواست اسکان بدهند.',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w600,
                        height: 1.6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'نام مسکن *',
              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              textInputAction: TextInputAction.next,
              decoration: _field('مثلاً: مسکن حمایتی دفتر نماینده — مشهد'),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'استان',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _provinceController,
                        textInputAction: TextInputAction.next,
                        decoration: _field('مثلاً: خراسان رضوی'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'شهر',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _cityController,
                        textInputAction: TextInputAction.next,
                        decoration: _field('مثلاً: مشهد'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'آدرس',
              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _addressController,
              textInputAction: TextInputAction.next,
              decoration: _field('آدرس کامل مسکن'),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'شماره تلفن',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _phoneController,
                        textInputAction: TextInputAction.next,
                        keyboardType: TextInputType.phone,
                        decoration: _field('مثلاً: ۰۵۱-۳۲۲۰۰۰۰۰'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'ظرفیت خالی (نفر) *',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _capacityController,
                        textInputAction: TextInputAction.next,
                        keyboardType: TextInputType.number,
                        decoration: _field('مثلاً: ۲۵'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'هزینه (اختیاری)',
              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _costController,
              textInputAction: TextInputAction.next,
              decoration: _field('مثلاً: رایگان / نیم‌بها'),
            ),
            const SizedBox(height: 18),
            Text(
              'شرایط استفاده (اختیاری)',
              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _eligibilityController,
              textInputAction: TextInputAction.next,
              decoration: _field('مثلاً: خانواده‌های معرفی‌شده دفتر'),
            ),
            const SizedBox(height: 18),
            Text(
              'توضیحات (اختیاری)',
              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _descriptionController,
              minLines: 3,
              maxLines: 6,
              maxLength: 400,
              decoration: _field('توضیح کوتاه درباره این مسکن…'),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(
                _saving ? 'در حال ثبت…' : 'ثبت مسکن',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _field(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: const TextStyle(color: AppColors.textMuted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.border),
      ),
    );
  }
}