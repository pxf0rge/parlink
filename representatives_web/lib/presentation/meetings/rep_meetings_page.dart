import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/api/meetings_api.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/utils/persian_digits.dart';

class RepMeetingsPage extends StatefulWidget {
  const RepMeetingsPage({super.key});

  @override
  State<RepMeetingsPage> createState() => _RepMeetingsPageState();
}

class _RepMeetingsPageState extends State<RepMeetingsPage> {
  bool _loading = true;
  List<dynamic> _meetings = [];

  @override
  void initState() {
    super.initState();
    _loadMeetings();
  }

  Future<void> _loadMeetings() async {
    setState(() => _loading = true);
    try {
      final list = await MeetingsApi.fetchRepMeetings();
      if (list.isNotEmpty) {
        setState(() {
          _meetings = list;
          _loading = false;
        });
        return;
      }
    } catch (_) {}
    // Fallback demo data
    setState(() {
      _meetings = [
        {
          'id': 1,
          'request_number': '۲۴۸۱',
          'method': 'in_person',
          'subject': 'پیگیری احداث زیرگذر بلوار کشاورز و پل عابر',
          'status': 'confirmed',
          'meeting_day': '۱۴۰۵/۰۷/۱۵',
          'meeting_slot': '۱۰:۳۰ - ۱۱:۳۰',
          'citizen_first_name': 'رضا',
          'citizen_last_name': 'محمدی',
          'citizen_phone': '۰۹۱۲۳۴۵۶۷۸۹',
        },
        {
          'id': 2,
          'request_number': '۲۴۸۲',
          'method': 'online',
          'subject': 'بررسی راهکارهای حمایت از استارتاپ‌های فناور استان',
          'status': 'pending',
          'meeting_day': '۱۴۰۵/۰۷/۱۸',
          'meeting_slot': '۱۵:۰۰ - ۱۵:۴۵',
          'citizen_first_name': 'سارا',
          'citizen_last_name': 'کریمی',
          'citizen_phone': '۰۹۳۵۱۲۳۴۵۶۷',
        },
      ];
      _loading = false;
    });
  }

  Future<void> _offerSlot(int id) async {
    final dayController = TextEditingController(text: '۱۴۰۵/۰۷/۲۰');
    final slotController = TextEditingController(text: '۱۱:۰۰ - ۱۲:۰۰');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text('پیشنهاد زمان ملاقات به شهروند', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: dayController,
                decoration: const InputDecoration(labelText: 'روز پیشنهادی', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: slotController,
                decoration: const InputDecoration(labelText: 'ساعت پیشنهادی', border: OutlineInputBorder()),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('ارسال به شهروند'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      await MeetingsApi.offerSlot(id, dayController.text.trim(), slotController.text.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('زمان پیشنهادی برای شهروند ارسال شد.')),
        );
        _loadMeetings();
      }
    }
  }

  Future<void> _confirmMeeting(int id) async {
    await MeetingsApi.confirm(
      id,
      address: 'تهران، بهارستان، ساختمان مراجعات مردمی مجلس',
      lobbyRoom: 'lobby-$id',
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('جلسه با موفقیت تأیید و نهایی شد.')),
      );
      _loadMeetings();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('کارتابل ملاقات‌های مردمی'),
          centerTitle: true,
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _meetings.isEmpty
                    ? const Center(child: Text('درخواست ملاقاتی وجود ندارد.'))
                    : RefreshIndicator(
                        onRefresh: _loadMeetings,
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _meetings.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final m = _meetings[index] as Map<String, dynamic>;
                            final id = (m['id'] as num?)?.toInt() ?? 0;
                            final citizen = '${m['citizen_first_name'] ?? ''} ${m['citizen_last_name'] ?? ''}'.trim();
                            final isConfirmed = m['status'] == 'confirmed';

                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: isConfirmed ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          isConfirmed ? 'تأییدشده' : 'در انتظار بررسی',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: isConfirmed ? const Color(0xFF15803D) : const Color(0xFFD97706),
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        'کد پیگیری: ${toPersianDigits('${m['request_number'] ?? id}')}',
                                        style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    m['subject']?.toString() ?? '',
                                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      const Icon(Icons.person_outline, size: 16, color: AppColors.textMuted),
                                      const SizedBox(width: 4),
                                      Text('متقاضی: $citizen', style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                                      const SizedBox(width: 14),
                                      const Icon(Icons.phone_outlined, size: 16, color: AppColors.textMuted),
                                      const SizedBox(width: 4),
                                      Text(m['citizen_phone']?.toString() ?? '—', style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary)),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      const Icon(Icons.access_time_rounded, size: 16, color: AppColors.primary),
                                      const SizedBox(width: 4),
                                      Text('${m['meeting_day'] ?? ''} ساعت ${m['meeting_slot'] ?? ''}', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.primary)),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      if (!isConfirmed) ...[
                                        Expanded(
                                          child: FilledButton(
                                            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                                            onPressed: () => _confirmMeeting(id),
                                            child: const Text('تأیید جلسه'),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: OutlinedButton(
                                            onPressed: () => _offerSlot(id),
                                            child: const Text('پیشنهاد زمان دیگر'),
                                          ),
                                        ),
                                      ] else
                                        const Expanded(
                                          child: Text(
                                            'جلسه نهایی و قطعی شده است.',
                                            style: TextStyle(color: Color(0xFF15803D), fontWeight: FontWeight.bold, fontSize: 13),
                                            textAlign: TextAlign.center,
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
        ),
      ),
    );
  }
}
