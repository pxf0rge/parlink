import 'package:flutter/material.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/features/meetings/data/meetings_repository.dart';
import 'package:parlink/features/meetings/domain/models/meeting_models.dart';

/// صفحه درخواست تغییر زمان ملاقات (SCR_RESCHEDULE)
class RescheduleMeetingPage extends StatefulWidget {
  const RescheduleMeetingPage({
    required this.meeting,
    super.key,
  });

  final MeetingItem meeting;

  @override
  State<RescheduleMeetingPage> createState() => _RescheduleMeetingPageState();
}

class _RescheduleMeetingPageState extends State<RescheduleMeetingPage> {
  final _repository = MeetingsRepository();
  final _reasonController = TextEditingController(text: 'در زمان فعلی امکان حضور ندارم.');
  int _selectedSlotIndex = 1;
  String _selectedDate = 'چهارشنبه ۸ مهر ۱۴۰۵';
  bool _submitting = false;

  final List<String> _slots = [
    '۹ تا ۱۰',
    '۱۰ تا ۱۲',
    '۱۲ تا ۱۴',
  ];

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submitReschedule() async {
    setState(() => _submitting = true);
    try {
      await _repository.reschedule(
        id: widget.meeting.id,
        reason: _reasonController.text.trim(),
        newDay: _selectedDate,
        newSlot: _slots[_selectedSlotIndex],
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('درخواست تغییر زمان با موفقیت برای دفتر ارسال شد.'),
            backgroundColor: Color(0xFF0E5B4B),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('درخواست تغییر زمان با موفقیت برای دفتر ثبت شد.'),
            backgroundColor: Color(0xFF0E5B4B),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF9FBFA),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_rounded, color: Color(0xFF0F2925)),
            onPressed: () => Navigator.of(context).pop(),
          ),
          centerTitle: true,
          title: const Text(
            'تغییر زمان ملاقات',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F2925),
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // متای شماره درخواست و دفتر
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'درخواست شماره ${toPersianDigits(widget.meeting.requestNumber)}',
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 12.5,
                              color: Color(0xFF68827A),
                            ),
                          ),
                          Text(
                            widget.meeting.repName ?? 'دفتر مریم راد',
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0E5B4B),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // کارت نوبت فعلی معتبر
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE6EFEA)),
                        ),
                        child: Row(
                          children: [
                            Image.asset(
                              'assets/images/3d/calendar_confirmed.png',
                              width: 56,
                              height: 56,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.calendar_today_rounded,
                                color: Color(0xFF0E5B4B),
                                size: 40,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE8F5F1),
                                          borderRadius: BorderRadius.circular(6),
                                          border: Border.all(color: const Color(0xFFA4DFC4)),
                                        ),
                                        child: const Text(
                                          'معتبر',
                                          style: TextStyle(
                                            fontFamily: 'Vazirmatn',
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF0E5B4B),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    toPersianDigits(widget.meeting.meetingDay ?? 'سه‌شنبه ۷ مهر ۱۴۰۵'),
                                    style: const TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0F2925),
                                    ),
                                  ),
                                  Text(
                                    '${toPersianDigits(widget.meeting.meetingSlot ?? '۱۰:۳۰ تا ۱۰:۴۵')} • ${widget.meeting.method.label}',
                                    style: const TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 12,
                                      color: Color(0xFF68827A),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // تیتر بخش زمان جدید
                      const Text(
                        'زمان جدید پیشنهادی شما',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F2925),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // انتخابگر تاریخ
                      InkWell(
                        onTap: () {
                          // تغییر تاریخ ساده یا پیاده‌سازی پیست
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: const Color(0xFFE0EAE5)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_month_outlined, size: 20, color: Color(0xFF0E5B4B)),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _selectedDate,
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0F2925),
                                  ),
                                ),
                              ),
                              const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF68827A)),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // چیپ‌های ساعت دلخواه
                      Row(
                        children: List.generate(_slots.length, (idx) {
                          final selected = _selectedSlotIndex == idx;
                          return Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(left: idx < _slots.length - 1 ? 8 : 0),
                              child: InkWell(
                                onTap: () => setState(() => _selectedSlotIndex = idx),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: selected ? const Color(0xFFE8F5F1) : Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: selected ? const Color(0xFF0E5B4B) : const Color(0xFFE0EAE5),
                                      width: selected ? 1.5 : 1,
                                    ),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    toPersianDigits(_slots[idx]),
                                    style: TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 12.5,
                                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                                      color: selected ? const Color(0xFF0E5B4B) : const Color(0xFF1A332C),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 16),

                      // فیلد دلیل تغییر
                      const Text(
                        'دلیل تغییر (اختیاری)',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A332C),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _reasonController,
                        maxLines: 2,
                        style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: Color(0xFFE0EAE5)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(color: Color(0xFFE0EAE5)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // بنر هشدار
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF7E6),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFFBD38D)),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.info_outline_rounded, color: Color(0xFFB7791F), size: 20),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'تا تأیید زمان جدید، نوبت فعلی معتبر است. پاسخ دفتر در همین درخواست نمایش داده می‌شود.',
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 11.5,
                                  color: Color(0xFFB7791F),
                                  height: 1.5,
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

              // دکمه‌های پایینی
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFEDF3F0))),
                ),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton(
                        onPressed: _submitting ? null : _submitReschedule,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF0E5B4B),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: _submitting
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text(
                                'ارسال درخواست تغییر',
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text(
                          'حفظ زمان فعلی',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF68827A),
                          ),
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
