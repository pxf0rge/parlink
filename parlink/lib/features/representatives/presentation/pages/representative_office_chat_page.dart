import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/verified_seal.dart';
import 'package:parlink/features/representatives/data/office_chat_repository.dart';
import 'package:parlink/features/representatives/domain/models/office_chat_message.dart';
import 'package:parlink/features/representatives/presentation/pages/office_attachment_preview_page.dart';
import 'package:parlink/features/representatives/presentation/pages/review_request_draft_page.dart';

enum MessageType { text, document, actionReview }

class ChatDisplayMessage {
  const ChatDisplayMessage({
    required this.id,
    required this.body,
    required this.fromMe,
    required this.senderName,
    this.type = MessageType.text,
    this.officerTitle,
    this.fileName,
    this.pagesCount,
    this.attachmentUrl,
    this.attachmentName,
    this.attachmentMime,
    this.attachmentSize,
    this.isFailed = false,
    this.time = '۰۹:۱۰',
    this.isSeen = true,
  });

  final String id;
  final String body;
  final bool fromMe;
  final String senderName;
  final MessageType type;
  final String? officerTitle;
  final String? fileName;
  final String? pagesCount;
  final String? attachmentUrl;
  final String? attachmentName;
  final String? attachmentMime;
  final int? attachmentSize;
  final bool isFailed;
  final String time;
  final bool isSeen;

  bool get hasAttachment =>
      attachmentUrl != null && attachmentUrl!.trim().isNotEmpty;

  bool get isImageAttachment {
    final mime = (attachmentMime ?? '').toLowerCase();
    if (mime.startsWith('image/')) return true;
    final target = (attachmentUrl ?? attachmentName ?? fileName ?? '').toLowerCase();
    return target.endsWith('.jpg') ||
        target.endsWith('.jpeg') ||
        target.endsWith('.png') ||
        target.endsWith('.webp') ||
        target.endsWith('.gif');
  }
}

/// صفحه چت اختصاصی با دفتر نماینده (SCR_02)
class RepresentativeOfficeChatPage extends StatefulWidget {
  const RepresentativeOfficeChatPage({
    required this.representativeName,
    required this.representativeId,
    this.representativePhotoUrl,
    super.key,
  });

  final String representativeName;
  final int representativeId;
  final String? representativePhotoUrl;

  @override
  State<RepresentativeOfficeChatPage> createState() =>
      _RepresentativeOfficeChatPageState();
}

class _RepresentativeOfficeChatPageState
    extends State<RepresentativeOfficeChatPage> {
  final _repo = OfficeChatRepository();
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  final _imagePicker = ImagePicker();
  final List<ChatDisplayMessage> _messages = [];
  Timer? _pollTimer;
  bool _polling = false;
  bool _loading = true;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
    _loadMessages();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _pollMessages(),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _formatTime(DateTime? dt) {
    final local = dt ?? DateTime.now();
    return PersianDigits.toPersian(
      '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}',
    );
  }

  ChatDisplayMessage _toDisplayMessage(OfficeChatMessage m) {
    final sender = m.senderName.trim();
    return ChatDisplayMessage(
      id: m.id,
      body: m.body,
      fromMe: m.fromMe,
      senderName: m.fromMe
          ? 'شما'
          : (sender.isNotEmpty ? sender : 'دفتر ${widget.representativeName}'),
      officerTitle: m.fromMe
          ? null
          : (sender.isNotEmpty ? sender : 'دفتر ${widget.representativeName}'),
      time: _formatTime(m.createdAt),
      isSeen: m.isSeen,
      attachmentUrl: m.attachmentUrl,
      attachmentName: m.attachmentName,
      attachmentMime: m.attachmentMime,
      attachmentSize: m.attachmentSize,
    );
  }

  Future<void> _loadMessages() async {
    if (widget.representativeId <= 0) {
      setState(() {
        _loading = false;
        _error = 'شناسه نماینده نامعتبر است.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _repo.fetchMessages(widget.representativeId);
      await _repo.markAsRead(widget.representativeId);
      if (!mounted) return;
      setState(() {
        _messages
          ..clear()
          ..addAll(list.map(_toDisplayMessage));
        _loading = false;
      });
      _scrollToEnd();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'بارگذاری گفتگو ناموفق بود.';
        _loading = false;
      });
    }
  }

  Future<void> _pollMessages() async {
    if (!mounted || _loading || _sending || _polling || widget.representativeId <= 0) {
      return;
    }
    _polling = true;
    try {
      final list = await _repo.fetchMessages(widget.representativeId);
      if (!mounted) return;
      final incoming = list.map(_toDisplayMessage).toList();
      final hadCount = _messages.length;
      final hadLastId = _messages.isNotEmpty ? _messages.last.id : '';
      final newLastId = incoming.isNotEmpty ? incoming.last.id : '';
      final changed = incoming.length != hadCount ||
          hadLastId != newLastId ||
          (incoming.isNotEmpty &&
              _messages.isNotEmpty &&
              incoming.last.isSeen != _messages.last.isSeen);
      if (changed) {
        final hasNew = incoming.length > hadCount || hadLastId != newLastId;
        if (hasNew) {
          _repo.markAsRead(widget.representativeId).catchError((_) {});
        }
        setState(() {
          _messages
            ..clear()
            ..addAll(incoming);
        });
        if (hasNew) {
          _scrollToEnd();
        }
      }
    } catch (_) {
      // ignore transient poll errors
    } finally {
      _polling = false;
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending || widget.representativeId <= 0) return;

    setState(() => _sending = true);
    try {
      final sent = await _repo.sendMessage(widget.representativeId, text);
      if (!mounted) return;
      setState(() {
        _messages.add(_toDisplayMessage(sent));
        _controller.clear();
        _sending = false;
      });
      _scrollToEnd();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      _showSnack(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _sending = false);
      _showSnack('ارسال پیام ناموفق بود.');
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _openAttachmentModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'افزودن پیوست',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F2925),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _buildAttachmentOption(
                      title: 'فایل',
                      iconAsset: 'assets/icons/3d_attachment_file.png',
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _pickFileAttachment();
                      },
                    ),
                    const SizedBox(width: 12),
                    _buildAttachmentOption(
                      title: 'دوربین',
                      iconAsset: 'assets/icons/3d_attachment_camera.png',
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _pickImageAttachment(ImageSource.camera);
                      },
                    ),
                    const SizedBox(width: 12),
                    _buildAttachmentOption(
                      title: 'گالری',
                      iconAsset: 'assets/icons/3d_attachment_gallery.png',
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _pickImageAttachment(ImageSource.gallery);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Center(
                  child: Text(
                    'پیش از ارسال، فایل را می‌بینید.',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11.5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAttachmentOption({
    required String title,
    required String iconAsset,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            children: [
              Image.asset(
                iconAsset,
                width: 48,
                height: 48,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(Icons.attach_file_rounded, size: 36, color: Color(0xFF055B53)),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F2925),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickFileAttachment() async {
    try {
      final files = await FilePicker.pickFiles(type: FileType.any);
      if (files.isEmpty || !mounted) return;
      final file = files.first;
      final path = (file.path ?? '').trim();
      if (path.isEmpty) {
        _showSnack('مسیر فایل در دسترس نیست.');
        return;
      }
      await _openPreviewScreen(file.name, 'فایل انتخاب‌شده', path);
    } catch (_) {
      if (mounted) _showSnack('انتخاب فایل ناموفق بود.');
    }
  }

  Future<void> _pickImageAttachment(ImageSource source) async {
    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null || !mounted) return;
      final name = picked.name.isNotEmpty ? picked.name : 'image.jpg';
      await _openPreviewScreen(name, 'تصویر انتخاب‌شده', picked.path);
    } catch (_) {
      if (mounted) _showSnack('انتخاب تصویر ناموفق بود.');
    }
  }

  Future<void> _openPreviewScreen(
    String fileName,
    String pagesCount,
    String filePath,
  ) async {
    final result = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (_) => OfficeAttachmentPreviewPage(
          officeName: 'دفتر ${widget.representativeName}',
          fileName: fileName,
          pagesCount: pagesCount,
          filePath: filePath,
        ),
      ),
    );

    if (result == null || !mounted) return;
    if (result['reselect'] == true) {
      _openAttachmentModal();
      return;
    }

    if (widget.representativeId > 0) {
      final chosenPath = (result['filePath'] as String? ?? filePath).trim();
      final note = (result['note'] as String? ?? '').trim();
      if (chosenPath.isEmpty) {
        _showSnack('فایل انتخاب‌شده معتبر نیست.');
        return;
      }
      setState(() => _sending = true);
      try {
        final sent = await _repo.uploadAttachment(
          widget.representativeId,
          File(chosenPath),
          note: note.isEmpty ? null : note,
        );
        if (!mounted) return;
        setState(() {
          _messages.add(_toDisplayMessage(sent));
          _sending = false;
        });
        _scrollToEnd();
      } on ApiException catch (e) {
        if (!mounted) return;
        setState(() => _sending = false);
        _showSnack(e.message);
      } catch (_) {
        if (!mounted) return;
        setState(() => _sending = false);
        _showSnack('ارسال پیوست ناموفق بود.');
      }
    }
  }

  void _openReviewRequest() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReviewRequestDraftPage(
          officeName: 'دفتر ${widget.representativeName}',
          repId: widget.representativeId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repInitial = widget.representativeName.isNotEmpty
        ? widget.representativeName.characters.first
        : 'م';
    final photoUrl = (widget.representativePhotoUrl ?? '').trim();
    final initialAvatar = Container(
      width: 32,
      height: 32,
      decoration: const BoxDecoration(
        color: Color(0xFFDCF5ED),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        repInitial,
        style: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 15,
          fontWeight: FontWeight.w900,
          color: Color(0xFF055B53),
        ),
      ),
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          automaticallyImplyLeading: false,
          centerTitle: true,
          actions: [
            IconButton(
              icon: const Icon(Icons.arrow_forward_rounded, color: Color(0xFF0F2925)),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (photoUrl.isNotEmpty)
                ClipOval(
                  child: Image.network(
                    photoUrl,
                    width: 32,
                    height: 32,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => initialAvatar,
                  ),
                )
              else
                initialAvatar,
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        'دفتر ${widget.representativeName}',
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F2925),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const VerifiedSeal(size: 14),
                    ],
                  ),
                  const Text(
                    'نمایندهٔ حوزه انتخابیه شما',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 10.5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        body: Column(
          children: [
            // بنر حریم خصوصی
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
              color: const Color(0xFFF1F5F9),
              child: const Center(
                child: Text(
                  'این گفتگو برای عموم نمایش داده نمی‌شود.',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
            ),

            // جریان پیام‌ها
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null && _messages.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                FilledButton(
                                  onPressed: _loadMessages,
                                  child: const Text('تلاش دوباره'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : _messages.isEmpty
                          ? const Center(
                              child: Text(
                                'هنوز پیامی ثبت نشده است. پیام خود را بنویسید.',
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 13,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            )
                          : ListView.builder(
                              controller: _scrollController,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              itemCount: _messages.length,
                              itemBuilder: (context, index) {
                                final msg = _messages[index];
                                return _buildMessageItem(msg);
                              },
                            ),
            ),

            // نوار ورودی چسبان پایینی با دکمه پیوست و میکروفون/ارسال
            _buildStickyInputBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageItem(ChatDisplayMessage msg) {
    if (msg.type == MessageType.actionReview) {
      return _buildActionReviewCard();
    }

    if (msg.type == MessageType.document) {
      return _buildDocumentMessageBubble(msg);
    }

    if (msg.fromMe) {
      return _buildUserTextBubble(msg);
    } else {
      return _buildStaffTextBubble(msg);
    }
  }

  Widget _buildUserTextBubble(ChatDisplayMessage msg) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        decoration: BoxDecoration(
          color: const Color(0xFF055B53),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomRight: Radius.circular(16),
            bottomLeft: Radius.circular(4),
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (msg.hasAttachment) ...[
              _buildAttachmentContent(msg, fromMe: true),
              if (msg.body.trim().isNotEmpty) const SizedBox(height: 8),
            ],
            if (msg.body.trim().isNotEmpty)
              Text(
                msg.body,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  color: Colors.white,
                  height: 1.45,
                ),
              ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  msg.time,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 10,
                    color: Color(0xFFB2DFDB),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  msg.isSeen ? Icons.done_all_rounded : Icons.check_rounded,
                  size: 13,
                  color: const Color(0xFFB2DFDB),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStaffTextBubble(ChatDisplayMessage msg) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.82),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(4),
          ),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x06000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (msg.officerTitle != null)
              Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFEF3C7),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      'ن',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    msg.officerTitle!,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF055B53),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 6),
            if (msg.hasAttachment) ...[
              _buildAttachmentContent(msg, fromMe: false),
              if (msg.body.trim().isNotEmpty) const SizedBox(height: 8),
            ],
            if (msg.body.trim().isNotEmpty)
              Text(
                msg.body,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  color: Color(0xFF0F2925),
                  height: 1.45,
                ),
              ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                msg.time,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 10,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttachmentContent(
    ChatDisplayMessage msg, {
    required bool fromMe,
  }) {
    final url = (msg.attachmentUrl ?? '').trim();
    final name = (msg.attachmentName ?? msg.fileName ?? 'فایل پیوست').trim();
    if (msg.isImageAttachment) {
      return GestureDetector(
        onTap: () => _openImagePreview(url, name),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 220, minWidth: 160),
            child: CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              placeholder: (_, _) => Container(
                height: 140,
                color: Colors.black12,
                alignment: Alignment.center,
                child: const CircularProgressIndicator(strokeWidth: 2),
              ),
              errorWidget: (_, _, _) => Container(
                height: 100,
                color: Colors.black12,
                alignment: Alignment.center,
                child: const Icon(Icons.broken_image_outlined),
              ),
            ),
          ),
        ),
      );
    }

    final sizeLabel = _formatBytes(msg.attachmentSize);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openFileAttachment(url, name),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: fromMe
                ? Colors.white.withValues(alpha: 0.14)
                : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.insert_drive_file_rounded,
                size: 24,
                color: fromMe ? Colors.white : const Color(0xFF055B53),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: fromMe ? Colors.white : const Color(0xFF0F2925),
                      ),
                    ),
                    if (sizeLabel.isNotEmpty)
                      Text(
                        sizeLabel,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 10.5,
                          color: fromMe
                              ? Colors.white.withValues(alpha: 0.8)
                              : const Color(0xFF64748B),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.open_in_new_rounded,
                size: 16,
                color: fromMe
                    ? Colors.white.withValues(alpha: 0.85)
                    : const Color(0xFF055B53),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openFileAttachment(String url, String name) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      try {
        final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (ok) return;
      } catch (_) {}
    }
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) {
      _showSnack('لینک فایل «$name» کپی شد.');
    }
  }

  void _openImagePreview(String url, String title) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog.fullscreen(
        backgroundColor: Colors.black.withValues(alpha: 0.94),
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: CachedNetworkImage(imageUrl: url, fit: BoxFit.contain),
              ),
            ),
            Positioned(
              top: 40,
              right: 16,
              child: IconButton(
                icon: const Icon(Icons.close_rounded, color: Colors.white, size: 28),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatBytes(int? bytes) {
    if (bytes == null || bytes <= 0) return '';
    if (bytes < 1024) return PersianDigits.toPersian('$bytes بایت');
    if (bytes < 1024 * 1024) {
      return PersianDigits.toPersian('${(bytes / 1024).toStringAsFixed(0)} کیلوبایت');
    }
    return PersianDigits.toPersian('${(bytes / (1024 * 1024)).toStringAsFixed(1)} مگابایت');
  }

  Widget _buildDocumentMessageBubble(ChatDisplayMessage msg) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.78),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFE6F4F1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFA3DEC9)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Image.asset(
                  'assets/icons/ic_pdf_badge.png',
                  width: 32,
                  height: 32,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Icon(Icons.picture_as_pdf, color: Colors.red, size: 28),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        msg.fileName ?? 'توضیح کتابخانه.pdf',
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F2925),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        msg.pagesCount ?? '۲ صفحه PDF',
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 10.5,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (msg.body.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                msg.body,
                style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, color: Color(0xFF334155)),
              ),
            ],
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                msg.time,
                style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 10, color: Color(0xFF055B53)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionReviewCard() {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEAFBF5),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFA3DEC9), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.assignment_outlined, size: 18, color: Color(0xFF055B53)),
              SizedBox(width: 6),
              Text(
                'پیگیری این موضوع',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF055B53),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'متن و پیوست را پیش از ثبت مرور کنید.',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              color: Color(0xFF475569),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: FilledButton.icon(
              onPressed: _openReviewRequest,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF055B53),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.arrow_back_rounded, size: 16),
              label: const Text(
                'مرور درخواست',
                style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStickyInputBar() {
    final hasText = _controller.text.trim().isNotEmpty;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
      child: Row(
        children: [
          // دکمه پیوست
          InkWell(
            onTap: _openAttachmentModal,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Icon(Icons.attach_file_rounded, size: 20, color: Color(0xFF055B53)),
            ),
          ),
          const SizedBox(width: 8),

          // فیلد ورودی متن
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: TextField(
                controller: _controller,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  color: Color(0xFF0F2925),
                ),
                decoration: const InputDecoration(
                  hintText: 'پیام خود را بنویسید...',
                  hintStyle: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    color: Color(0xFF94A3B8),
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // دکمه ارسال
          InkWell(
            onTap: hasText && !_sending ? _sendMessage : null,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: hasText && !_sending
                    ? const Color(0xFF055B53)
                    : const Color(0xFFCBD5E1),
                shape: BoxShape.circle,
              ),
              child: _sending
                  ? const Padding(
                      padding: EdgeInsets.all(11),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(
                      Icons.send_rounded,
                      size: 20,
                      color: Colors.white,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
