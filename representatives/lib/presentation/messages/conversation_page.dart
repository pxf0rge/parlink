import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink_representatives/core/widgets/app_cached_image.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/widgets/common.dart';
import 'package:parlink_representatives/core/widgets/parl_avatar.dart';
import 'package:parlink_representatives/domain/models/message.dart';
import 'package:parlink_representatives/domain/store/mock_store.dart';
import 'package:url_launcher/url_launcher.dart';

class ConversationPage extends StatefulWidget {
  const ConversationPage({super.key, required this.conversationId});

  final String conversationId;

  @override
  State<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends State<ConversationPage> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _pollTimer;
  bool _polling = false;

  MockStore get store => MockStore.instance;

  @override
  void initState() {
    super.initState();
    // باز کردن گفتگو = خواندن پیام‌ها
    WidgetsBinding.instance.addPostFrameCallback((_) {
      store.markConversationRead(widget.conversationId);
      store.loadConversationMessages(widget.conversationId);
    });
    _pollTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _pollMessages(),
    );
  }

  Future<void> _pollMessages() async {
    if (!mounted || _polling) return;
    _polling = true;
    try {
      await store.loadConversationMessages(widget.conversationId);
      if (mounted) {
        store.markConversationRead(widget.conversationId);
      }
    } catch (_) {
      // ignore transient poll errors
    } finally {
      _polling = false;
    }
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    await store.sendMessage(widget.conversationId, text);
    _controller.clear();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final conversation = store.conversationById(widget.conversationId);
        if (conversation == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('گفتگو')),
            body: const EmptyState(
              icon: Icons.forum_outlined,
              title: 'گفتگو یافت نشد',
              subtitle: 'این گفتگو در داده‌های نمایشی وجود ندارد.',
            ),
          );
        }

        final citizen = conversation.citizen;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            titleSpacing: 0,
            title: Row(
              children: [
                ParlAvatar(
                  initials: citizen.initials,
                  size: 38,
                  tintIndex: 2,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        citizen.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      Text(
                        'شهروند · ${citizen.displayCity}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.textMuted,
                              fontSize: 11,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child: conversation.messages.isEmpty
                    ? const EmptyState(
                        icon: Icons.chat_bubble_outline_rounded,
                        title: 'شروع گفتگو',
                        subtitle: 'اولین پیام را برای شهروند ارسال کنید.',
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        itemCount: conversation.messages.length,
                        itemBuilder: (context, index) {
                          final message = conversation.messages[index];
                          return _MessageBubble(message: message);
                        },
                      ),
              ),
              _Composer(
                controller: _controller,
                onSend: _send,
                onAttach: () => showToast(
                  context,
                  'ارسال پیوست در نسخه نمایشی غیرفعال است.',
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final fromRep = message.fromRep;

    return Align(
      alignment: fromRep ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        decoration: BoxDecoration(
          color: fromRep ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(fromRep ? 18 : 5),
            bottomRight: Radius.circular(fromRep ? 5 : 18),
          ),
          border: fromRep
              ? null
              : Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.hasAttachment) ...[
              if (message.isImageAttachment)
                GestureDetector(
                  onTap: () => _openImageFullscreen(
                    context,
                    message.attachmentUrl!.trim(),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: ConstrainedBox(
                      constraints:
                          const BoxConstraints(maxHeight: 220, minWidth: 160),
                      child: AppCachedNetworkImage(
                        imageUrl: message.attachmentUrl!.trim(),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                )
              else
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => _openFileUrl(
                      context,
                      message.attachmentUrl!.trim(),
                      message.attachmentName ?? 'فایل پیوست',
                    ),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: fromRep
                            ? Colors.white.withValues(alpha: 0.14)
                            : AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.insert_drive_file_rounded,
                            size: 20,
                            color: fromRep ? Colors.white : AppColors.primary,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              message.attachmentName ?? 'فایل پیوست',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: fromRep
                                    ? Colors.white
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            Icons.open_in_new_rounded,
                            size: 16,
                            color: fromRep
                                ? Colors.white.withValues(alpha: 0.85)
                                : AppColors.primary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (message.text.trim().isNotEmpty) const SizedBox(height: 6),
            ],
            if (message.text.trim().isNotEmpty)
              Text(
                message.text,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: fromRep ? Colors.white : AppColors.textPrimary,
                      height: 1.65,
                    ),
              ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment:
                  fromRep ? MainAxisAlignment.end : MainAxisAlignment.start,
              children: [
                Text(
                  message.timeLabel,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: fromRep
                            ? Colors.white.withValues(alpha: 0.75)
                            : AppColors.textMuted,
                        fontSize: 9.5,
                      ),
                ),
                if (fromRep) ...[
                  const SizedBox(width: 4),
                  Icon(
                    message.isSeen
                        ? Icons.done_all_rounded
                        : Icons.check_rounded,
                    size: 14,
                    color: message.isSeen
                        ? const Color(0xFF90CAF9)
                        : Colors.white.withValues(alpha: 0.65),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openFileUrl(
    BuildContext context,
    String url,
    String name,
  ) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      try {
        final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (ok) return;
      } catch (_) {}
    }
    await Clipboard.setData(ClipboardData(text: url));
    if (context.mounted) {
      showToast(context, 'لینک فایل «$name» کپی شد.');
    }
  }

  void _openImageFullscreen(BuildContext context, String url) {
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
                child: AppCachedNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Positioned(
              top: 40,
              right: 16,
              child: IconButton(
                icon: const Icon(Icons.close_rounded,
                    color: Colors.white, size: 28),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.onSend,
    required this.onAttach,
  });

  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback onAttach;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onAttach,
                customBorder: const CircleBorder(),
                child: Ink(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.background,
                  ),
                  child: const Icon(
                    Icons.attach_file_rounded,
                    size: 21,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                decoration: InputDecoration(
                  hintText: 'پیام خود را بنویسید…',
                  filled: true,
                  fillColor: AppColors.background,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: AppColors.primary,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onSend,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: 42,
                  height: 42,
                  child: ListenableBuilder(
                    listenable: controller,
                    builder: (context, _) {
                      final empty = controller.text.trim().isEmpty;
                      return Icon(
                        Icons.send_rounded,
                        size: 20,
                        color: empty
                            ? Colors.white.withValues(alpha: 0.5)
                            : Colors.white,
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
