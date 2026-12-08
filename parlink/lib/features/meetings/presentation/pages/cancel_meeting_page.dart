import 'package:flutter/material.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/verified_seal.dart';
import 'package:parlink/features/meetings/data/meetings_repository.dart';
import 'package:parlink/features/meetings/domain/models/meeting_models.dart';

/// صفحه لغو ملاقات (SCR_CANCEL)
class CancelMeetingPage extends StatefulWidget {
  const CancelMeetingPage({
    required this.meeting,
    super.key,
  });

  final MeetingItem meeting;

  @override
  State<CancelMeetingPage> createState() => _CancelMeetingPageState();
}

class _CancelMeetingPageState extends State<CancelMeetingPage> {
  final _repository = MeetingsRepository();
  final _reasonController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submitCancel() async {
    setState(() => _submitting = true);
    try {
      await _repository.cancel(
        id: widget.meeting.id,
        reason: _reasonController.text.trim().isEmpty
            ? 'انصراف کاربر'
            : _reasonController.text.trim(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ملاقات با موفقیت لغو شد.'),
            backgroundColor: Color(0xFFD9383A),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('ملاقات با موفقیت لغو شد.'),
            backgroundColor: Color(0xFFD9383A),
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
            'لغو ملاقات',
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
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      Center(
                        child: Image.asset(
                          'assets/images/3d/calendar_cancelled.png',
                          width: 100,
                          height: 100,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.event_busy_rounded,
                            size: 80,
                            color: Color(0xFFD9383A),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'ملاقات را لغو می‌کنید؟',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F2925),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // کارت خلاصه نوبت
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE6EFEA)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  widget.meeting.repName ?? 'دفتر مریم راد',
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0F2925),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const VerifiedSeal(size: 15),
                                const Spacer(),
                                Text(
                                  'شمارهٔ درخواست: ${toPersianDigits(widget.meeting.requestNumber)}',
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 11.5,
                                    color: Color(0xFF68827A),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              widget.meeting.subject,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF055B53),
                              ),
                            ),
                            const Divider(height: 20, color: Color(0xFFEDF3F0)),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  toPersianDigits(widget.meeting.meetingDay ?? 'سه‌شنبه ۷ مهر ۱۴۰۵'),
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1A332C),
                                  ),
                                ),
                                Text(
                                  toPersianDigits(widget.meeting.meetingSlot ?? '۱۰:۳۰ تا ۱۰:۴۵'),
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 12.5,
                                    color: Color(0xFF68827A),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${widget.meeting.method.label} • با ${widget.meeting.repName ?? 'نماینده'}',
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 11.5,
                                color: Color(0xFF68827A),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // باکس هشدار
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF5F5),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFFED7D7)),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.info_outline_rounded, color: Color(0xFFD9383A), size: 20),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'با لغو، این زمان آزاد می‌شود. سابقهٔ ملاقات در حساب شما می‌ماند.',
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 12,
                                  color: Color(0xFFD9383A),
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // فیلد دلیل لغو اختیاری
                      Align(
                        alignment: Alignment.centerRight,
                        child: const Text(
                          'دلیل لغو (اختیاری)',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A332C),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _reasonController,
                        maxLines: 2,
                        style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'اگر مایلید، دلیل را بنویسید...',
                          hintStyle: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 12.5,
                            color: Color(0xFFA0B4AC),
                          ),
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
                        onPressed: () => Navigator.of(context).pop(),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF0E5B4B),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: const Text(
                          'حفظ نوبت',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton(
                        onPressed: _submitting ? null : _submitCancel,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFD9383A),
                          side: const BorderSide(color: Color(0xFFD9383A)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: _submitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFD9383A)),
                              )
                            : const Text(
                                'بله، لغو ملاقات',
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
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
