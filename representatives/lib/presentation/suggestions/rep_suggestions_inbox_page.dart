import 'package:flutter/material.dart';
import 'package:parlink_representatives/core/api/popular_suggestions_api.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/utils/persian_digits.dart';
import 'package:parlink_representatives/core/widgets/app_cached_image.dart';

class RepSuggestionsInboxPage extends StatefulWidget {
  const RepSuggestionsInboxPage({super.key});

  @override
  State<RepSuggestionsInboxPage> createState() => _RepSuggestionsInboxPageState();
}

class _RepSuggestionsInboxPageState extends State<RepSuggestionsInboxPage> {
  bool _loading = true;
  List<Map<String, dynamic>> _suggestions = [];

  @override
  void initState() {
    super.initState();
    _loadSuggestions();
  }

  Future<void> _loadSuggestions() async {
    setState(() => _loading = true);
    try {
      final list = await PopularSuggestionsApi.fetchPopular();
      if (mounted) {
        setState(() {
          _suggestions = list;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _suggestions = [];
          _loading = false;
        });
      }
    }
  }

  bool _isImageUrl(String? url, String? mime) {
    if (mime != null && mime.startsWith('image/')) return true;
    if (url == null || url.isEmpty) return false;
    final lower = url.toLowerCase();
    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.gif');
  }

  void _showImagePreview(String imageUrl) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            InteractiveViewer(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AppCachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            IconButton(
              icon: const CircleAvatar(
                backgroundColor: Colors.black54,
                child: Icon(Icons.close, color: Colors.white, size: 20),
              ),
              onPressed: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _respondToSuggestion(int suggestionId, String title) async {
    final responseController = TextEditingController();

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Image.asset(
                    'assets/images/office_chat/icon_official_stamp.png',
                    width: 28,
                    height: 28,
                    errorBuilder: (_, __, ___) => const Icon(Icons.verified, color: AppColors.primary),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'ثبت پاسخ رسمی دفتر نماینده',
                    style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: AppColors.textSecondary),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 14),
              TextField(
                controller: responseController,
                maxLines: 4,
                style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13.5),
                decoration: InputDecoration(
                  hintText: 'متن پاسخ رسمی، نتیجه مکاتبات یا دستور پیگیری را بنویسید...',
                  hintStyle: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    if (responseController.text.trim().isEmpty) return;
                    Navigator.pop(ctx, true);
                  },
                  child: const Text('ثبت و انتشار پاسخ رسمی', style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (ok == true && responseController.text.trim().isNotEmpty) {
      final result = await PopularSuggestionsApi.reviewStatus(
        suggestionId: suggestionId,
        status: 'accepted',
        officialResponse: responseController.text.trim(),
      );

      if (mounted) {
        if (result != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('پاسخ رسمی دفتر با موفقیت در سرور ذخیره شد.'),
              backgroundColor: AppColors.primary,
            ),
          );
          _loadSuggestions();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('خطا در ذخیره پاسخ روی سرور.'),
              backgroundColor: Color(0xFFDC2626),
            ),
          );
        }
      }
    }
  }

  Future<void> _recordTimelineEvent(int suggestionId, String title) async {
    String selectedStatus = 'under_review';
    final titleController = TextEditingController();
    final descController = TextEditingController();
    final now = DateTime.now();
    final dateStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final dateController = TextEditingController(text: dateStr);

    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.timeline_rounded, color: AppColors.primary, size: 24),
                        SizedBox(width: 8),
                        Text(
                          'ثبت رویداد در مسیر بررسی پیشنهاد',
                          style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5, color: AppColors.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 14),

                    const Text('وضعیت جدید:', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: selectedStatus,
                      style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: Colors.black),
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'pending', child: Text('در انتظار بررسی')),
                        DropdownMenuItem(value: 'under_review', child: Text('آغاز بررسی دفتر')),
                        DropdownMenuItem(value: 'referred', child: Text('ارجاع برای بررسی تخصصی')),
                        DropdownMenuItem(value: 'clarification_requested', child: Text('درخواست رفع نقص از شهروند')),
                        DropdownMenuItem(value: 'accepted', child: Text('پذیرفته و در دستور کار')),
                        DropdownMenuItem(value: 'rejected', child: Text('رد پیشنهاد')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() {
                            selectedStatus = val;
                            if (val == 'referred' && titleController.text.isEmpty) {
                              titleController.text = 'برای بررسی تخصصی ارجاع شد';
                            } else if (val == 'under_review' && titleController.text.isEmpty) {
                              titleController.text = 'بررسی دفتر آغاز شد';
                            } else if (val == 'clarification_requested' && titleController.text.isEmpty) {
                              titleController.text = 'درخواست رفع نقص از پیشنهاددهنده';
                            }
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 12),

                    const Text('عنوان مرحله / رویداد:', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: titleController,
                      style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'مثلاً: ارجاع به کمیسیون عمران مجلس',
                        hintStyle: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 12),

                    const Text('تاریخ رویداد:', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: dateController,
                      style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13),
                      decoration: InputDecoration(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 12),

                    const Text('توضیحات و اقدامات انجام‌شده:', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: descController,
                      maxLines: 3,
                      style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'جزئیات مکاتبات، استعلامات یا توضیحات لازم را وارد کنید...',
                        hintStyle: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12),
                        contentPadding: const EdgeInsets.all(12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    const SizedBox(height: 16),

                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          if (titleController.text.trim().isEmpty) return;
                          Navigator.pop(ctx, true);
                        },
                        child: const Text('ثبت رویداد در سرور', style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    if (ok == true && titleController.text.trim().isNotEmpty) {
      final timelineEvent = {
        'status': selectedStatus,
        'title': titleController.text.trim(),
        'description': descController.text.trim(),
        'date': dateController.text.trim(),
        'isDone': true,
      };

      final result = await PopularSuggestionsApi.reviewStatus(
        suggestionId: suggestionId,
        status: selectedStatus,
        clarificationQuestion: selectedStatus == 'clarification_requested' ? descController.text.trim() : null,
        timelineEvent: timelineEvent,
      );

      if (mounted) {
        if (result != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('رویداد مسیر بررسی با موفقیت ثبت و ذخیره شد.'),
              backgroundColor: AppColors.primary,
            ),
          );
          _loadSuggestions();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('خطا در ذخیره رویداد روی سرور.'),
              backgroundColor: Color(0xFFDC2626),
            ),
          );
        }
      }
    }
  }

  String _statusLabel(String? status) {
    return switch (status) {
      'pending' => 'در انتظار بررسی',
      'under_review' => 'در حال بررسی',
      'referred' => 'ارجاع شده',
      'clarification_requested' => 'نیاز به توضیح شهروند',
      'accepted' || 'approved' => 'پذیرفته شده',
      'rejected' => 'رد شده',
      'published' => 'منتشر شده',
      _ => 'نامشخص',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('کارتابل پیشنهادهای مردمی', style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.w800)),
          centerTitle: true,
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : _suggestions.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text(
                        'پیشنهادی در این کارتابل یافت نشد.',
                        style: TextStyle(fontFamily: 'Vazirmatn', color: AppColors.textSecondary, fontSize: 14),
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadSuggestions,
                    color: AppColors.primary,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _suggestions.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 14),
                      itemBuilder: (context, index) {
                        final s = _suggestions[index];
                        final rawId = s['id'];
                        final idInt = rawId is num ? rawId.toInt() : int.tryParse('$rawId') ?? 0;
                        final title = s['title']?.toString() ?? '';
                        final desc = s['description']?.toString() ?? '';
                        final supports = (s['support_count'] ?? s['supportCount'] as num?)?.toInt() ?? 0;
                        final status = s['status']?.toString();
                        final attachmentUrl = s['attachment_url'] ?? s['attachmentUrl'];
                        final attachmentName = s['attachment_name'] ?? s['attachmentName'];
                        final attachmentSize = s['attachment_size'] ?? s['attachmentSize'];
                        final attachmentMime = s['attachment_mime'] ?? s['attachmentMime'];
                        final officialResp = s['official_response'] ?? s['officialResponse'];
                        final officialRespAt = s['official_response_at'] ?? s['officialResponseAt'];
                        final clarAnswer = s['clarification_answer'] ?? s['clarificationAnswer'];
                        final clarAttachUrl = s['clarification_attachment_url'] ?? s['clarificationAttachmentUrl'];

                        final isImage = _isImageUrl(attachmentUrl?.toString(), attachmentMime?.toString());

                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                            boxShadow: const [
                              BoxShadow(color: Color(0x06000000), blurRadius: 8, offset: Offset(0, 3)),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      'کد ${PersianDigits.toPersian(idInt)}',
                                      style: const TextStyle(
                                        fontFamily: 'Vazirmatn',
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      _statusLabel(status),
                                      style: const TextStyle(
                                        fontFamily: 'Vazirmatn',
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: Color(0xFF334155),
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  const Icon(Icons.favorite, size: 14, color: Colors.red),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${PersianDigits.toPersian(supports)} حمایت',
                                    style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                title,
                                style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF0F2925)),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                desc,
                                style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5, color: AppColors.textSecondary, height: 1.45),
                              ),

                              // نمایش پیوست مدرک / تصویر
                              if (attachmentUrl != null && attachmentUrl.toString().trim().isNotEmpty) ...[
                                const SizedBox(height: 12),
                                if (isImage)
                                  InkWell(
                                    onTap: () => _showImagePreview(attachmentUrl.toString().trim()),
                                    child: Container(
                                      height: 140,
                                      width: double.infinity,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: AppColors.border),
                                      ),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            AppCachedNetworkImage(
                                              imageUrl: attachmentUrl.toString().trim(),
                                              fit: BoxFit.cover,
                                            ),
                                            Positioned(
                                              bottom: 6,
                                              right: 6,
                                              child: Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: Colors.black54,
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: const Row(
                                                  children: [
                                                    Icon(Icons.zoom_in_rounded, size: 14, color: Colors.white),
                                                    SizedBox(width: 4),
                                                    Text(
                                                      'مشاهده تصویر پیوست',
                                                      style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11, color: Colors.white),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  )
                                else
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: AppColors.border),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.attach_file_rounded, size: 20, color: AppColors.primary),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            attachmentName?.toString() ?? 'فایل پیوست پیشنهاد',
                                            style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.bold),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        if (attachmentSize != null)
                                          Text(
                                            '${((attachmentSize as num) / 1024).toStringAsFixed(1)} KB',
                                            style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 11, color: AppColors.textSecondary),
                                          ),
                                      ],
                                    ),
                                  ),
                              ],

                              // نمایش پاسخ رفع نقص شهروند در صورت وجود
                              if (clarAnswer != null && clarAnswer.toString().trim().isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF3C7),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: const Color(0xFFFDE68A)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Row(
                                        children: [
                                          Icon(Icons.assignment_turned_in_rounded, size: 16, color: Color(0xFFB45309)),
                                          SizedBox(width: 6),
                                          Text(
                                            'پاسخ رفع نقص شهروند:',
                                            style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF92400E)),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        clarAnswer.toString(),
                                        style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, color: Color(0xFF78350F)),
                                      ),
                                      if (clarAttachUrl != null) ...[
                                        const SizedBox(height: 6),
                                        InkWell(
                                          onTap: () => _showImagePreview(clarAttachUrl.toString()),
                                          child: Row(
                                            children: [
                                              const Icon(Icons.attachment_rounded, size: 14, color: Color(0xFFB45309)),
                                              const SizedBox(width: 4),
                                              Text(
                                                'مشاهده پیوست رفع نقص',
                                                style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 11, color: Color(0xFFB45309), decoration: TextDecoration.underline),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],

                              // نمایش پاسخ رسمی ثبت‌شده
                              if (officialResp != null && officialResp.toString().trim().isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF0FDF4),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: const Color(0xFF86EFAC)),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          const Icon(Icons.verified_rounded, size: 16, color: Color(0xFF16A34A)),
                                          const SizedBox(width: 6),
                                          const Text(
                                            'پاسخ رسمی دفتر ثبت شده است:',
                                            style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF166534)),
                                          ),
                                          const Spacer(),
                                          if (officialRespAt != null)
                                            Text(
                                              PersianDigits.toPersian(officialRespAt.toString()),
                                              style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 10.5, color: Color(0xFF64748B)),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        officialResp.toString(),
                                        style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, color: Color(0xFF334155), height: 1.45),
                                      ),
                                    ],
                                  ),
                                ),
                              ],

                              const SizedBox(height: 14),

                              // دکمه‌های اقدام نماینده
                              Row(
                                children: [
                                  Expanded(
                                    child: SizedBox(
                                      height: 38,
                                      child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppColors.primary,
                                          side: const BorderSide(color: AppColors.primary),
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                        ),
                                        icon: const Icon(Icons.timeline_rounded, size: 16),
                                        label: const Text('ثبت رویداد مسیر', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5, fontWeight: FontWeight.bold)),
                                        onPressed: () => _recordTimelineEvent(idInt, title),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: SizedBox(
                                      height: 38,
                                      child: FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: AppColors.primary,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                        ),
                                        icon: const Icon(Icons.reply_rounded, size: 16),
                                        label: const Text('ثبت پاسخ رسمی', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5, fontWeight: FontWeight.bold)),
                                        onPressed: () => _respondToSuggestion(idInt, title),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
      ),
    );
  }
}
