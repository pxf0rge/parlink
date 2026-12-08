import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/widgets/common.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';

/// فرم ثبت تجربه برای بخش «انتقال تجربه».
class ExperienceFormPage extends StatefulWidget {
  const ExperienceFormPage({super.key});

  @override
  State<ExperienceFormPage> createState() => _ExperienceFormPageState();
}

class _ExperienceFormPageState extends State<ExperienceFormPage> {
  static const _topics = <String>[
    'انرژی',
    'تعهدات ارزی',
    'آموزش',
    'خدمات دفتر',
    'عمران',
    'آب و کشاورزی',
    'سلامت',
    'معیشت',
    'عمومی',
  ];

  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  final _periodController = TextEditingController();
  String _topic = _topics.first;
  bool _isVeteran = true;
  bool _saving = false;

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    _periodController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    final body = _bodyController.text.trim();
    if (title.isEmpty) {
      _toast('عنوان تجربه را وارد کنید.');
      return;
    }
    if (body.length < 20) {
      _toast('شرح تجربه را کامل‌تر بنویسید (حداقل چند جمله).');
      return;
    }

    setState(() => _saving = true);
    final experience = await MockStore.instance.shareExperience(
      topic: _topic,
      title: title,
      body: body,
      periodLabel: _periodController.text.trim(),
      isVeteran: _isVeteran,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (experience == null) {
      _toast('ثبت تجربه ناموفق بود.');
      return;
    }
    showToast(context, 'تجربه «${experience.title}» ثبت شد.');
    Navigator.of(context).pop(true);
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  InputDecoration _field(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.border.withValues(alpha: 0.7)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: AppColors.border.withValues(alpha: 0.7)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      );

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        title: const Text('ثبت تجربه'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          GroupCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.primary.withValues(alpha: 0.9),
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'تجربه عملی پیگیری، نامه‌نگاری یا مدیریت دفتر را بنویسید '
                    'تا نمایندگان دیگر — به‌ویژه تازه‌واردها — از آن استفاده کنند.',
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'موضوع *',
            style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            key: ValueKey(_topic),
            initialValue: _topic,
            decoration: _field('موضوع تجربه'),
            items: [
              for (final t in _topics)
                DropdownMenuItem(value: t, child: Text(t)),
            ],
            onChanged: (v) {
              if (v == null) return;
              setState(() => _topic = v);
            },
          ),
          const SizedBox(height: 14),
          Text(
            'عنوان تجربه *',
            style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _titleController,
            textInputAction: TextInputAction.next,
            decoration: _field('مثلاً: ساماندهی مراجعات مردمی در ماه‌های پرترافیک'),
          ),
          const SizedBox(height: 14),
          Text(
            'شرح تجربه *',
            style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _bodyController,
            maxLines: 7,
            decoration: _field(
              'مراحل کار، دستگاه‌های درگیر، نتیجه و توصیه به همکاران…',
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'دوره خدمت (اختیاری)',
            style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _periodController,
            textInputAction: TextInputAction.done,
            decoration: _field('مثلاً: دوره دهم و یازدهم'),
          ),
          const SizedBox(height: 8),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'نماینده باتجربه / ادوار قبل',
              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              'برای برجسته‌سازی تجربه نمایندگان قدیمی‌تر',
              style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
            value: _isVeteran,
            activeTrackColor: AppColors.primary.withValues(alpha: 0.45),
            onChanged: (v) => setState(() => _isVeteran = v),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.4,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'ثبت و انتشار تجربه',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
