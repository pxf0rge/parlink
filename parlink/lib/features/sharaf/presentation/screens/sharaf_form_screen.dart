import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:parlink/core/permissions/media_permissions.dart';
import 'package:parlink/core/router/app_shell_nav.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_record_model.dart';
import 'package:parlink/features/sharaf/data/repositories/sharaf_repository_impl.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_auth_cubit.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_ai_studio_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_workspace_screen.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_attachment_tile.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_back_header.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_revision_banner.dart';

/// مدل تنظیمات فیلدهای فرم، دقیقاً مطابق نسخهٔ وب دمو
class _SharafFormFieldDef {
  final String key;
  final String label;
  final String? hint;
  final bool isTextArea;
  final int minLines;
  final List<String>? options;
  final bool isRequired;

  const _SharafFormFieldDef({
    required this.key,
    required this.label,
    this.hint,
    this.isTextArea = false,
    this.minLines = 1,
    this.options,
    this.isRequired = true,
  });
}

class _SharafFormDef {
  final String title;
  final String subtitle;
  final String intro;
  final String submitText;
  final String imageAsset;
  final List<_SharafFormFieldDef> fields;

  const _SharafFormDef({
    required this.title,
    required this.subtitle,
    required this.intro,
    required this.submitText,
    required this.imageAsset,
    required this.fields,
  });
}

/// نقشه پیکربندی فرم‌ها بر اساس نوع فعالیت (FORMS)
final Map<String, _SharafFormDef> _formDefs = {
  'research': const _SharafFormDef(
    title: 'معرفی پژوهش',
    subtitle: 'از ثبت تا بازخورد؛ متن کوتاه و روشن کافی است',
    intro: 'خلاصهٔ مرتبط کافی است. این معرفی، ابتدا در سابقهٔ شما ثبت می‌شود.',
    submitText: 'ثبت و دیدن مسائل مرتبط',
    imageAsset: 'assets/images/sharaf/file.webp',
    fields: [
      _SharafFormFieldDef(
        key: 'title',
        label: 'عنوان پژوهش',
        hint: 'یک عنوان کوتاه و مشخص؛ برای نمونه «بررسی نشتی آب مدرسه».',
      ),
      _SharafFormFieldDef(
        key: 'summary',
        label: 'مسئله و یافتهٔ اصلی',
        hint: 'اصل موضوع را ساده توضیح دهید؛ مشاهده یا یافته را از برداشت جدا کنید.',
        isTextArea: true,
        minLines: 4,
      ),
      _SharafFormFieldDef(
        key: 'evidence',
        label: 'شواهد و محدودیت پژوهش',
        hint: 'منبع یا شاهد چیست؟ چه چیزی هنوز معلوم نیست؟',
        isTextArea: true,
        minLines: 4,
      ),
      _SharafFormFieldDef(
        key: 'use',
        label: 'پژوهش به چه تصمیمی کمک می‌کند؟',
        isTextArea: true,
        minLines: 3,
      ),
    ],
  ),
  'pilot': const _SharafFormDef(
    title: 'پیشنهاد اجرای آزمایشی',
    subtitle: 'از ثبت تا بازخورد؛ متن کوتاه و روشن کافی است',
    intro: 'پیشنهاد برای بررسی است؛ پذیرش آن به معنی تأمین مالی یا مجوز اجرا نیست.',
    submitText: 'ارسال پیشنهاد برای بررسی',
    imageAsset: 'assets/images/sharaf/bulb.webp',
    fields: [
      _SharafFormFieldDef(
        key: 'title',
        label: 'نام راهکار',
        hint: 'یک عنوان کوتاه و مشخص؛ برای نمونه «بررسی نشتی آب مدرسه».',
      ),
      _SharafFormFieldDef(
        key: 'summary',
        label: 'راهکار چه مشکلی را حل می‌کند؟',
        hint: 'اصل موضوع را ساده توضیح دهید؛ مشاهده یا یافته را از برداشت جدا کنید.',
        isTextArea: true,
        minLines: 4,
      ),
      _SharafFormFieldDef(
        key: 'scope',
        label: 'محل کلی، مدت و مقیاس اجرای آزمایشی',
        hint: 'حدود آزمایش را بنویسید؛ محل کلی، مدت و تعداد نمونه.',
        isTextArea: true,
        minLines: 3,
      ),
      _SharafFormFieldDef(
        key: 'needs',
        label: 'امکانات و همکاری‌های لازم',
        isTextArea: true,
        minLines: 3,
      ),
      _SharafFormFieldDef(
        key: 'measure',
        label: 'نتیجه را چطور ارزیابی می‌کنید؟',
        hint: 'یک معیار قبل و بعد، همراه روش اندازه‌گیری مشخص کنید.',
        isTextArea: true,
        minLines: 3,
      ),
    ],
  ),
  'lesson': const _SharafFormDef(
    title: 'ثبت تجربهٔ کاربردی',
    subtitle: 'از ثبت تا بازخورد؛ متن کوتاه و روشن کافی است',
    intro: 'یک تجربهٔ مشخص را بیان کنید؛ جزئیات شخصی یا محرمانه را وارد نکنید.',
    submitText: 'ارسال تجربه برای بررسی',
    imageAsset: 'assets/images/sharaf/file.webp',
    fields: [
      _SharafFormFieldDef(
        key: 'title',
        label: 'عنوان تجربه',
        hint: 'یک عنوان کوتاه و مشخص؛ برای نمونه «بررسی نشتی آب مدرسه».',
      ),
      _SharafFormFieldDef(
        key: 'summary',
        label: 'مسئله چه بود؟',
        hint: 'اصل موضوع را ساده توضیح دهید؛ مشاهده یا یافته را از برداشت جدا کنید.',
        isTextArea: true,
        minLines: 4,
      ),
      _SharafFormFieldDef(
        key: 'action',
        label: 'چه کردید؟',
        isTextArea: true,
        minLines: 3,
      ),
      _SharafFormFieldDef(
        key: 'result',
        label: 'چه نتیجه‌ای داشت؟',
        isTextArea: true,
        minLines: 3,
      ),
      _SharafFormFieldDef(
        key: 'lesson',
        label: 'چه درسی دارد و در چه شرایطی کاربرد دارد؟',
        isTextArea: true,
        minLines: 3,
      ),
    ],
  ),
  'field': const _SharafFormDef(
    title: 'افزودن به گزارش مشترک',
    subtitle: 'از ثبت تا بازخورد؛ متن کوتاه و روشن کافی است',
    intro: 'مشاهدهٔ شما در کنار گزارش‌های دیگر بررسی می‌شود. نام مشارکت‌کننده و منبع گزارش حفظ می‌شود.',
    submitText: 'ارسال مشاهده',
    imageAsset: 'assets/images/sharaf/file.webp',
    fields: [
      _SharafFormFieldDef(
        key: 'title',
        label: 'عنوان مشاهده',
        hint: 'یک عنوان کوتاه و مشخص؛ برای نمونه «بررسی نشتی آب مدرسه».',
      ),
      _SharafFormFieldDef(
        key: 'location',
        label: 'محل کلی؛ بدون نشانی شخصی',
        hint: 'نام محله یا محدودهٔ عمومی کافی است؛ نشانی شخصی لازم نیست.',
      ),
      _SharafFormFieldDef(
        key: 'summary',
        label: 'چه چیزی مشاهده کردید؟',
        hint: 'اصل موضوع را ساده توضیح دهید؛ مشاهده یا یافته را از برداشت جدا کنید.',
        isTextArea: true,
        minLines: 4,
      ),
      _SharafFormFieldDef(
        key: 'evidence',
        label: 'شاهد و محدودیت مشاهده',
        hint: 'منبع یا شاهد چیست؟ چه چیزی هنوز معلوم نیست؟',
        isTextArea: true,
        minLines: 3,
      ),
      _SharafFormFieldDef(
        key: 'suggestion',
        label: 'پیشنهاد شما',
        isTextArea: true,
        minLines: 3,
      ),
    ],
  ),
  'assignment': const _SharafFormDef(
    title: 'ارسال فعالیت دانشجویی',
    subtitle: 'از ثبت تا بازخورد؛ متن کوتاه و روشن کافی است',
    intro: 'موضوع فعالیت را در صفحهٔ فعالیت بررسی کنید و یافته و پاسخ خودتان را بنویسید.',
    submitText: 'ارسال برای راهنما',
    imageAsset: 'assets/images/sharaf/file.webp',
    fields: [
      _SharafFormFieldDef(
        key: 'title',
        label: 'عنوان فعالیت',
        hint: 'یک عنوان کوتاه و مشخص؛ برای نمونه «بررسی نشتی آب مدرسه».',
      ),
      _SharafFormFieldDef(
        key: 'summary',
        label: 'یافته و تحقیق شما',
        hint: 'اصل موضوع و یافتهٔ پژوهشی خود را ساده و مستند توضیح دهید.',
        isTextArea: true,
        minLines: 4,
      ),
      _SharafFormFieldDef(
        key: 'question',
        label: 'پرسش یا نکتهٔ قابل بررسی',
        hint: 'اگر پرسش یا ابهام تکمیلی دربارهٔ این موضوع دارید، اینجا بنویسید.',
        isTextArea: true,
        minLines: 3,
      ),
    ],
  ),
  'question': const _SharafFormDef(
    title: 'پرسش برای نشست تخصصی',
    subtitle: 'از ثبت تا بازخورد؛ متن کوتاه و روشن کافی است',
    intro: 'این پرسش برای دبیر نشست شرف ارسال می‌شود. هماهنگی مصاحبه با دفتر در بخش مشترک پارلینک قرار دارد.',
    submitText: 'ارسال پرسش به دبیر نشست',
    imageAsset: 'assets/images/sharaf/media.webp',
    fields: [
      _SharafFormFieldDef(
        key: 'title',
        label: 'موضوع پرسش',
        hint: 'یک عنوان کوتاه و مشخص؛ برای نمونه «بررسی نشتی آب مدرسه».',
      ),
      _SharafFormFieldDef(
        key: 'summary',
        label: 'متن پرسش',
        hint: 'اصل موضوع را ساده توضیح دهید؛ مشاهده یا یافته را از برداشت جدا کنید.',
        isTextArea: true,
        minLines: 4,
      ),
      _SharafFormFieldDef(
        key: 'source',
        label: 'کدام بخش بسته، مبنای پرسش شماست؟',
        hint: 'عنوان بخش یا نکته‌ای از بسته را ذکر کنید.',
        isTextArea: true,
        minLines: 3,
      ),
    ],
  ),
  'issue': const _SharafFormDef(
    title: 'پیشنهاد یک مسئله',
    subtitle: 'از ثبت تا بازخورد؛ متن کوتاه و روشن کافی است',
    intro: 'مسئله پس از بررسی مسئول شبکه، برای مخاطبان مناسب منتشر می‌شود.',
    submitText: 'ارسال مسئله برای بررسی',
    imageAsset: 'assets/images/sharaf/target.webp',
    fields: [
      _SharafFormFieldDef(
        key: 'title',
        label: 'عنوان مسئله',
        hint: 'یک عنوان کوتاه و مشخص؛ برای نمونه «بررسی دسترسی به فضای عمومی».',
      ),
      _SharafFormFieldDef(
        key: 'category',
        label: 'حوزه یا کمیسیون مرتبط (اختیاری)',
        hint: 'مثلاً اجتماعی و شهری، فناوری و کسب‌وکار، آب و محیط زیست یا انرژی',
        isRequired: false,
      ),
      _SharafFormFieldDef(
        key: 'summary',
        label: 'مسئله و افراد یا مجموعه‌های درگیر',
        hint: 'اصل موضوع را ساده توضیح دهید؛ مشاهده یا یافته را از برداشت جدا کنید.',
        isTextArea: true,
        minLines: 4,
      ),
      _SharafFormFieldDef(
        key: 'evidence',
        label: 'شواهد اولیه و موارد نامعلوم',
        hint: 'منبع یا شاهد چیست؟ چه چیزی هنوز معلوم نیست؟',
        isTextArea: true,
        minLines: 3,
      ),
      _SharafFormFieldDef(
        key: 'output',
        label: 'چه خروجی‌ای از همکاری انتظار دارید؟',
        isTextArea: true,
        minLines: 3,
      ),
    ],
  ),
  'output': const _SharafFormDef(
    title: 'ارسال نتیجهٔ همکاری',
    subtitle: 'از ثبت تا بازخورد؛ متن کوتاه و روشن کافی است',
    intro: 'نتیجه برای مسئول گروه ارسال می‌شود. او می‌تواند توضیح بیشتر یا اصلاح بخواهد.',
    submitText: 'ارسال نتیجه برای بررسی',
    imageAsset: 'assets/images/sharaf/file.webp',
    fields: [
      _SharafFormFieldDef(
        key: 'title',
        label: 'عنوان نتیجه',
        hint: 'یک عنوان کوتاه و مشخص؛ برای نمونه «بررسی نشتی آب مدرسه».',
      ),
      _SharafFormFieldDef(
        key: 'summary',
        label: 'متن نتیجه یا خلاصهٔ پیشنهاد',
        hint: 'اصل موضوع را ساده توضیح دهید؛ مشاهده یا یافته را از برداشت جدا کنید.',
        isTextArea: true,
        minLines: 4,
      ),
      _SharafFormFieldDef(
        key: 'evidence',
        label: 'شواهد، منابع و محدودیت‌ها',
        hint: 'منبع یا شاهد چیست؟ چه چیزی هنوز معلوم نیست؟',
        isTextArea: true,
        minLines: 3,
      ),
    ],
  ),
  'support': const _SharafFormDef(
    title: 'درخواست همکاری یا شتاب‌دهی',
    subtitle: 'از ثبت تا بازخورد؛ متن کوتاه و روشن کافی است',
    intro: 'درخواست شما برای مسئول بررسی شبکه ثبت می‌شود؛ پیگیری و پاسخ از بخش «ارسال‌های من» قابل مشاهده است.',
    submitText: 'ثبت درخواست',
    imageAsset: 'assets/images/sharaf/brief.webp',
    fields: [
      _SharafFormFieldDef(
        key: 'title',
        label: 'عنوان درخواست',
        hint: 'یک عنوان کوتاه و مشخص؛ برای نمونه «بررسی نشتی آب مدرسه».',
      ),
      _SharafFormFieldDef(
        key: 'requestType',
        label: 'نوع درخواست',
        options: ['همکاری تخصصی', 'بررسی برای شتاب‌دهی'],
      ),
      _SharafFormFieldDef(
        key: 'summary',
        label: 'چه همکاری‌ای نیاز دارید؟',
        hint: 'اصل موضوع را ساده توضیح دهید؛ مشاهده یا یافته را از برداشت جدا کنید.',
        isTextArea: true,
        minLines: 4,
      ),
      _SharafFormFieldDef(
        key: 'capacity',
        label: 'چه توانمندی یا خروجی اولیه‌ای دارید؟',
        isTextArea: true,
        minLines: 3,
      ),
    ],
  ),
};

/// صفحهٔ معرفی پژوهش و فرم‌های ثبت مشارکت در پارلینک شرف
/// طراحی دقیقاً منطبق با وب‌سایت https://parlinkapp.ir/sharaf/app/ و اسکرین‌شات دمو
class SharafFormScreen extends StatefulWidget {
  final String issueId;
  final String issueTitle;
  final String? kind;
  final SharafRecordModel? editingRecord;
  final SharafRepository? repository;
  final String? initialTitle;
  final Map<String, dynamic>? initialFields;
  final Map<String, dynamic>? extraFields;
  final bool returnToPreviousOnSubmit;

  const SharafFormScreen({
    super.key,
    this.issueId = 'water',
    this.issueTitle = 'کاهش هدررفت آب در شهرستان نمونه',
    this.kind,
    this.editingRecord,
    this.repository,
    this.initialTitle,
    this.initialFields,
    this.extraFields,
    this.returnToPreviousOnSubmit = false,
  });

  @override
  State<SharafFormScreen> createState() => _SharafFormScreenState();
}

class _SharafFormScreenState extends State<SharafFormScreen> {
  late final SharafRepository _repo;
  final _formKey = GlobalKey<FormState>();

  final Map<String, TextEditingController> _controllers = {};
  late String _kind;
  String _visibility = 'group_only';
  bool _privacyConsent = false;
  bool _isSubmitting = false;

  String? _attachedFileUrl;
  String? _attachedFileName;
  int? _attachedFileSize;
  bool _isUploadingAttachment = false;

  bool get _isEditingExisting => widget.editingRecord != null;
  bool get _isDraftEdit => widget.editingRecord?.isDraft == true;
  bool get _isRevision => widget.editingRecord?.isReviseRequested == true;
  bool get _isLockedSubmitted =>
      widget.editingRecord != null && !widget.editingRecord!.canEdit;
  bool get _canChooseDraft =>
      widget.editingRecord == null || widget.editingRecord!.isDraft;

  _SharafFormDef get _currentDef =>
      _formDefs[_kind == 'student' ? 'assignment' : _kind] ??
      _formDefs['research']!;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? SharafRepositoryImpl();

    final rec = widget.editingRecord;
    if (rec != null) {
      _kind = rec.kind;
      _visibility = rec.isDraft
          ? 'draft'
          : (rec.visibility == 'public_summary' ? 'public_summary' : 'group_only');
      _controllers['title'] = TextEditingController(text: rec.title);
      rec.fieldsData.forEach((k, v) {
        _controllers[k] = TextEditingController(text: v?.toString() ?? '');
      });
      if (_kind == 'field' && rec.fieldsData['safe_anon_check'] == true) {
        _privacyConsent = true;
      }
      if (rec.hasAttachment) {
        _attachedFileUrl = rec.attachmentUrl;
        _attachedFileName = rec.attachmentName ?? 'فایل پیوست';
        _attachedFileSize = rec.attachmentSize;
      }
    } else {
      if (widget.kind != null && widget.kind!.isNotEmpty) {
        _kind = widget.kind!;
      } else {
        // صفحه ممکن است با Navigator.push باز شود و دیگر زیر BlocProvider صفحهٔ قبلی نباشد
        String roleId = 'university_prof';
        try {
          final authState = context.read<SharafAuthCubit>().state;
          if (authState is SharafAuthenticated) {
            roleId = authState.role.id;
          }
        } catch (_) {}
        _kind = _defaultKindForRole(roleId);
      }

      if (widget.initialTitle != null) {
        _controllers['title'] = TextEditingController(text: widget.initialTitle!);
      }
      if (widget.initialFields != null) {
        widget.initialFields!.forEach((k, v) {
          _controllers[k] = TextEditingController(text: v?.toString() ?? '');
        });
        if (widget.initialFields!['attachment_url'] != null) {
          _attachedFileUrl = widget.initialFields!['attachment_url']?.toString();
          _attachedFileName = widget.initialFields!['attachment_name']?.toString() ?? 'فایل پیوست';
          _attachedFileSize = widget.initialFields!['attachment_size'] is int
              ? widget.initialFields!['attachment_size'] as int
              : null;
        }
      }
    }

    // Ensure all defined field keys have controllers (with default option for dropdowns)
    for (final f in _currentDef.fields) {
      final ctrl = _controllers.putIfAbsent(f.key, () => TextEditingController());
      if (ctrl.text.trim().isEmpty && f.options != null && f.options!.isNotEmpty) {
        ctrl.text = f.options!.first;
      }
    }
  }

  String _defaultKindForRole(String roleId) {
    switch (roleId) {
      case 'university_prof':
        return 'research';
      case 'young_innovator':
        return 'pilot';
      case 'specialist':
        return 'lesson';
      case 'civic_lead':
        return 'field';
      case 'press_rep':
        return 'question';
      case 'student':
        return 'assignment';
      default:
        return 'research';
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (_isLockedSubmitted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('این مورد ارسال شده و تا زمان درخواست اصلاح از سوی گروه قابل ویرایش نیست.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    if (_isUploadingAttachment) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('فایل پیوست هنوز در حال بارگذاری است؛ لطفاً چند لحظه صبر کنید.'),
          backgroundColor: Color(0xFF9C6908),
        ),
      );
      return;
    }

    if (_formKey.currentState?.validate() != true) return;

    final isDraftSave = _visibility == 'draft';

    if (_kind == 'field' && !isDraftSave && !_privacyConsent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لطفاً تایید عدم افشای اطلاعات محرمانه اشخاص را علامت بزنید.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final fields = <String, dynamic>{};
    if (widget.extraFields != null) {
      fields.addAll(widget.extraFields!);
    }
    _controllers.forEach((k, v) {
      if (k != 'title' &&
          k != 'attachment_url' &&
          k != 'attachment_name' &&
          k != 'attachment_size') {
        fields[k] = v.text.trim();
      }
    });

    if (_attachedFileUrl != null && _attachedFileUrl!.isNotEmpty) {
      fields['attachment_url'] = _attachedFileUrl;
      fields['attachment_name'] = _attachedFileName ?? 'فایل پیوست';
      if (_attachedFileSize != null) {
        fields['attachment_size'] = _attachedFileSize;
      }
    }
    if (_kind == 'field') {
      fields['safe_anon_check'] = _privacyConsent;
    }

    final title = _controllers['title']?.text.trim() ?? '';
    final targetStatus = isDraftSave ? 'draft' : 'submitted';

    try {
      if (_isEditingExisting) {
        await _repo.updateRecord(
          widget.editingRecord!.id,
          title: title,
          fields: fields,
          visibility: _visibility,
          status: targetStatus,
          changeSummary: isDraftSave
              ? 'به‌روزرسانی پیش‌نویس'
              : (_isDraftEdit ? 'ارسال نهایی پیش‌نویس به گروه' : 'ویرایش فرم در سامانه شرف'),
        );
      } else {
        await _repo.createRecord(
          issueId: widget.issueId,
          kind: _kind,
          title: title,
          fields: fields,
          visibility: _visibility,
          status: targetStatus,
        );
      }

      if (!mounted) return;
      setState(() => _isSubmitting = false);
      AppShellNav.notifyProfileUpdated();

      final savedMessage = isDraftSave
          ? 'پیش‌نویس در سوابق ارسال شما ذخیره شد و هنوز برای گروه ارسال نشده است.'
          : (_isRevision
              ? 'نگارش جدید با موفقیت ثبت و جهت داوری مجدد به کارگروه ارسال شد.'
              : (_isDraftEdit
                  ? '${_currentDef.title} با موفقیت به گروه مربوط ارسال شد.'
                  : '${_currentDef.title} با موفقیت در دبیرخانه شبکه ثبت شد.'));

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(savedMessage),
          backgroundColor: isDraftSave ? const Color(0xFF374151) : const Color(0xFF08775F),
        ),
      );

      if (widget.returnToPreviousOnSubmit) {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop(true);
        }
      } else {
        SharafNav.pushReplacement(
          context,
          SharafWorkspaceScreen(issueId: widget.issueId, repository: _repo),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
      );
    }
  }

  void _handleAiReview() {
    final title = _controllers['title']?.text.trim() ?? '';
    final summary = _controllers['summary']?.text.trim() ?? '';

    SharafNav.push(
      context,
      SharafAiStudioScreen(
        initialIssueId: widget.issueId,
        initialTopic: title.isNotEmpty ? title : null,
        initialText: summary.isNotEmpty ? summary : null,
        repository: _repo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool hasAuthProvider = true;
    try {
      context.read<SharafAuthCubit>();
    } catch (_) {
      hasAuthProvider = false;
    }

    if (hasAuthProvider) {
      return _buildScreen(context);
    }

    // این صفحه معمولاً با Navigator.push باز می‌شود؛ در آن حالت BlocProvider
    // صفحهٔ قبلی در دسترس نیست و باید یک نمونهٔ محلی ساخته شود.
    return BlocProvider(
      create: (_) => SharafAuthCubit(SharafRepositoryImpl())..checkAuth(),
      child: Builder(builder: _buildScreen),
    );
  }

  Widget _buildScreen(BuildContext context) {
    final formDef = _currentDef;
    final rec = widget.editingRecord;
    String? lastFeedback;
    if (rec != null && rec.feedbacks.isNotEmpty) {
      lastFeedback = rec.feedbacks.last.feedbackText;
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F8F6),
        body: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // بخش خط بازگشت (عنوان راست و فلش چپ)
                  SharafBackHeader(
                    title: formDef.title,
                    onBack: () => Navigator.of(context).pop(),
                  ),
                      const SizedBox(height: 14),

                      // بنر بصری گرادینت سبز-طلایی (Page Visual)
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFFDCECE3)),
                          gradient: const LinearGradient(
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                            colors: [Color(0xFFEEF8F2), Color(0xFFFFF8E3)],
                          ),
                        ),
                        child: Row(
                          children: [
                            Image.asset(
                              formDef.imageAsset,
                              width: 68,
                              height: 68,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) => Container(
                                width: 68,
                                height: 68,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE0F2E9),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(Icons.description_rounded, size: 36, color: Color(0xFF08775F)),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    formDef.title,
                                    style: const TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF173B42),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    formDef.subtitle,
                                    style: const TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 11,
                                      color: Color(0xFF5D7777),
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // متن توضیح ابتدایی فرم
                      Text(
                        formDef.intro,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11.5,
                          color: Color(0xFF627B7E),
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // بنر اصلاحیه یا قفل ویرایش پس از ارسال
                      if (_isRevision && rec != null) ...[
                        SharafRevisionBanner(
                          currentVersion: rec.version,
                          reviewerComment: lastFeedback,
                        ),
                        const SizedBox(height: 14),
                      ] else if (_isLockedSubmitted) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFBFDBFE)),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.lock_outline_rounded, size: 18, color: Color(0xFF1D4ED8)),
                              SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'این فعالیت به گروه مربوط ارسال شده است و فقط در صورت ثبت درخواست اصلاح از سوی گروه قابل ویرایش خواهد بود.',
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 11.5,
                                    color: Color(0xFF1E3A8A),
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      // فیلدهای پویا فرم بر اساس پیکربندی
                      ...formDef.fields.map((field) => _buildFormField(field)),

                      // تأییدیه حریم خصوصی در صورت گزارش میدانی
                      if (_kind == 'field') ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Checkbox(
                              value: _privacyConsent,
                              activeColor: const Color(0xFF08775F),
                              onChanged: _isLockedSubmitted
                                  ? null
                                  : (v) => setState(() => _privacyConsent = v ?? false),
                            ),
                            const Expanded(
                              child: Text(
                                'این گزارش حاوی نام، نشانی یا اطلاعات شناسایی اشخاص نیست.',
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 11,
                                  color: Color(0xFF173B42),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                      ],

                      // بخش پیوست فایل، سند پژوهش یا تصاویر میدانی
                      _buildAttachmentSection(),
                      const SizedBox(height: 10),

                      // انتخاب سطح دیده‌شدن (Visibility)
                      const Text(
                        'چه کسانی متن کامل را ببینند؟',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF173B42),
                        ),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: (!_canChooseDraft && _visibility == 'draft')
                            ? 'group_only'
                            : _visibility,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12.5,
                          color: Color(0xFF173B42),
                        ),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: _isLockedSubmitted ? const Color(0xFFF3F4F6) : Colors.white,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: Color(0xFFCCD9CE)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: Color(0xFFCCD9CE)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(color: Color(0xFF08775F), width: 1.5),
                          ),
                        ),
                        items: [
                          if (_canChooseDraft)
                            const DropdownMenuItem(
                              value: 'draft',
                              child: Text('ذخیره پیش‌نویس (فعلاً ارسال نشود)'),
                            ),
                          const DropdownMenuItem(
                            value: 'group_only',
                            child: Text('فقط مسئول بررسی و گروه مربوط'),
                          ),
                          const DropdownMenuItem(
                            value: 'public_summary',
                            child: Text('انتشار خلاصه پس از بررسی و تأیید من'),
                          ),
                        ],
                        onChanged: _isLockedSubmitted
                            ? null
                            : (val) {
                                if (val != null) setState(() => _visibility = val);
                              },
                      ),
                      const SizedBox(height: 16),

                      // دکمه دستیار هوشمند نمونه
                      InkWell(
                        onTap: _handleAiReview,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FD),
                            border: Border.all(color: const Color(0xFFDCE8EF)),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Image.asset(
                                'assets/images/sharaf/ai.webp',
                                width: 22,
                                height: 22,
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(Icons.auto_awesome, size: 20, color: Color(0xFF346B8F)),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'مرور این متن با دستیار نمونه',
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF346B8F),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // دکمه ثبت فرم
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          onPressed: (_isSubmitting || _isLockedSubmitted)
                              ? null
                              : _handleSubmit,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _visibility == 'draft'
                                ? const Color(0xFF374151)
                                : const Color(0xFF08775F),
                            disabledBackgroundColor: const Color(0xFFD1D5DB),
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(13),
                            ),
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  _isLockedSubmitted
                                      ? 'ارسال‌شده · منتظر بررسی گروه'
                                      : (_visibility == 'draft'
                                          ? 'ذخیره پیش‌نویس'
                                          : (_isRevision
                                              ? 'ارسال نسخهٔ اصلاح‌شده'
                                              : (_isDraftEdit
                                                  ? 'ارسال نهایی به گروه'
                                                  : formDef.submitText))),
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormField(_SharafFormFieldDef field) {
    final controller = _controllers.putIfAbsent(field.key, () => TextEditingController());

    if (field.options != null && field.options!.isNotEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              field.label,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF173B42),
              ),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: controller.text.isNotEmpty && field.options!.contains(controller.text)
                  ? controller.text
                  : field.options!.first,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                color: Color(0xFF173B42),
              ),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFCCD9CE)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFFCCD9CE)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFF08775F), width: 1.5),
                ),
              ),
              items: field.options!
                  .map((opt) => DropdownMenuItem(
                        value: opt,
                        child: Text(opt),
                      ))
                  .toList(),
              onChanged: _isLockedSubmitted
                  ? null
                  : (val) {
                      if (val != null) setState(() => controller.text = val);
                    },
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            field.label,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF173B42),
            ),
          ),
          if (field.hint != null && field.hint!.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 6),
              child: Text(
                field.hint!,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 10.5,
                  color: Color(0xFF6A807B),
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 6),
          ],
          TextFormField(
            controller: controller,
            enabled: !_isLockedSubmitted,
            minLines: field.isTextArea ? field.minLines : 1,
            maxLines: field.isTextArea ? field.minLines + 3 : 1,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              color: Color(0xFF173B42),
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: _isLockedSubmitted ? const Color(0xFFF3F4F6) : Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFCCD9CE)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFCCD9CE)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFF08775F), width: 1.5),
              ),
            ),
            validator: (v) {
              if (!field.isRequired) return null;
              if (_visibility == 'draft' && field.key != 'title') {
                return null;
              }
              return v == null || v.trim().isEmpty
                  ? '${field.label} الزامی است'
                  : null;
            },
          ),
        ],
      ),
    );
  }

  static const Set<String> _allowedAttachmentExts = {
    'pdf',
    'doc',
    'docx',
    'xls',
    'xlsx',
    'png',
    'jpg',
    'jpeg',
    'webp',
  };
  static const int _maxAttachmentBytes = 20 * 1024 * 1024;

  Future<void> _pickDocumentFile() async {
    if (_isLockedSubmitted || _isUploadingAttachment) return;
    try {
      final files = await FilePicker.pickFiles(type: FileType.any);
      if (files.isEmpty) return;
      final file = files.first;
      final name = file.name.trim().isNotEmpty ? file.name.trim() : 'document.pdf';
      final dotIdx = name.lastIndexOf('.');
      final ext = dotIdx != -1 ? name.substring(dotIdx + 1).toLowerCase() : '';
      if (!_allowedAttachmentExts.contains(ext)) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('فرمت فایل مجاز نیست. فرمت‌های مجاز: PDF، Word، Excel و تصویر'),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return;
      }

      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('فایل انتخابی خالی است یا قابل خواندن نیست.'),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return;
      }
      final fileSize = await file.length() ?? bytes.length;
      if (fileSize > _maxAttachmentBytes || bytes.length > _maxAttachmentBytes) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('حجم فایل نباید بیشتر از ۲۰ مگابایت باشد.'),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return;
      }

      if (mounted) setState(() => _isUploadingAttachment = true);
      final url = await _repo.uploadFile(bytes, name);
      if (!mounted) return;
      setState(() {
        _attachedFileUrl = url;
        _attachedFileName = name;
        _attachedFileSize = fileSize;
        _isUploadingAttachment = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('فایل با موفقیت پیوست شد.'),
          backgroundColor: Color(0xFF08775F),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isUploadingAttachment = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطا در بارگذاری فایل: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _pickMediaImage(ImageSource source) async {
    if (_isLockedSubmitted || _isUploadingAttachment) return;
    try {
      final perm = await MediaPermissions.ensureFor(source);
      if (perm != MediaPermissionResult.granted) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              source == ImageSource.camera
                  ? 'برای ثبت تصویر، دسترسی دوربین را فعال کنید.'
                  : 'برای انتخاب تصویر از گالری، دسترسی عکس‌ها را فعال کنید.',
            ),
            backgroundColor: AppColors.error,
            action: perm == MediaPermissionResult.permanentlyDenied
                ? SnackBarAction(
                    label: 'تنظیمات',
                    textColor: Colors.white,
                    onPressed: openAppSettings,
                  )
                : null,
          ),
        );
        return;
      }

      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 2000,
      );
      if (picked == null) return;

      final bytes = await picked.readAsBytes();
      if (bytes.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('تصویر انتخابی قابل خواندن نیست.'),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return;
      }
      if (bytes.length > _maxAttachmentBytes) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('حجم تصویر نباید بیشتر از ۲۰ مگابایت باشد.'),
              backgroundColor: AppColors.error,
            ),
          );
        }
        return;
      }

      var filename = picked.name.trim().isNotEmpty
          ? picked.name.trim()
          : 'sharaf_photo_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final dotIdx = filename.lastIndexOf('.');
      final ext = dotIdx != -1 ? filename.substring(dotIdx + 1).toLowerCase() : '';
      if (!const {'png', 'jpg', 'jpeg', 'webp'}.contains(ext)) {
        filename = '${dotIdx != -1 ? filename.substring(0, dotIdx) : filename}.jpg';
      }

      if (mounted) setState(() => _isUploadingAttachment = true);
      final url = await _repo.uploadFile(bytes, filename);
      if (!mounted) return;
      setState(() {
        _attachedFileUrl = url;
        _attachedFileName = filename;
        _attachedFileSize = bytes.length;
        _isUploadingAttachment = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تصویر با موفقیت بارگذاری و پیوست شد.'),
          backgroundColor: Color(0xFF08775F),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _isUploadingAttachment = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطا در بارگذاری تصویر: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  void _removeAttachment() {
    if (_isLockedSubmitted || _isUploadingAttachment) return;
    setState(() {
      _attachedFileUrl = null;
      _attachedFileName = null;
      _attachedFileSize = null;
      _controllers.remove('attachment_url');
      _controllers.remove('attachment_name');
      _controllers.remove('attachment_size');
    });
  }

  Widget _buildAttachmentSection() {
    final isField = _kind == 'field';
    final sectionTitle = isField
        ? 'پیوست تصویر و مستندات مشاهده میدانی'
        : _kind == 'research'
            ? 'پیوست فایل کامل یا مستند پژوهش'
            : 'پیوست فایل و اسناد تکمیلی';
    final sectionSubtitle = isField
        ? 'می‌توانید عکس یا گزارش محلی مربوط به مشاهده را پیوست کنید.'
        : 'فایل‌های مجاز: PDF، Word (Docx)، Excel یا تصاویر (حداکثر ۲۰ مگابایت)';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD6EBE4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F6F1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.attach_file_rounded, size: 18, color: Color(0xFF08775F)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sectionTitle,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF173B42),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sectionSubtitle,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 10.5,
                        color: Color(0xFF627B7E),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Uploading state
          if (_isUploadingAttachment)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE5E7EB)),
              ),
              child: const Row(
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF08775F),
                    ),
                  ),
                  SizedBox(width: 10),
                  Text(
                    'در حال بارگذاری فایل در مخزن اسناد سامانه...',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      color: Color(0xFF08775F),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
          // File Attached state
          else if (_attachedFileUrl != null && _attachedFileUrl!.isNotEmpty)
            InkWell(
              onTap: () => SharafAttachmentTile.openAttachment(
                context,
                attachmentUrl: _attachedFileUrl,
                attachmentName: _attachedFileName,
                attachmentSize: _attachedFileSize,
              ),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0FDF8),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFBCE1D4)),
                ),
                child: Row(
                  children: [
                    _buildAttachmentIcon(_attachedFileName ?? ''),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _attachedFileName ?? 'فایل پیوست',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F1E19),
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF08775F),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'پیوست شد',
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 9.5,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              if (_attachedFileSize != null && _attachedFileSize! > 0) ...[
                                const SizedBox(width: 6),
                                Text(
                                  _formatFileSize(_attachedFileSize!),
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 10.5,
                                    color: Color(0xFF6B7280),
                                  ),
                                ),
                              ],
                              const SizedBox(width: 6),
                              const Text(
                                '· مشاهده',
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF08775F),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (!_isLockedSubmitted)
                      IconButton(
                        onPressed: _removeAttachment,
                        icon: const Icon(Icons.close_rounded, size: 20, color: Color(0xFFDC2626)),
                        tooltip: 'حذف پیوست',
                      ),
                  ],
                ),
              ),
            )
          // Locked with no file attached
          else if (_isLockedSubmitted)
            const Text(
              'فایلی برای این فعالیت پیوست نشده است.',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11.5,
                color: Color(0xFF627B7E),
              ),
            )
          // No file attached: Buttons to pick
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: _pickDocumentFile,
                  icon: const Icon(Icons.upload_file_rounded, size: 16),
                  label: const Text(
                    'انتخاب سند (PDF / Word)',
                    style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF08775F),
                    side: const BorderSide(color: Color(0xFFBCE1D4)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _pickMediaImage(ImageSource.gallery),
                  icon: const Icon(Icons.photo_library_outlined, size: 16),
                  label: const Text(
                    'تصویر از گالری',
                    style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF1E40AF),
                    side: const BorderSide(color: Color(0xFFBFDBFE)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _pickMediaImage(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined, size: 16),
                  label: const Text(
                    'ثبت با دوربین',
                    style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF4B5563),
                    side: const BorderSide(color: Color(0xFFD1D5DB)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildAttachmentIcon(String filename) {
    final lower = filename.toLowerCase();
    if (lower.endsWith('.pdf')) {
      return Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFFFEE2E2),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.picture_as_pdf_rounded, size: 22, color: Color(0xFFDC2626)),
      );
    } else if (lower.endsWith('.doc') || lower.endsWith('.docx')) {
      return Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFFDBEAFE),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.description_rounded, size: 22, color: Color(0xFF2563EB)),
      );
    } else if (lower.endsWith('.xls') || lower.endsWith('.xlsx')) {
      return Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFFD1FAE5),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.table_chart_rounded, size: 22, color: Color(0xFF059669)),
      );
    }
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFE0F2FE),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(Icons.image_rounded, size: 22, color: Color(0xFF0284C7)),
    );
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes بایت';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} کیلوبایت';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} مگابایت';
  }
}
