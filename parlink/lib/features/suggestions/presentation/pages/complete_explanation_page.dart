import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/parlink_app_bar.dart';
import 'package:parlink/features/suggestions/data/suggestions_repository.dart';
import 'package:parlink/features/suggestions/domain/models/suggestion_models.dart';

class CompleteExplanationPage extends StatefulWidget {
  const CompleteExplanationPage({
    this.suggestion,
    this.suggestionId,
    this.suggestionTitle,
    this.officeQuestion,
    super.key,
  });

  final Suggestion? suggestion;
  final String? suggestionId;
  final String? suggestionTitle;
  final String? officeQuestion;

  @override
  State<CompleteExplanationPage> createState() =>
      _CompleteExplanationPageState();
}

class _CompleteExplanationPageState extends State<CompleteExplanationPage> {
  final _repo = SuggestionsRepository();
  final _textController = TextEditingController();
  bool _busy = false;
  bool _uploadingFile = false;

  String? _attachmentUrl;
  String? _attachmentName;
  int? _attachmentSize;
  String? _attachmentMime;

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  String get _effectiveId {
    if (widget.suggestion != null && widget.suggestion!.id.isNotEmpty) {
      return widget.suggestion!.id;
    }
    if (widget.suggestionId != null && widget.suggestionId!.isNotEmpty) {
      return widget.suggestionId!;
    }
    return '';
  }

  Future<void> _pickAttachment() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 2048,
        imageQuality: 85,
      );
      if (picked == null) return;

      setState(() => _uploadingFile = true);
      final bytes = await picked.readAsBytes();
      if (bytes.length > 25 * 1024 * 1024) {
        _showError('حجم فایل نباید بیش از ۲۵ مگابایت باشد.');
        return;
      }

      final uploaded = await _repo.uploadAttachment(
        bytes: bytes,
        filename: picked.name,
      );

      if (mounted) {
        setState(() {
          _attachmentUrl = uploaded['url']?.toString();
          _attachmentName = uploaded['name']?.toString() ?? picked.name;
          _attachmentSize = uploaded['size'] is num ? (uploaded['size'] as num).toInt() : bytes.length;
          _attachmentMime = uploaded['mime']?.toString() ?? 'image/jpeg';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('پیوست تکمیلی با موفقیت بارگذاری شد.'),
            backgroundColor: Color(0xFF00A898),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        _showError(e is ApiException ? e.message : 'خطا در بارگذاری فایل پیوست.');
      }
    } finally {
      if (mounted) setState(() => _uploadingFile = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFFDC2626),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _submitCompletion() async {
    final text = _textController.text.trim();
    if (text.isEmpty) {
      _showError('لطفاً توضیحات تکمیلی را وارد فرمایید.');
      return;
    }

    final id = _effectiveId;
    if (id.isEmpty) {
      _showError('شناسه پیشنهاد مشخص نیست.');
      return;
    }

    setState(() => _busy = true);

    try {
      await _repo.clarify(
        suggestionId: id,
        answer: text,
        attachmentUrl: _attachmentUrl,
        attachmentName: _attachmentName,
        attachmentSize: _attachmentSize,
        attachmentMime: _attachmentMime,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('توضیحات تکمیلی و پیوست با موفقیت برای کارگروه و نماینده ارسال شد.'),
            backgroundColor: Color(0xFF00A898),
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        _showError(e is ApiException ? e.message : 'خطا در ارسال پاسخ رفع نقص.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveTitle = widget.suggestionTitle ?? widget.suggestion?.title ?? 'پیشنهاد';
    final effectiveQuestion = widget.officeQuestion ??
        widget.suggestion?.clarificationQuestion ??
        '«پیشنهاد شما از منظر کلی مورد تأیید است، اما جهت طرح در کمیسیون مربوطه نیاز است برآورد بودجه یا منابع تأمین مالی پیشنهادی و دستگاه‌های اجرایی ذی‌نفع را به صورت مشخص ذکر فرمایید.»';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF5F8F8),
        appBar: parlinkAppBar(context, title: 'تکمیل و رفع نقص پیشنهاد'),
        bottomNavigationBar: SafeArea(
          child: Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: SizedBox(
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: (_busy || _uploadingFile) ? null : _submitCompletion,
                child: _busy
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text(
                        'ارسال توضیحات تکمیلی به دفتر',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // پیام دفتر نماینده
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.edit_note_rounded,
                            size: 22, color: Color(0xFFD97706)),
                        SizedBox(width: 8),
                        Text(
                          'پیام دفتر نماینده جهت تکمیل طرح',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      effectiveQuestion,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12.5,
                        color: Color(0xFF78350F),
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              Text(
                'عنوان پیشنهاد: $effectiveTitle',
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 14),

              const Text(
                'متن توضیحات و پاسخ به نقص اعلام‌شده *',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF334155),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _textController,
                maxLines: 6,
                style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13.5, color: Color(0xFF0F2925)),
                decoration: InputDecoration(
                  hintText: 'توضیحات تکمیلی، مستندات بودجه‌ای یا اصلاحات مدنظر را بنویسید...',
                  hintStyle: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5, color: Color(0xFF94A3B8)),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // بخش انتخاب و نمایش پیوست واقعی
              if (_uploadingFile)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
                      ),
                      SizedBox(width: 10),
                      Text(
                        'در حال بارگذاری فایل پیوست...',
                        style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5, color: AppColors.primary),
                      ),
                    ],
                  ),
                )
              else if (_attachmentName != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDF4),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFF86EFAC)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_outline_rounded, color: Color(0xFF16A34A), size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _attachmentName!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF166534),
                              ),
                            ),
                            if (_attachmentSize != null)
                              Text(
                                '${(_attachmentSize! / 1024).toStringAsFixed(1)} کیلوبایت',
                                style: const TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 11,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFDC2626), size: 20),
                        onPressed: () {
                          setState(() {
                            _attachmentUrl = null;
                            _attachmentName = null;
                            _attachmentSize = null;
                            _attachmentMime = null;
                          });
                        },
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.attach_file_rounded, color: Color(0xFF64748B)),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'پیوست مستندات یا فایل تکمیلی (تصویر، مدارک)',
                          style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: Color(0xFF475569)),
                        ),
                      ),
                      TextButton(
                        onPressed: _pickAttachment,
                        child: const Text(
                          'انتخاب فایل',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
