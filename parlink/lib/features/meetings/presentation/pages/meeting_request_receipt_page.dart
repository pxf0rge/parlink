import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/features/meetings/presentation/pages/my_meetings_page.dart';

/// صفحه رسید ثبت موفق درخواست ملاقات (SCR_RECEIPT)
class MeetingRequestReceiptPage extends StatelessWidget {
  const MeetingRequestReceiptPage({
    required this.trackingCode,
    required this.officeName,
    required this.subject,
    required this.methodTitle,
    required this.preferredDate,
    required this.preferredSlot,
    super.key,
  });

  final String trackingCode;
  final String officeName;
  final String subject;
  final String methodTitle;
  final String preferredDate;
  final String preferredSlot;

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
            icon: const Icon(Icons.close_rounded, color: Color(0xFF0F2925)),
            onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
          ),
          centerTitle: true,
          title: const Text(
            'درخواست ثبت شد',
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
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  child: Column(
                    children: [
                      const SizedBox(height: 12),
                      Center(
                        child: Image.asset(
                          'assets/images/3d/calendar_confirmed.png',
                          width: 148,
                          height: 148,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.check_circle_rounded,
                            size: 112,
                            color: Color(0xFF0E5B4B),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'درخواست ملاقات شما ثبت شد',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 23,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F2925),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF7E6),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFBD38D)),
                        ),
                        child: const Text(
                          'در انتظار هماهنگی',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFB7791F),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'زمان پیشنهادی شما پس از هماهنگی دفتر بررسی و نوبت قطعی پیامک خواهد شد.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 13,
                          color: Color(0xFF68827A),
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // کادر کد پیگیری
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE6EFEA)),
                        ),
                        child: Row(
                          children: [
                            const Text(
                              'کد پیگیری:',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 13,
                                color: Color(0xFF68827A),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              toPersianDigits(trackingCode),
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0E5B4B),
                              ),
                            ),
                            const Spacer(),
                            TextButton.icon(
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: trackingCode));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('کد پیگیری در حافظه کپی شد.')),
                                );
                              },
                              icon: const Icon(Icons.copy_rounded, size: 16, color: Color(0xFF0E5B4B)),
                              label: const Text(
                                'کپی',
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0E5B4B),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // کارت خلاصه جزئیات
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE6EFEA)),
                        ),
                        child: Column(
                          children: [
                            _buildSummaryRow('دفتر مقصد', officeName),
                            const Divider(height: 20, color: Color(0xFFEDF3F0)),
                            _buildSummaryRow('موضوع', subject),
                            const Divider(height: 20, color: Color(0xFFEDF3F0)),
                            _buildSummaryRow('شیوه ملاقات', methodTitle),
                            const Divider(height: 20, color: Color(0xFFEDF3F0)),
                            _buildSummaryRow('زمان درخواستی', '$preferredDate ($preferredSlot)'),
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
                        onPressed: () {
                          Navigator.of(context).pushReplacement(
                            MaterialPageRoute(builder: (_) => const MyMeetingsPage()),
                          );
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF0E5B4B),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: const Text(
                          'مشاهده در ملاقات‌های من',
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
                      height: 44,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
                        child: const Text(
                          'بازگشت به خانه',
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

  Widget _buildSummaryRow(String label, String value) {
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
