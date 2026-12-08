import 'package:flutter/material.dart';

/// صفحه پیش‌نمایش سند A4 قبل از ارسال (SCR_03)
class OfficeAttachmentPreviewPage extends StatefulWidget {
  const OfficeAttachmentPreviewPage({
    this.officeName = 'دفتر مریم راد',
    this.fileName = 'توضیح کتابخانه.pdf',
    this.pagesCount = '۲ صفحه PDF',
    super.key,
  });

  final String officeName;
  final String fileName;
  final String pagesCount;

  @override
  State<OfficeAttachmentPreviewPage> createState() =>
      _OfficeAttachmentPreviewPageState();
}

class _OfficeAttachmentPreviewPageState
    extends State<OfficeAttachmentPreviewPage> {
  final _noteController = TextEditingController();
  int _currentPage = 1;
  static const int _totalPages = 2;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.of(context).pop({
      'fileName': widget.fileName,
      'pagesCount': widget.pagesCount,
      'note': _noteController.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5F9),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_rounded, color: Color(0xFF0F2925)),
            onPressed: () => Navigator.of(context).pop(),
          ),
          centerTitle: true,
          title: Text(
            'پیش‌نمایش پیوست برای ${widget.officeName}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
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
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // نوار متادیتا
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: Row(
                          children: [
                            Image.asset(
                              'assets/icons/ic_pdf_badge.png',
                              width: 28,
                              height: 28,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Icon(Icons.picture_as_pdf_rounded, color: Colors.red, size: 24),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${widget.fileName} • ${widget.pagesCount}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F2925),
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('فایل جدیدی انتخاب شد.')),
                                );
                              },
                              child: const Text(
                                'انتخاب دیگر',
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF055B53),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // شبیه‌ساز برگه A4
                      Center(
                        child: Container(
                          width: double.infinity,
                          constraints: const BoxConstraints(maxWidth: 360, minHeight: 380),
                          padding: const EdgeInsets.all(22),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFFCBD5E1)),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x12000000),
                                blurRadius: 16,
                                offset: Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // سربرگ سند
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      'صفحه $_currentPage از $_totalPages',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontFamily: 'Vazirmatn',
                                        fontSize: 10.5,
                                        color: Color(0xFF94A3B8),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Flexible(
                                    child: Text(
                                      'جمهوری اسلامی ایران',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontFamily: 'Vazirmatn',
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF475569),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const Divider(height: 18, color: Color(0xFFCBD5E1)),
                              const SizedBox(height: 10),

                              // عنوان سند
                              const Text(
                                'توضیح دربارهٔ کتابخانه',
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF0F2925),
                                ),
                              ),
                              const SizedBox(height: 10),
                              const Text(
                                'موضوع: کمبود فضای مطالعه',
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF055B53),
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'در ساعت‌های عصر، صندلی‌های مطالعه کافی نیست. درخواست داریم امکان افزایش ظرفیت و ساعات فعالیت سالن مطالعه مورد بررسی کارگروه محترم قرار گیرد تا جوانان و دانشجویان امکان بهره‌مندی کامل داشته باشند.',
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 12.5,
                                  color: Color(0xFF334155),
                                  height: 1.6,
                                ),
                              ),
                              const SizedBox(height: 40),
                              const Align(
                                alignment: Alignment.bottomLeft,
                                child: Text(
                                  'امضا و ثبت شهروند',
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 10.5,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // فیلد یادداشت اختیاری
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFCBD5E1)),
                        ),
                        child: TextField(
                          controller: _noteController,
                          maxLines: 2,
                          style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13),
                          decoration: const InputDecoration(
                            hintText: 'توضیح کوتاه (اختیاری)...',
                            hintStyle: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5, color: Color(0xFF94A3B8)),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.all(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // دکمه حذف پیوست
                      Center(
                        child: TextButton.icon(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.red),
                          label: const Text(
                            'حذف پیوست',
                            style: TextStyle(fontFamily: 'Vazirmatn', color: Colors.red, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // دکمه ارسال به دفتر
              Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF055B53),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: const Text(
                      'ارسال به دفتر',
                      style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 14.5, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
