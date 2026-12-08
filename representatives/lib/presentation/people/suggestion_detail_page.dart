import 'package:flutter/material.dart';
import 'package:parlink_representatives/core/api/popular_suggestions_api.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/utils/persian_digits.dart';
import 'package:parlink_representatives/core/widgets/app_cached_image.dart';
import 'package:parlink_representatives/core/widgets/common.dart';
import 'package:parlink_representatives/core/widgets/parl_avatar.dart';
import 'package:parlink_representatives/core/widgets/status_chip.dart';
import 'package:parlink_representatives/domain/enums.dart';
import 'package:parlink_representatives/domain/models/citizens.dart';
import 'package:parlink_representatives/domain/models/suggestion.dart';
import 'package:parlink_representatives/domain/store/mock_store.dart';
import 'package:parlink_representatives/presentation/people/support_level_widgets.dart';

class SuggestionDetailPage extends StatelessWidget {
  const SuggestionDetailPage({super.key, required this.suggestionId});

  final String suggestionId;

  int? get _numericId {
    final clean = suggestionId.replaceFirst(RegExp(r'^SVR-'), '');
    return int.tryParse(clean);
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

  void _showImagePreview(BuildContext context, String imageUrl) {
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

  Future<void> _respondToSuggestion(BuildContext context, Suggestion suggestion) async {
    final numId = _numericId;
    if (numId == null || numId <= 0) {
      showToast(context, 'شناسه سرور این پیشنهاد نامعتبر است.');
      return;
    }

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
                suggestion.title,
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

    if (ok == true && responseController.text.trim().isNotEmpty && context.mounted) {
      final res = await PopularSuggestionsApi.reviewStatus(
        suggestionId: numId,
        status: 'accepted',
        officialResponse: responseController.text.trim(),
      );

      if (!context.mounted) return;
      if (res != null) {
        showToast(context, 'پاسخ رسمی دفتر با موفقیت در سرور ثبت شد.');
        MockStore.instance.refreshPopularSuggestionsFromServer();
      } else {
        showToast(context, 'خطا در ثبت پاسخ روی سرور.');
      }
    }
  }

  Future<void> _recordTimelineEvent(BuildContext context, Suggestion suggestion) async {
    final numId = _numericId;
    if (numId == null || numId <= 0) {
      showToast(context, 'شناسه سرور این پیشنهاد نامعتبر است.');
      return;
    }

    String selectedStatus = 'under_review';
    final titleController = TextEditingController(text: 'بررسی دفتر آغاز شد');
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
                            if (val == 'referred') {
                              titleController.text = 'برای بررسی تخصصی ارجاع شد';
                            } else if (val == 'under_review') {
                              titleController.text = 'بررسی دفتر آغاز شد';
                            } else if (val == 'clarification_requested') {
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
                        hintText: 'مثلاً: ارجاع به کمیسیون عمران',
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
                        hintText: 'جزئیات مکاتبات، استعلامات یا دستورات را وارد کنید...',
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

    if (ok == true && titleController.text.trim().isNotEmpty && context.mounted) {
      final timelineEvent = {
        'status': selectedStatus,
        'title': titleController.text.trim(),
        'description': descController.text.trim(),
        'date': dateController.text.trim(),
        'isDone': true,
      };

      final res = await PopularSuggestionsApi.reviewStatus(
        suggestionId: numId,
        status: selectedStatus,
        clarificationQuestion: selectedStatus == 'clarification_requested' ? descController.text.trim() : null,
        timelineEvent: timelineEvent,
      );

      if (!context.mounted) return;
      if (res != null) {
        showToast(context, 'رویداد مسیر بررسی با موفقیت ثبت شد.');
        MockStore.instance.refreshPopularSuggestionsFromServer();
      } else {
        showToast(context, 'خطا در ثبت رویداد روی سرور.');
      }
    }
  }

  Future<void> _changeStatus(BuildContext context, Suggestion suggestion) async {
    final selected = await showOptionSheet<SuggestionStatus>(
      context,
      title: 'تغییر وضعیت پیشنهاد',
      options: [
        for (final status in SuggestionStatus.values)
          SheetOption(
            label: status.label,
            selected: status == suggestion.status,
            value: status,
          ),
      ],
    );
    if (selected == null || selected == suggestion.status || !context.mounted) {
      return;
    }
    final ok = await MockStore.instance.updateSuggestionStatus(
      suggestion.id,
      selected,
    );
    if (!context.mounted) return;
    if (ok) {
      showToast(context, 'وضعیت به «${selected.label}» تغییر کرد.');
    } else {
      showToast(context, 'ذخیره روی سرور ناموفق بود؛ وضعیت محلی اعمال شد.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: MockStore.instance,
      builder: (context, _) {
        final store = MockStore.instance;
        final suggestion = store.suggestionById(suggestionId);
        if (suggestion == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('پیشنهاد')),
            body: const EmptyState(
              icon: Icons.lightbulb_outline_rounded,
              title: 'پیشنهاد یافت نشد',
              subtitle: 'این پیشنهاد در داده‌های نمایشی وجود ندارد.',
            ),
          );
        }

        final colors = suggestionStatusColors(suggestion.status);
        final isImage = _isImageUrl(suggestion.attachmentUrl, suggestion.attachmentMime);

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Text('پیشنهاد ${toPersianDigits(suggestion.id)}'),
          ),
          bottomNavigationBar: SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: OutlinedButton.icon(
                        onPressed: () => _recordTimelineEvent(context, suggestion),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.timeline_rounded, size: 16),
                        label: const Text('ثبت رویداد مسیر', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: FilledButton.icon(
                        onPressed: () => _respondToSuggestion(context, suggestion),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.reply_rounded, size: 16),
                        label: const Text('پاسخ رسمی دفتر', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              GroupCard(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      ParlAvatar(
                        initials: suggestion.citizen.initials,
                        size: 48,
                        tintIndex: 3,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              suggestion.citizen.fullName,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'ساکن ${suggestion.citizen.city} · ${suggestion.dateLabel}',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      InkWell(
                        onTap: () => _changeStatus(context, suggestion),
                        child: StatusChip(label: suggestion.status.label, colors: colors),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            suggestion.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800, height: 1.5),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      suggestion.description,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.8,
                          ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        CategoryChip(label: suggestion.category),
                        _VoteBadge(votes: suggestion.votes),
                      ],
                    ),
                  ],
                ),
              ),

              // نمایش پیوست مدرک / تصویر
              if (suggestion.attachmentUrl != null && suggestion.attachmentUrl!.trim().isNotEmpty) ...[
                const SizedBox(height: 14),
                InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'پیوست پیشنهاد',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 10),
                      if (isImage)
                        InkWell(
                          onTap: () => _showImagePreview(context, suggestion.attachmentUrl!.trim()),
                          child: Container(
                            height: 160,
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
                                    imageUrl: suggestion.attachmentUrl!.trim(),
                                    fit: BoxFit.cover,
                                  ),
                                  Positioned(
                                    bottom: 8,
                                    right: 8,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.black54,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Row(
                                        children: [
                                          Icon(Icons.zoom_in_rounded, size: 14, color: Colors.white),
                                          SizedBox(width: 4),
                                          Text('مشاهده پیش‌نمایش تصویر', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11, color: Colors.white)),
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
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.description_rounded, size: 24, color: AppColors.primary),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  suggestion.attachmentName ?? 'فایل پیوست',
                                  style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, fontWeight: FontWeight.bold),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (suggestion.attachmentSize != null)
                                Text(
                                  '${(suggestion.attachmentSize! / 1024).toStringAsFixed(1)} KB',
                                  style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 11, color: AppColors.textSecondary),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],

              // نمایش پاسخ رفع نقص شهروند
              if (suggestion.clarificationAnswer != null && suggestion.clarificationAnswer!.trim().isNotEmpty) ...[
                const SizedBox(height: 14),
                InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.assignment_turned_in_rounded, size: 18, color: Color(0xFFB45309)),
                          const SizedBox(width: 8),
                          Text(
                            'پاسخ رفع نقص شهروند',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFFB45309),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        suggestion.clarificationAnswer!,
                        style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: Color(0xFF78350F), height: 1.5),
                      ),
                      if (suggestion.clarificationAttachmentUrl != null) ...[
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: () => _showImagePreview(context, suggestion.clarificationAttachmentUrl!),
                          child: Row(
                            children: [
                              const Icon(Icons.attachment_rounded, size: 16, color: Color(0xFFB45309)),
                              const SizedBox(width: 4),
                              const Text('مشاهده پیوست تکمیلی شهروند', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5, color: Color(0xFFB45309), decoration: TextDecoration.underline)),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],

              // نمایش پاسخ رسمی ثبت‌شده
              if (suggestion.officialResponse != null && suggestion.officialResponse!.trim().isNotEmpty) ...[
                const SizedBox(height: 14),
                InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.verified_rounded, size: 18, color: Color(0xFF16A34A)),
                          const SizedBox(width: 8),
                          Text(
                            'پاسخ رسمی دفتر نماینده',
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFF166534),
                            ),
                          ),
                          const Spacer(),
                          if (suggestion.officialResponseAt != null)
                            Text(
                              PersianDigits.toPersian(suggestion.officialResponseAt!),
                              style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 10.5, color: Color(0xFF64748B)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        suggestion.officialResponse!,
                        style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: Color(0xFF334155), height: 1.5),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 14),
              InfoCard(
                padding: const EdgeInsets.all(16),
                child: SupportLevelMeter(supportCount: suggestion.votes),
              ),
              const SizedBox(height: 14),
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'پشتیبانان شهروند',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 12),
                    if (suggestion.supporters.isNotEmpty)
                      _SupportersRow(supporters: suggestion.supporters),
                    const SizedBox(height: 8),
                    Text(
                      '${toPersianNumber(suggestion.votes)} نفر از شهروندان از این پیشنهاد حمایت کرده‌اند.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.6,
                          ),
                    ),
                  ],
                ),
              ),
              if (suggestion.comments.isNotEmpty) ...[
                const SizedBox(height: 14),
                InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'دیدگاه‌ها (${toPersianNumber(suggestion.comments.length)})',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 6),
                      for (final comment in suggestion.comments)
                        _CommentRow(comment: comment),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _VoteBadge extends StatelessWidget {
  const _VoteBadge({required this.votes});

  final int votes;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.thumb_up_alt_rounded,
            size: 14,
            color: AppColors.primaryDark,
          ),
          const SizedBox(width: 5),
          Text(
            toPersianNumber(votes),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

class _SupportersRow extends StatelessWidget {
  const _SupportersRow({required this.supporters});

  final List<Citizen> supporters;

  @override
  Widget build(BuildContext context) {
    final displayList = supporters.take(5).toList();
    return SizedBox(
      height: 38,
      child: Stack(
        children: [
          for (var i = 0; i < displayList.length; i++)
            Positioned(
              right: i * 26.0,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surface, width: 2),
                ),
                child: ParlAvatar(
                  initials: displayList[i].initials,
                  size: 34,
                  tintIndex: i % 5,
                ),
              ),
            ),
          if (supporters.length > 5)
            Positioned(
              right: displayList.length * 26.0,
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surface, width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  '+${toPersianNumber(supporters.length - 5)}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.textSecondary,
                      ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CommentRow extends StatelessWidget {
  const _CommentRow({required this.comment});

  final SuggestionComment comment;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ParlAvatar(
            initials: comment.author.isNotEmpty
                ? comment.author.characters.first
                : 'ش',
            size: 32,
            tintIndex: 2,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      comment.author,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    Text(
                      comment.dateLabel,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: AppColors.textMuted,
                          ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  comment.text,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
