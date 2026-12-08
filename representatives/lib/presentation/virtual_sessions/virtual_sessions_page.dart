import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink_representatives/core/api/virtual_sessions_api.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/utils/jalali.dart';
import 'package:parlink_representatives/core/utils/persian_digits.dart';
import 'package:parlink_representatives/core/widgets/common.dart';
import 'package:parlink_representatives/domain/models/virtual_session.dart';
import 'package:parlink_representatives/presentation/virtual_sessions/rep_live_broadcast_page.dart';

/// صفحه مدیریت جلسات مجازی نماینده.
class VirtualSessionsPage extends StatefulWidget {
  const VirtualSessionsPage({super.key});

  @override
  State<VirtualSessionsPage> createState() => _VirtualSessionsPageState();
}

class _VirtualSessionsPageState extends State<VirtualSessionsPage> {
  bool _loading = true;
  String? _error;
  List<VirtualSession> _sessions = const [];

  @override
  void initState() {
    super.initState();
    _loadSessions();
  }

  Future<void> _loadSessions() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final list = await VirtualSessionsApi.fetchRepSessions();
      if (!mounted) return;
      setState(() {
        _sessions = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'خطا در برقراری ارتباط با سرور.';
        _loading = false;
      });
    }
  }

  int _statusRank(String status) => switch (status) {
        'live' => 0,
        'scheduled' => 1,
        'ended' => 2,
        'cancelled' => 3,
        _ => 4,
      };

  List<VirtualSession> get _sortedSessions {
    final list = List<VirtualSession>.from(_sessions);
    list.sort((a, b) {
      final rankA = _statusRank(a.status);
      final rankB = _statusRank(b.status);
      if (rankA != rankB) return rankA.compareTo(rankB);
      final dateA = a.scheduledAt ?? a.createdAt;
      final dateB = b.scheduledAt ?? b.createdAt;
      return dateB.compareTo(dateA);
    });
    return list;
  }

  String _formatDate(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'تاریخ نامشخص';
    final parsed = DateTime.tryParse(raw);
    if (parsed != null) {
      return JalaliDates.formatDateTime(parsed.toLocal());
    }
    return toPersianDigits(raw);
  }

  Future<void> _openBroadcast(VirtualSession session) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RepLiveBroadcastPage(
          sessionId: session.id,
          sessionTitle: session.title,
        ),
      ),
    );
    if (mounted) {
      _loadSessions();
    }
  }

  Future<void> _handleStart(VirtualSession session) async {
    final confirmed = await confirmDialog(
      context,
      title: 'شروع جلسه مجازی',
      message: 'آیا مایلید پخش زنده جلسه «${session.title}» را آغاز کنید؟ این جلسه برای عموم مردم حوزه انتخابیه فعال خواهد شد.',
      confirmLabel: 'شروع جلسه',
    );
    if (!confirmed || !mounted) return;

    final updated = await VirtualSessionsApi.start(session.id);
    if (!mounted) return;

    if (updated != null) {
      showToast(context, 'جلسه با موفقیت آغاز شد.');
      _openBroadcast(updated);
    } else {
      showToast(context, 'خطا در آغاز جلسه.');
    }
  }

  Future<void> _handleEnd(VirtualSession session) async {
    final confirmed = await confirmDialog(
      context,
      title: 'پایان جلسه مجازی',
      message: 'آیا از پایان دادن به جلسه «${session.title}» اطمینان دارید؟',
      confirmLabel: 'پایان جلسه',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    final updated = await VirtualSessionsApi.end(session.id);
    if (!mounted) return;

    if (updated != null) {
      showToast(context, 'جلسه به پایان رسید.');
      _loadSessions();
    } else {
      showToast(context, 'خطا در ثبت پایان جلسه.');
    }
  }

  Future<void> _handleCancel(VirtualSession session) async {
    final confirmed = await confirmDialog(
      context,
      title: 'لغو جلسه مجازی',
      message: 'آیا از لغو جلسه «${session.title}» اطمینان دارید؟ این عمل غیرقابل بازگشت است.',
      confirmLabel: 'لغو جلسه',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    final updated = await VirtualSessionsApi.cancel(session.id);
    if (!mounted) return;

    if (updated != null) {
      showToast(context, 'جلسه لغو شد.');
      _loadSessions();
    } else {
      showToast(context, 'خطا در لغو جلسه.');
    }
  }

  Future<void> _showScheduleDialog() async {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    final maxPartController = TextEditingController();
    DateTime? scheduledDateTime;
    bool submitting = false;
    String? validationError;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.88,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.divider,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'ثبت جلسه مجازی جدید',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'جلسات به‌صورت زنده برای عموم شهروندان حوزه انتخابیه قابل مشاهده و تعامل خواهند بود.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                              height: 1.5,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      if (validationError != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.errorSoft,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  validationError!,
                                  style: const TextStyle(color: AppColors.error, fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextField(
                        controller: titleController,
                        decoration: InputDecoration(
                          labelText: 'عنوان جلسه *',
                          hintText: 'مثال: گفت‌وگوی زنده پیرامون بودجه عمرانی حوزه',
                          filled: true,
                          fillColor: AppColors.background,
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
                            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: descController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: 'توضیحات جلسه (اختیاری)',
                          hintText: 'محورهای بحث، سازوکار پرسش و پاسخ، و توضیحات تکمیلی...',
                          filled: true,
                          fillColor: AppColors.background,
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
                            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      InkWell(
                        onTap: () async {
                          final now = DateTime.now();
                          final pickedDate = await JalaliDates.pick(
                            context: context,
                            initial: scheduledDateTime ?? now,
                            helpText: 'انتخاب تاریخ جلسه',
                          );
                          if (pickedDate == null || !context.mounted) return;
                          final initialTime = scheduledDateTime != null
                              ? TimeOfDay(hour: scheduledDateTime!.hour, minute: scheduledDateTime!.minute)
                              : const TimeOfDay(hour: 18, minute: 0);
                          final pickedTime = await showTimePicker(
                            context: context,
                            initialTime: initialTime,
                          );
                          final hour = pickedTime?.hour ?? initialTime.hour;
                          final minute = pickedTime?.minute ?? initialTime.minute;
                          setModalState(() {
                            scheduledDateTime = DateTime(
                              pickedDate.year,
                              pickedDate.month,
                              pickedDate.day,
                              hour,
                              minute,
                            );
                          });
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_today_rounded, color: AppColors.primary, size: 20),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'زمان برگزاری',
                                      style: TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      scheduledDateTime == null
                                          ? 'انتخاب تاریخ و ساعت برگزاری'
                                          : JalaliDates.formatDateTime(scheduledDateTime!),
                                      style: TextStyle(
                                        color: scheduledDateTime == null ? AppColors.textMuted : AppColors.textPrimary,
                                        fontWeight: scheduledDateTime == null ? FontWeight.normal : FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.textMuted),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: maxPartController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩]')),
                        ],
                        decoration: InputDecoration(
                          labelText: 'حداکثر تعداد شرکت‌کنندگان (اختیاری)',
                          hintText: 'مثال: ۵۰۰ (خالی یعنی بدون محدودیت)',
                          filled: true,
                          fillColor: AppColors.background,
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
                            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      FilledButton(
                        onPressed: submitting
                            ? null
                            : () async {
                                final title = titleController.text.trim();
                                if (title.isEmpty) {
                                  setModalState(() => validationError = 'عنوان جلسه الزامی است.');
                                  return;
                                }
                                final rawMax = maxPartController.text.trim();
                                final maxCount = rawMax.isEmpty
                                    ? null
                                    : int.tryParse(toEnglishDigits(rawMax));
                                if (rawMax.isNotEmpty && (maxCount == null || maxCount <= 0)) {
                                  setModalState(() => validationError = 'حداکثر تعداد شرکت‌کنندگان باید عددی بزرگ‌تر از صفر باشد.');
                                  return;
                                }
                                setModalState(() {
                                  submitting = true;
                                  validationError = null;
                                });

                                final created = await VirtualSessionsApi.schedule(
                                  title: title,
                                  description: descController.text.trim().isNotEmpty ? descController.text.trim() : null,
                                  scheduledAt: scheduledDateTime?.toIso8601String(),
                                  maxParticipants: maxCount,
                                );

                                if (!context.mounted) return;
                                if (created != null) {
                                  Navigator.of(context).pop();
                                  if (mounted) {
                                    showToast(context, 'جلسه مجازی با موفقیت ثبت شد.');
                                    _loadSessions();
                                  }
                                } else {
                                  setModalState(() {
                                    submitting = false;
                                    validationError = 'خطا در ثبت جلسه. لطفاً مجدداً تلاش کنید.';
                                  });
                                }
                              },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: submitting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text(
                                'ثبت جلسه',
                                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showEditDialog(VirtualSession session) async {
    final titleController = TextEditingController(text: session.title);
    final descController = TextEditingController(text: session.description ?? '');
    final maxPartController = TextEditingController(
      text: session.maxParticipants != null ? session.maxParticipants.toString() : '',
    );
    DateTime? scheduledDateTime = session.scheduledAt != null ? DateTime.tryParse(session.scheduledAt!) : null;
    bool submitting = false;
    String? validationError;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.88,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.divider,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'ویرایش جلسه مجازی',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      if (validationError != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: AppColors.errorSoft,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  validationError!,
                                  style: const TextStyle(color: AppColors.error, fontSize: 13),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      TextField(
                        controller: titleController,
                        decoration: InputDecoration(
                          labelText: 'عنوان جلسه *',
                          filled: true,
                          fillColor: AppColors.background,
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
                            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: descController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: 'توضیحات جلسه (اختیاری)',
                          filled: true,
                          fillColor: AppColors.background,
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
                            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      InkWell(
                        onTap: () async {
                          final now = DateTime.now();
                          final pickedDate = await JalaliDates.pick(
                            context: context,
                            initial: scheduledDateTime ?? now,
                            helpText: 'انتخاب تاریخ جلسه',
                          );
                          if (pickedDate == null || !context.mounted) return;
                          final initialTime = scheduledDateTime != null
                              ? TimeOfDay(hour: scheduledDateTime!.hour, minute: scheduledDateTime!.minute)
                              : const TimeOfDay(hour: 18, minute: 0);
                          final pickedTime = await showTimePicker(
                            context: context,
                            initialTime: initialTime,
                          );
                          final hour = pickedTime?.hour ?? initialTime.hour;
                          final minute = pickedTime?.minute ?? initialTime.minute;
                          setModalState(() {
                            scheduledDateTime = DateTime(
                              pickedDate.year,
                              pickedDate.month,
                              pickedDate.day,
                              hour,
                              minute,
                            );
                          });
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_today_rounded, color: AppColors.primary, size: 20),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'زمان برگزاری',
                                      style: TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      scheduledDateTime == null
                                          ? 'انتخاب تاریخ و ساعت برگزاری'
                                          : JalaliDates.formatDateTime(scheduledDateTime!),
                                      style: TextStyle(
                                        color: scheduledDateTime == null ? AppColors.textMuted : AppColors.textPrimary,
                                        fontWeight: scheduledDateTime == null ? FontWeight.normal : FontWeight.w600,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: AppColors.textMuted),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: maxPartController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9۰-۹٠-٩]')),
                        ],
                        decoration: InputDecoration(
                          labelText: 'حداکثر تعداد شرکت‌کنندگان (اختیاری)',
                          filled: true,
                          fillColor: AppColors.background,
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
                            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      FilledButton(
                        onPressed: submitting
                            ? null
                            : () async {
                                final title = titleController.text.trim();
                                if (title.isEmpty) {
                                  setModalState(() => validationError = 'عنوان جلسه الزامی است.');
                                  return;
                                }
                                setModalState(() {
                                  submitting = true;
                                  validationError = null;
                                });

                                final maxCount = int.tryParse(toEnglishDigits(maxPartController.text.trim()));
                                final updated = await VirtualSessionsApi.update(
                                  session.id,
                                  title: title,
                                  description: descController.text.trim().isNotEmpty ? descController.text.trim() : null,
                                  scheduledAt: scheduledDateTime?.toIso8601String(),
                                  maxParticipants: maxCount,
                                );

                                if (!context.mounted) return;
                                if (updated != null) {
                                  Navigator.of(context).pop();
                                  if (mounted) {
                                    showToast(context, 'تغییرات با موفقیت ذخیره شد.');
                                    _loadSessions();
                                  }
                                } else {
                                  setModalState(() {
                                    submitting = false;
                                    validationError = 'خطا در ویرایش جلسه. لطفاً مجدداً تلاش کنید.';
                                  });
                                }
                              },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: submitting
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text(
                                'ذخیره تغییرات',
                                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStatusChip(VirtualSession session) {
    final (Color bg, Color fg, IconData icon) = switch (session.status) {
      'live' => (AppColors.errorSoft, AppColors.error, Icons.sensors_rounded),
      'scheduled' => (AppColors.backgroundAccent, AppColors.primaryDark, Icons.event_available_rounded),
      'ended' => (const Color(0xFFEFF2F3), AppColors.textSecondary, Icons.check_circle_outline_rounded),
      'cancelled' => (AppColors.errorSoft, AppColors.textMuted, Icons.cancel_outlined),
      _ => (AppColors.backgroundAccent, AppColors.textSecondary, Icons.info_outline_rounded),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (session.isLive) ...[
            const _PulsingDot(),
            const SizedBox(width: 6),
          ] else ...[
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            session.statusLabel,
            style: TextStyle(
              color: fg,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSessionCard(VirtualSession session) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: session.isLive ? AppColors.error.withValues(alpha: 0.45) : AppColors.border,
          width: session.isLive ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: session.isLive ? 0.05 : 0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildStatusChip(session),
              const Spacer(),
              if (session.electoralDistrict != null && session.electoralDistrict!.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    session.electoralDistrict!,
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Text(
            session.title,
            style: textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              height: 1.3,
            ),
          ),
          if (session.description != null && session.description!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              session.description!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.schedule_rounded, size: 16, color: AppColors.textMuted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _formatDate(session.scheduledAt ?? session.startedAt),
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (session.isLive) ...[
                const Icon(Icons.people_alt_rounded, size: 16, color: AppColors.error),
                const SizedBox(width: 4),
                Text(
                  '${toPersianNumber(session.liveParticipants)} برخط',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.error,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ] else if (session.isEnded) ...[
                const Icon(Icons.groups_outlined, size: 16, color: AppColors.textMuted),
                const SizedBox(width: 4),
                Text(
                  'مجموع: ${toPersianNumber(session.totalParticipants)} (اوج: ${toPersianNumber(session.peakParticipants)})',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ] else if (session.isScheduled) ...[
                const Icon(Icons.group_outlined, size: 16, color: AppColors.textMuted),
                const SizedBox(width: 4),
                Text(
                  session.maxParticipants != null
                      ? 'ظرفیت: ${toPersianNumber(session.maxParticipants!)} نفر'
                      : 'ظرفیت نامحدود',
                  style: textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ],
          ),
          if (session.isScheduled) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                FilledButton.icon(
                  onPressed: () => _handleStart(session),
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: const Text('شروع جلسه'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => _showEditDialog(session),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('ویرایش'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryDark,
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const Spacer(),
                TextButton.icon(
                  onPressed: () => _handleCancel(session),
                  icon: const Icon(Icons.cancel_outlined, size: 16),
                  label: const Text('لغو'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.error,
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  ),
                ),
              ],
            ),
          ] else if (session.isLive) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                FilledButton.icon(
                  onPressed: () => _openBroadcast(session),
                  icon: const Icon(Icons.videocam_rounded, size: 18),
                  label: const Text('ورود به اتاق پخش'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: () => _handleEnd(session),
                  icon: const Icon(Icons.stop_circle_outlined, size: 18),
                  label: const Text('پایان جلسه'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error, width: 1.2),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ],
            ),
          ] else if (session.isEnded && session.recordingUrl != null && session.recordingUrl!.isNotEmpty) ...[
            const SizedBox(height: 12),
            InkWell(
              onTap: () => _showRecordingUrlDialog(session.recordingUrl!),
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.backgroundAccent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.play_circle_fill_rounded, size: 16, color: AppColors.primaryDark),
                    SizedBox(width: 6),
                    Text(
                      'مشاهده لینک ویدیو ضبط‌شده',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('جلسات مجازی'),
        actions: [
          IconButton(
            onPressed: _showScheduleDialog,
            icon: const Icon(Icons.add_circle_outline_rounded),
            tooltip: 'ثبت جلسه جدید',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showScheduleDialog,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('جلسه جدید', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Builder(
        builder: (context) {
          if (_loading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          }

          if (_error != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off_rounded, size: 48, color: AppColors.textMuted),
                    const SizedBox(height: 12),
                    Text(
                      _error!,
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.tonal(
                      onPressed: _loadSessions,
                      child: const Text('تلاش مجدد'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (_sessions.isEmpty) {
            return EmptyState(
              icon: Icons.video_camera_front_outlined,
              title: 'هنوز جلسه‌ای ثبت نشده است.',
              subtitle: 'می‌توانید برای گفت‌وگو و ارتباط با مردم حوزه انتخابیه یک جلسه مجازی جدید زمان‌بندی کنید.',
              actionLabel: 'ثبت جلسه جدید',
              onAction: _showScheduleDialog,
            );
          }

          final sorted = _sortedSessions;

          return RefreshIndicator(
            onRefresh: _loadSessions,
            color: AppColors.primary,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
              itemCount: sorted.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                return _buildSessionCard(sorted[index]);
              },
            ),
          );
        },
      ),
    );
  }

  void _showRecordingUrlDialog(String url) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.video_library_rounded, color: AppColors.primary),
            SizedBox(width: 8),
            Text('لینک ضبط جلسه', style: TextStyle(fontSize: 16)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'آدرس ویدیوی ضبط‌شده جلسه:',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
              ),
              child: SelectableText(
                url,
                style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('بستن'),
          ),
        ],
      ),
    );
  }
}

class _PulsingDot extends StatefulWidget {
  const _PulsingDot();

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.35, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) => Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.error.withValues(alpha: _animation.value),
          boxShadow: [
            BoxShadow(
              color: AppColors.error.withValues(alpha: _animation.value * 0.5),
              blurRadius: 4,
              spreadRadius: 1,
            ),
          ],
        ),
      ),
    );
  }
}
