import 'package:flutter/material.dart';
import 'package:parlink/core/widgets/verified_seal.dart';
import 'package:parlink/features/contact_requests/presentation/pages/request_contact_form_page.dart';

/// صفحه مرور پیش‌نویس استخراج‌شده از چت برای ثبت درخواست رسمی (SCR_04)
class ReviewRequestDraftPage extends StatefulWidget {
  const ReviewRequestDraftPage({
    this.officeName = 'دفتر مریم راد',
    this.repId = 101,
    this.initialSubject = 'کمبود فضای مطالعهٔ کتابخانه',
    this.initialBody = 'کتابخانهٔ محلهٔ ما عصرها جای کافی ندارد. لطفاً امکان افزایش فضای مطالعه بررسی شود.',
    this.attachmentName = 'توضیح کتابخانه.pdf',
    super.key,
  });

  final String officeName;
  final int repId;
  final String initialSubject;
  final String initialBody;
  final String? attachmentName;

  @override
  State<ReviewRequestDraftPage> createState() => _ReviewRequestDraftPageState();
}

class _ReviewRequestDraftPageState extends State<ReviewRequestDraftPage> {
  late String _subject;
  late String _body;
  String? _attachment;

  @override
  void initState() {
    super.initState();
    _subject = widget.initialSubject;
    _body = widget.initialBody;
    _attachment = widget.attachmentName;
  }

  void _proceedToFullRequest() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => RequestContactFormPage(
          representativeName: widget.officeName.replaceAll('دفتر ', ''),
          representativeId: widget.repId,
          district: 'حوزه انتخابیه تهران، ری، شمیرانات و اسلامشهر',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_rounded, color: Color(0xFF0F2925)),
            onPressed: () => Navigator.of(context).pop(),
          ),
          centerTitle: true,
          title: const Text(
            'مرور درخواست',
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
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // بج پیش‌نویس و تیتر اصلی
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF7E6),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              'پیش‌نویس',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFB45309),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'این موضوع را پیگیری کنیم؟',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF0F2925),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // کارت اطلاعات پیش‌نویس
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ۱. گیرنده
                            const Text(
                              'گیرندهٔ درخواست',
                              style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5, color: Color(0xFF64748B)),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(
                                  widget.officeName,
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0F2925),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const VerifiedSeal(size: 15),
                              ],
                            ),
                            const Divider(height: 24, color: Color(0xFFF1F5F9)),

                            // ۲. موضوع
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'موضوع',
                                  style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5, color: Color(0xFF64748B)),
                                ),
                                InkWell(
                                  onTap: () {},
                                  child: const Icon(Icons.edit_outlined, size: 16, color: Color(0xFF055B53)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _subject,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0F2925),
                              ),
                            ),
                            const Divider(height: 24, color: Color(0xFFF1F5F9)),

                            // ۳. متن درخواست
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'متن درخواست',
                                  style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5, color: Color(0xFF64748B)),
                                ),
                                InkWell(
                                  onTap: () {},
                                  child: const Icon(Icons.edit_outlined, size: 16, color: Color(0xFF055B53)),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _body,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 13,
                                color: Color(0xFF334155),
                                height: 1.5,
                              ),
                            ),

                            // ۴. پیوست در صورت وجود
                            if (_attachment != null) ...[
                              const Divider(height: 24, color: Color(0xFFF1F5F9)),
                              const Text(
                                'پیوست انتخاب‌شده',
                                style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5, color: Color(0xFF64748B)),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: const Color(0xFFE2E8F0)),
                                ),
                                child: Row(
                                  children: [
                                    Image.asset(
                                      'assets/icons/ic_pdf_badge.png',
                                      width: 22,
                                      height: 22,
                                      fit: BoxFit.contain,
                                      errorBuilder: (_, _, _) => const Icon(Icons.picture_as_pdf, size: 18, color: Colors.red),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        '$_attachment • ۲ صفحه PDF',
                                        style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () => setState(() => _attachment = null),
                                      child: const Icon(Icons.close_rounded, size: 16, color: Color(0xFF94A3B8)),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // کپشن و پیام
                      const Text(
                        'فقط متن و پیوست بالا به درخواست اضافه می‌شود.',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11.5,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'هنوز درخواستی ثبت نشده است.',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F2925),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // دکمه‌های پایینی
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton(
                        onPressed: _proceedToFullRequest,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF055B53),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: const Text(
                          'ادامهٔ ثبت درخواست',
                          style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 14.5, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text(
                        'بازگشت به گفتگو',
                        style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF64748B)),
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
