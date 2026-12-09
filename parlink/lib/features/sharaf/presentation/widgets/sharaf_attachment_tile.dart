import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:parlink/core/config/api_config.dart';

typedef AttachmentBytesFetcher = Future<Uint8List> Function(String resolvedUrl);

/// ویجت نمایش و بازکردن پیوست (تصویر یا سند) در فرم، کارت سوابق و جزئیات همکاری.
class SharafAttachmentTile extends StatelessWidget {
  final String? attachmentUrl;
  final String? attachmentName;
  final int? attachmentSize;
  final bool isUploading;
  final bool compact;
  final VoidCallback? onRemove;
  final AttachmentBytesFetcher? bytesFetcher;

  const SharafAttachmentTile({
    super.key,
    this.attachmentUrl,
    this.attachmentName,
    this.attachmentSize,
    this.isUploading = false,
    this.compact = false,
    this.onRemove,
    this.bytesFetcher,
  });

  /// تبدیل آدرس نسبی یا کامل پیوست به URL قابل بارگذاری.
  static String resolveUrl(String? rawUrl) {
    final trimmed = rawUrl?.trim() ?? '';
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }

    final base = Uri.parse(ApiConfig.baseUrl);
    final normalizedPath = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    if (base.path.isNotEmpty && normalizedPath.startsWith('${base.path}/')) {
      return Uri(
        scheme: base.scheme,
        host: base.host,
        port: base.hasPort ? base.port : null,
        path: normalizedPath,
      ).toString();
    }
    final baseClean = ApiConfig.baseUrl.replaceAll(RegExp(r'/+$'), '');
    return '$baseClean$normalizedPath';
  }

  /// بررسی تصویر بودن پیوست از روی نام یا آدرس.
  static bool isImageAttachment({String? url, String? name}) {
    final target = (name?.trim().isNotEmpty == true ? name! : (url ?? ''))
        .split('?')
        .first
        .toLowerCase();
    return target.endsWith('.png') ||
        target.endsWith('.jpg') ||
        target.endsWith('.jpeg') ||
        target.endsWith('.webp') ||
        target.endsWith('.gif');
  }

  /// قالب‌بندی خوانا برای حجم فایل.
  static String formatSize(int? bytes) {
    if (bytes == null || bytes <= 0) return '';
    if (bytes < 1024) return '$bytes بایت';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} کیلوبایت';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} مگابایت';
  }

  static String _mimeTypeForName(String fileName) {
    final lower = fileName.toLowerCase();
    if (lower.endsWith('.pdf')) return 'application/pdf';
    if (lower.endsWith('.doc')) return 'application/msword';
    if (lower.endsWith('.docx')) {
      return 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
    }
    if (lower.endsWith('.xls')) return 'application/vnd.ms-excel';
    if (lower.endsWith('.xlsx')) {
      return 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
    }
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) return 'image/jpeg';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'application/octet-stream';
  }

  String get _displayName {
    final name = attachmentName?.trim() ?? '';
    if (name.isNotEmpty) return name;
    final url = attachmentUrl?.trim() ?? '';
    if (url.isNotEmpty) {
      final seg = Uri.tryParse(url)?.pathSegments.lastWhere(
        (s) => s.trim().isNotEmpty,
        orElse: () => '',
      );
      if (seg != null && seg.isNotEmpty) return seg;
    }
    return 'فایل پیوست';
  }

  IconData _iconForAttachment() {
    final lower = _displayName.toLowerCase();
    if (isImageAttachment(url: attachmentUrl, name: _displayName)) {
      return Icons.image_outlined;
    }
    if (lower.endsWith('.pdf')) return Icons.picture_as_pdf_outlined;
    if (lower.endsWith('.xls') || lower.endsWith('.xlsx')) {
      return Icons.table_chart_outlined;
    }
    if (lower.endsWith('.doc') || lower.endsWith('.docx')) {
      return Icons.description_outlined;
    }
    return Icons.attach_file_rounded;
  }

  Future<Uint8List> _fetchBytes(String resolvedUrl) async {
    if (bytesFetcher != null) return bytesFetcher!(resolvedUrl);
    final res = await http
        .get(Uri.parse(resolvedUrl))
        .timeout(ApiConfig.receiveTimeout);
    if (res.statusCode >= 400) {
      throw Exception('خطا در دریافت فایل از سرور (کد ${res.statusCode})');
    }
    return res.bodyBytes;
  }

  Future<void> _saveToDevice(
    BuildContext context,
    String resolvedUrl,
    String fileName,
  ) async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final bytes = await _fetchBytes(resolvedUrl);
      final saved = await FilePicker.saveFile(
        dialogTitle: 'ذخیره فایل پیوست',
        fileName: fileName,
        bytes: bytes,
        mimeType: _mimeTypeForName(fileName),
      );
      if (saved != null) {
        messenger?.showSnackBar(
          const SnackBar(
            content: Text(
              'فایل پیوست با موفقیت ذخیره شد.',
              style: TextStyle(fontFamily: 'Vazirmatn'),
            ),
            backgroundColor: Color(0xFF00A898),
          ),
        );
      }
    } catch (e) {
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            'خطا در دریافت یا ذخیره فایل: $e',
            style: const TextStyle(fontFamily: 'Vazirmatn'),
          ),
          backgroundColor: const Color(0xFFB33828),
        ),
      );
    }
  }

  Future<void> _openAttachment(BuildContext context) async {
    if (isUploading) return;
    await openAttachment(
      context,
      attachmentUrl: attachmentUrl,
      attachmentName: attachmentName,
      attachmentSize: attachmentSize,
      bytesFetcher: bytesFetcher,
    );
  }

  /// باز کردن پیش‌نمایش تصویر یا دیالوگ ذخیره سند پیوست.
  static Future<void> openAttachment(
    BuildContext context, {
    String? attachmentUrl,
    String? attachmentName,
    int? attachmentSize,
    AttachmentBytesFetcher? bytesFetcher,
  }) async {
    final tile = SharafAttachmentTile(
      attachmentUrl: attachmentUrl,
      attachmentName: attachmentName,
      attachmentSize: attachmentSize,
      bytesFetcher: bytesFetcher,
    );
    final resolvedUrl = resolveUrl(attachmentUrl);
    if (resolvedUrl.isEmpty) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text(
            'آدرس فایل پیوست هنوز آماده نیست.',
            style: TextStyle(fontFamily: 'Vazirmatn'),
          ),
          backgroundColor: Color(0xFF9C6908),
        ),
      );
      return;
    }

    if (isImageAttachment(url: resolvedUrl, name: tile._displayName)) {
      await showDialog<void>(
        context: context,
        builder: (ctx) => Directionality(
          textDirection: TextDirection.rtl,
          child: Dialog(
            backgroundColor: const Color(0xFF102427),
            insetPadding: const EdgeInsets.all(14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                  child: Row(
                    children: [
                      const Icon(Icons.image_outlined, color: Colors.white70, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          tile._displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'ذخیره تصویر',
                        onPressed: () =>
                            tile._saveToDevice(ctx, resolvedUrl, tile._displayName),
                        icon: const Icon(Icons.download_rounded, color: Colors.white),
                      ),
                      IconButton(
                        tooltip: 'بستن',
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 460),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(18),
                      ),
                      child: InteractiveViewer(
                        minScale: 0.8,
                        maxScale: 4.0,
                        child: Image.network(
                          resolvedUrl,
                          fit: BoxFit.contain,
                          loadingBuilder: (context, child, progress) {
                            if (progress == null) return child;
                            return const SizedBox(
                              height: 220,
                              child: Center(
                                child: CircularProgressIndicator(color: Colors.white),
                              ),
                            );
                          },
                          errorBuilder: (_, _, _) => const Padding(
                            padding: EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.broken_image_outlined, color: Colors.white70, size: 42),
                                SizedBox(height: 8),
                                Text(
                                  'بارگذاری پیش‌نمایش تصویر با خطا مواجه شد.',
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 12,
                                    color: Colors.white70,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (ctx) => _DocumentAttachmentDialog(
        fileName: tile._displayName,
        sizeText: formatSize(attachmentSize),
        resolvedUrl: resolvedUrl,
        onDownload: () => tile._fetchBytes(resolvedUrl),
        mimeType: _mimeTypeForName(tile._displayName),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sizeText = formatSize(attachmentSize);
    final pad = compact
        ? const EdgeInsets.symmetric(horizontal: 10, vertical: 8)
        : const EdgeInsets.symmetric(horizontal: 12, vertical: 10);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isUploading ? null : () => _openAttachment(context),
        borderRadius: BorderRadius.circular(11),
        child: Container(
          padding: pad,
          decoration: BoxDecoration(
            color: const Color(0xFFF4F9F7),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: const Color(0xFFD5E6DD)),
          ),
          child: Row(
            children: [
              Container(
                width: compact ? 32 : 36,
                height: compact ? 32 : 36,
                decoration: BoxDecoration(
                  color: const Color(0xFFE7F5F0),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: isUploading
                    ? const Padding(
                        padding: EdgeInsets.all(8),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF00A898),
                        ),
                      )
                    : Icon(
                        _iconForAttachment(),
                        size: compact ? 18 : 20,
                        color: const Color(0xFF00A898),
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: compact ? 11.5 : 12,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isUploading
                          ? 'در حال ارسال فایل به سرور...'
                          : (sizeText.isNotEmpty
                              ? '$sizeText · برای مشاهده یا ذخیره بزنید'
                              : 'فایل پیوست · برای مشاهده یا ذخیره بزنید'),
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 10.5,
                        color: Color(0xFF5A6570),
                      ),
                    ),
                  ],
                ),
              ),
              if (!isUploading)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFDDE3E6)),
                  ),
                  child: const Text(
                    'مشاهده',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF00A898),
                    ),
                  ),
                ),
              if (onRemove != null) ...[
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'حذف پیوست',
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  padding: EdgeInsets.zero,
                  onPressed: onRemove,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 19,
                    color: Color(0xFFB33828),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DocumentAttachmentDialog extends StatefulWidget {
  final String fileName;
  final String sizeText;
  final String resolvedUrl;
  final Future<Uint8List> Function() onDownload;
  final String mimeType;

  const _DocumentAttachmentDialog({
    required this.fileName,
    required this.sizeText,
    required this.resolvedUrl,
    required this.onDownload,
    required this.mimeType,
  });

  @override
  State<_DocumentAttachmentDialog> createState() => _DocumentAttachmentDialogState();
}

class _DocumentAttachmentDialogState extends State<_DocumentAttachmentDialog> {
  bool _downloading = false;
  String? _error;

  Future<void> _downloadAndSave() async {
    setState(() {
      _downloading = true;
      _error = null;
    });

    try {
      final bytes = await widget.onDownload();
      final savedUri = await FilePicker.saveFile(
        dialogTitle: 'ذخیره فایل پیوست',
        fileName: widget.fileName,
        bytes: bytes,
        mimeType: widget.mimeType,
      );
      if (!mounted) return;
      if (savedUri != null) {
        Navigator.of(context).pop();
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text(
              'فایل پیوست با موفقیت در دستگاه ذخیره شد.',
              style: TextStyle(fontFamily: 'Vazirmatn'),
            ),
            backgroundColor: Color(0xFF00A898),
          ),
        );
      } else {
        setState(() => _downloading = false);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _error = 'خطا در دانلود فایل: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Row(
          children: [
            Icon(Icons.attach_file_rounded, color: Color(0xFF00A898), size: 22),
            SizedBox(width: 8),
            Text(
              'فایل پیوست فعالیت',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A1A1A),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.fileName,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1A1A1A),
              ),
            ),
            if (widget.sizeText.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'حجم فایل: ${widget.sizeText}',
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 11.5,
                  color: Color(0xFF5A6570),
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFDF0ED),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFE7BEB5)),
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11.5,
                    color: Color(0xFFB33828),
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: _downloading ? null : () => Navigator.of(context).pop(),
            child: const Text(
              'بستن',
              style: TextStyle(fontFamily: 'Vazirmatn', color: Color(0xFF5A6570)),
            ),
          ),
          ElevatedButton.icon(
            onPressed: _downloading ? null : _downloadAndSave,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00A898),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
            ),
            icon: _downloading
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : const Icon(Icons.download_rounded, size: 18),
            label: Text(
              _downloading ? 'در حال دریافت...' : 'دریافت و ذخیره فایل',
              style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
