import 'dart:io';

import 'package:flutter/material.dart';

/// صفحه پیش‌نمایش پیوست قبل از ارسال به دفتر نماینده (SCR_03)
class OfficeAttachmentPreviewPage extends StatefulWidget {
  const OfficeAttachmentPreviewPage({
    this.officeName = 'دفتر نماینده',
    this.fileName = '',
    this.pagesCount = '',
    this.filePath,
    super.key,
  });

  final String officeName;
  final String fileName;
  final String pagesCount;
  final String? filePath;

  @override
  State<OfficeAttachmentPreviewPage> createState() =>
      _OfficeAttachmentPreviewPageState();
}

class _OfficeAttachmentPreviewPageState
    extends State<OfficeAttachmentPreviewPage> {
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  bool get _isImage {
    final target = (widget.filePath ?? widget.fileName).toLowerCase();
    return target.endsWith('.jpg') ||
        target.endsWith('.jpeg') ||
        target.endsWith('.png') ||
        target.endsWith('.webp') ||
        target.endsWith('.gif');
  }

  void _submit() {
    Navigator.of(context).pop({
      'fileName': widget.fileName,
      'filePath': widget.filePath,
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
                              onPressed: () => Navigator.of(context).pop({'reselect': true}),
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
                      if (_isImage &&
                          widget.filePath != null &&
                          File(widget.filePath!).existsSync()) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            constraints: const BoxConstraints(maxHeight: 320),
                            color: Colors.black12,
                            child: Image.file(
                              File(widget.filePath!),
                              fit: BoxFit.contain,
                              width: double.infinity,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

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
