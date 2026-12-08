import 'package:flutter/material.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/core/utils.dart';
import 'package:parlink_web/features/meetings/data/meetings_repository.dart';
import 'package:parlink_web/features/meetings/domain/meeting_models.dart';
import 'package:parlink_web/features/virtual_session/citizen_live_session_page.dart';

class MeetingDetailPage extends StatefulWidget {
  const MeetingDetailPage({
    required this.meetingId,
    this.initialMeeting,
    super.key,
  });

  final int meetingId;
  final MeetingItem? initialMeeting;

  @override
  State<MeetingDetailPage> createState() => _MeetingDetailPageState();
}

class _MeetingDetailPageState extends State<MeetingDetailPage> {
  final _repository = MeetingsRepository();
  late MeetingItem _meeting;
  bool _loading = false;
  bool _actionBusy = false;

  @override
  void initState() {
    super.initState();
    _meeting = widget.initialMeeting ??
        MeetingItem(
          id: widget.meetingId,
          requestNumber: '${widget.meetingId}',
          method: MeetingMethod.inPerson,
          status: MeetingStatus.pending,
          subject: 'ملاقات با نماینده',
        );
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() => _loading = true);
    try {
      final res = await _repository.fetchById(widget.meetingId);
      if (mounted) setState(() => _meeting = res);
    } catch (_) {
      // Keep initial
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _acceptOffer() async {
    setState(() => _actionBusy = true);
    try {
      final updated = await _repository.acceptOffer(_meeting.id);
      if (mounted) {
        setState(() => _meeting = updated);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('زمان پیشنهادی با موفقیت تأیید شد و جلسه قطعی گردید.'),
            backgroundColor: Color(0xFF00A898),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطا: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _actionBusy = false);
    }
  }

  Future<void> _reschedule() async {
    final reasonController = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('درخواست تغییر زمان جلسه'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'لطفاً دلیل درخواست تغییر زمان را بنویسید تا دفتر بررسی کند:',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'دلیل تغییر زمان',
                  hintText: 'مثال: تداخل با ساعت کاری یا سفر کاری...',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('ثبت درخواست تغییر'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && reasonController.text.trim().isNotEmpty) {
      setState(() => _actionBusy = true);
      try {
        final updated = await _repository.reschedule(
          id: _meeting.id,
          reason: reasonController.text.trim(),
        );
        if (mounted) {
          setState(() => _meeting = updated);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('درخواست تغییر زمان برای دفتر نماینده ارسال شد.'),
              backgroundColor: Color(0xFF00A898),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطا: $e'), backgroundColor: Colors.red),
          );
        }
      } finally {
        if (mounted) setState(() => _actionBusy = false);
      }
    }
  }

  Future<void> _cancel() async {
    final reasonController = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('لغو نوبت ملاقات'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'آیا از لغو این نوبت اطمینان دارید؟ لطفاً دلیل لغو را ذکر کنید:',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'علت انصراف / لغو',
                  hintText: 'مثال: رفع شدن مشکل یا عدم امکان حضور...',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('بازگشت'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('تأیید و لغو جلسه'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && reasonController.text.trim().isNotEmpty) {
      setState(() => _actionBusy = true);
      try {
        final updated = await _repository.cancel(
          id: _meeting.id,
          reason: reasonController.text.trim(),
        );
        if (mounted) {
          setState(() => _meeting = updated);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('نوبت ملاقات با موفقیت لغو شد.'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطا: $e'), backgroundColor: Colors.red),
          );
        }
      } finally {
        if (mounted) setState(() => _actionBusy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text('جزئیات نوبت ${_meeting.requestNumberFa}'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'تازه‌سازی',
              onPressed: _loadDetail,
            ),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // وضعیت
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Color(_meeting.status.bgCode),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: Color(_meeting.status.fgCode)
                                .withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _meeting.status == MeetingStatus.confirmed
                                  ? Icons.check_circle_outline_rounded
                                  : (_meeting.status == MeetingStatus.cancelled
                                      ? Icons.cancel_outlined
                                      : Icons.pending_outlined),
                              color: Color(_meeting.status.fgCode),
                              size: 28,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _meeting.status.label,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                      color: Color(_meeting.status.fgCode),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _meeting.status ==
                                            MeetingStatus.awaitingUser
                                        ? 'دفتر نماینده زمان جدیدی پیشنهاد داده است؛ لطفاً تأیید یا درخواست زمان دیگری فرمایید.'
                                        : (_meeting.status ==
                                                MeetingStatus.confirmed
                                            ? 'این جلسه قطعی شده است. لطفاً رأس ساعت مقرر آماده باشید.'
                                            : 'درخواست شما در کارتابل دفتر در حال بررسی و نوبت‌دهی است.'),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: Color(_meeting.status.fgCode)
                                          .withValues(alpha: 0.9),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // کارت جزئیات
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _meeting.subject,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 17,
                                ),
                              ),
                              if (_meeting.note != null &&
                                  _meeting.note!.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Text(
                                  _meeting.note!,
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13.5,
                                    height: 1.6,
                                  ),
                                ),
                              ],
                              const Divider(height: 24),
                              _buildRow(
                                Icons.tune_rounded,
                                'شیوه ملاقات',
                                _meeting.method.label,
                              ),
                              const SizedBox(height: 10),
                              _buildRow(
                                Icons.person_outline,
                                'طرف ملاقات',
                                _meeting.repName ?? 'نماینده',
                              ),
                              const SizedBox(height: 10),
                              _buildRow(
                                Icons.schedule_rounded,
                                'زمان جلسه',
                                _meeting.meetingDay != null
                                    ? '${_meeting.meetingDay} ساعت ${_meeting.meetingSlot ?? ''}'
                                    : 'تعیین نشده',
                              ),
                              if (_meeting.offeredDay != null) ...[
                                const SizedBox(height: 10),
                                _buildRow(
                                  Icons.edit_calendar_rounded,
                                  'پیشنهاد دفتر',
                                  '${_meeting.offeredDay} ساعت ${_meeting.offeredSlot ?? ''}',
                                  highlight: true,
                                ),
                              ],
                              if (_meeting.method == MeetingMethod.inPerson) ...[
                                const SizedBox(height: 10),
                                _buildRow(
                                  Icons.location_on_outlined,
                                  'محل حضور',
                                  _meeting.locationAddress ??
                                      'تهران، بهارستان، ساختمان مراجعات مردمی',
                                ),
                              ],
                              const SizedBox(height: 10),
                              _buildRow(
                                Icons.support_agent_outlined,
                                'هماهنگ‌کننده',
                                '${_meeting.coordinatorName ?? 'دفتر ارتباطات'} (${toPersianDigits(_meeting.coordinatorPhone ?? '۰۲۱-۳۹۹۳۱')})',
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // لابی ویدیویی آنلاین
                      if (_meeting.method == MeetingMethod.online &&
                          _meeting.status == MeetingStatus.confirmed) ...[
                        Card(
                          color: AppColors.backgroundAccent,
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                const Icon(Icons.videocam_rounded,
                                    color: AppColors.primary, size: 32),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'لابی ویدیویی جلسه برخط',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14.5,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'اتاق: ${_meeting.onlineLobbyRoom ?? 'lobby-${_meeting.id}'}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                FilledButton.icon(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => CitizenLiveSessionPage(
                                          sessionId: _meeting.id,
                                        ),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.login_rounded, size: 18),
                                  label: const Text('ورود به لابی'),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // اقدامات
                      if (_meeting.status == MeetingStatus.awaitingUser) ...[
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton(
                                onPressed: _actionBusy ? null : _acceptOffer,
                                child: _actionBusy
                                    ? const SizedBox(
                                        height: 20,
                                        width: 20,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Text('تأیید زمان پیشنهادی دفتر'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: _actionBusy ? null : _reschedule,
                                child: const Text('درخواست زمان دیگر'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],

                      if (_meeting.status == MeetingStatus.pending ||
                          _meeting.status == MeetingStatus.confirmed ||
                          _meeting.status == MeetingStatus.awaitingUser) ...[
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            side: const BorderSide(color: Colors.redAccent),
                          ),
                          onPressed: _actionBusy ? null : _cancel,
                          icon: const Icon(Icons.close_rounded, size: 18),
                          label: const Text('انصراف و لغو این ملاقات'),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // تایم‌لاین رویدادها
                      if (_meeting.logs.isNotEmpty) ...[
                        const Text(
                          'تاریخچه و مراحل بررسی',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              children: _meeting.logs.map((log) {
                                return Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 6),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Icon(
                                        Icons.check_circle_rounded,
                                        size: 16,
                                        color: AppColors.primary,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          log.description ?? log.action,
                                          style: const TextStyle(fontSize: 13),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildRow(IconData icon, String label, String value,
      {bool highlight = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon,
            size: 18,
            color: highlight ? AppColors.accent : AppColors.textMuted),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: highlight ? FontWeight.w800 : FontWeight.w600,
              color: highlight ? AppColors.accent : AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
