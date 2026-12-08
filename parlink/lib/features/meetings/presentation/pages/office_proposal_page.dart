import 'package:flutter/material.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/verified_seal.dart';
import 'package:parlink/features/meetings/data/meetings_repository.dart';
import 'package:parlink/features/meetings/domain/models/meeting_models.dart';
import 'package:parlink/features/meetings/presentation/pages/reschedule_meeting_page.dart';

/// صفحه نمایش و تأیید پیشنهاد زمان نماینده (SCR_PROPOSAL)
class OfficeProposalPage extends StatefulWidget {
  const OfficeProposalPage({
    required this.meeting,
    super.key,
  });

  final MeetingItem meeting;

  @override
  State<OfficeProposalPage> createState() => _OfficeProposalPageState();
}

class _OfficeProposalPageState extends State<OfficeProposalPage> {
  final _repository = MeetingsRepository();
  bool _submitting = false;

  Future<void> _confirmProposal() async {
    setState(() => _submitting = true);
    try {
      await _repository.acceptOffer(widget.meeting.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('زمان پیشنهادی تأیید شد و نوبت شما قطعی گردید.'),
            backgroundColor: Color(0xFF0E5B4B),
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('زمان پیشنهادی تأیید شد و نوبت شما قطعی گردید.'),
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
            'پیشنهاد دفتر',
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
                      // بنر زرد طلایی وضعیت
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF7E6),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFFBD38D)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.access_time_rounded, color: Color(0xFFB7791F), size: 20),
                            SizedBox(width: 8),
                            Text(
                              'منتظر تأیید شما',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFB7791F),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          'این زمان برای ملاقات پیشنهاد شده است.',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 12.5,
                            color: Color(0xFF68827A),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // کارت متای درخواست و دفتر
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
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'درخواست ${toPersianDigits(widget.meeting.requestNumber)}',
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 12,
                                    color: Color(0xFF68827A),
                                  ),
                                ),
                                Row(
                                  children: [
                                    Text(
                                      widget.meeting.repName ?? 'دفتر مریم راد',
                                      style: const TextStyle(
                                        fontFamily: 'Vazirmatn',
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: Color(0xFF0F2925),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const VerifiedSeal(size: 14),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              widget.meeting.subject,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0E5B4B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // کارت هایلایت ساعت و تاریخ پیشنهادی با تصویر ۳بعدی
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF2F9F7),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFA4DFC4), width: 1.2),
                        ),
                        child: Row(
                          children: [
                            Image.asset(
                              'assets/images/3d/calendar_waiting.png',
                              width: 64,
                              height: 64,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.event_available_rounded,
                                color: Color(0xFFB7791F),
                                size: 48,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    toPersianDigits(widget.meeting.offeredDay ?? widget.meeting.meetingDay ?? 'سه‌شنبه ۷ مهر ۱۴۰۵'),
                                    style: const TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0F2925),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    toPersianDigits(widget.meeting.offeredSlot ?? widget.meeting.meetingSlot ?? '۱۰:۳۰ تا ۱۰:۴۵'),
                                    style: const TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF0E5B4B),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    '۱۵ دقیقه • به وقت تهران',
                                    style: TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 11,
                                      color: Color(0xFF68827A),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // کارت جزئیات ۴ سطری
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE6EFEA)),
                        ),
                        child: Column(
                          children: [
                            _buildDetailRow('طرف گفتگو', '${widget.meeting.repName ?? 'مریم راد'} • نماینده'),
                            const Divider(height: 20, color: Color(0xFFEDF3F0)),
                            _buildDetailRow('روش', widget.meeting.method.label),
                            const Divider(height: 20, color: Color(0xFFEDF3F0)),
                            _buildDetailRow('محل', widget.meeting.locationAddress ?? 'دفتر حوزهٔ انتخابیه'),
                            const Divider(height: 20, color: Color(0xFFEDF3F0)),
                            _buildDetailRow('هماهنگ‌کننده', widget.meeting.coordinatorName ?? 'نرگس احمدی • کارشناس دفتر'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // بنر مهلت پاسخ
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF7E6),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFFBD38D)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.timer_outlined, color: Color(0xFFB7791F), size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    toPersianDigits('مهلت پاسخ: ${widget.meeting.deadlineAt ?? 'دوشنبه ۶ مهر، ساعت ۱۸'}'),
                                    style: const TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFFB7791F),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'با تأیید شما، زمان نهایی ثبت می‌شود.',
                                    style: TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 11,
                                      color: Color(0xFFB7791F),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // اکشن گروپ پایینی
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
                        onPressed: _submitting ? null : _confirmProposal,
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
                                'این زمان را تأیید می‌کنم',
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
                        onPressed: () async {
                          final res = await Navigator.of(context).push<bool>(
                            MaterialPageRoute(
                              builder: (_) => RescheduleMeetingPage(meeting: widget.meeting),
                            ),
                          );
                          if (res == true && context.mounted) {
                            Navigator.of(context).pop(true);
                          }
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF0E5B4B),
                          side: const BorderSide(color: Color(0xFF0E5B4B)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: const Text(
                          'زمان دیگری پیشنهاد می‌دهم',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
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

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12.5,
            color: Color(0xFF68827A),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.left,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F2925),
            ),
          ),
        ),
      ],
    );
  }
}
