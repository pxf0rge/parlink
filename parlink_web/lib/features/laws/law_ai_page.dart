import 'package:flutter/material.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/features/laws/law_chat_api.dart';
import 'package:parlink_web/features/laws/law_chat_models.dart';
import 'package:parlink_web/features/laws/laws_page.dart';

/// «قوانین و هوش مصنوعی» — چت‌بات متصل به بانک قوانین پارلینک.
class LawAiPage extends StatefulWidget {
  const LawAiPage({super.key});

  @override
  State<LawAiPage> createState() => _LawAiPageState();
}

class _ChatMessage {
  _ChatMessage.user(this.text)
      : role = 'user',
        sources = const [],
        aiAvailable = true;

  _ChatMessage.bot(this.text, {required this.sources, required this.aiAvailable})
      : role = 'bot';

  final String role;
  final String text;
  final List<LawChatSource> sources;
  final bool aiAvailable;
}

const _suggestions = [
  'جدیدترین قوانین مصوب مجلس کدام‌اند؟',
  'قانون ساماندهی صنعت خودرو چه می‌گوید؟',
  'قوانین حوزه مسکن و اجاره',
  'سرگذشت قانون حمایت از خانواده و جوانی جمعیت',
  'قوانین مربوط به یارانه و حمایت معیشتی',
];

class _LawAiPageState extends State<LawAiPage> {
  final _messages = <_ChatMessage>[];
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _loading = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _input.text).trim();
    if (text.isEmpty || _loading) return;
    _input.clear();
    setState(() {
      _messages.add(_ChatMessage.user(text));
      _loading = true;
    });
    _scrollToBottom();

    final history = _messages
        .take(_messages.length - 1)
        .where((m) => m.text.trim().isNotEmpty)
        .map((m) => LawChatTurn(
              role: m.role == 'user' ? 'user' : 'assistant',
              content: m.text,
            ))
        .toList(growable: false);

    final result = await LawChatApi.chat(text, history);
    if (!mounted) return;

    if (result != null) {
      setState(() {
        _loading = false;
        _messages.add(_ChatMessage.bot(
          _plainText(result.answer),
          sources: result.sources,
          aiAvailable: result.aiAvailable,
        ));
      });
    } else {
      setState(() {
        _loading = false;
        _messages.add(_ChatMessage.bot(
          'در حال حاضر ارتباط با بانک قوانین برقرار نشد. لطفاً دوباره تلاش کنید.',
          sources: const [],
          aiAvailable: false,
        ));
      });
    }
    _scrollToBottom();
  }

  String _plainText(String text) {
    var out = text.replaceAll(RegExp(r'\*\*'), '');
    out = out.replaceAll(RegExp(r'#{1,6}\s*'), '');
    out = out.replaceAll('`', '');
    return out.trim();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    });
  }

  void _clearChat() {
    setState(() {
      _messages.clear();
      _loading = false;
    });
  }

  void _openLaw(LawChatSource source) {
    if (source.id <= 0) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LawDetailPage(law: {
          'id': source.id,
          'title': source.title,
          'subject': source.subject,
          'status': source.status,
          'approvalDateJalali': source.approvalDateLabel,
          'summary': source.summary,
        }),
      ),
    );
  }

  Future<void> _openHistory(LawChatSource source) async {
    if (source.id <= 0) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
    final history = await LawChatApi.lawHistory(source.id);
    if (!mounted) return;
    Navigator.of(context).pop();
    if (history == null || history.timeline.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('سرگذشت قانون در دسترس نیست؛ بعداً تلاش کنید.')),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _HistorySheet(history: history),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        titleSpacing: 0,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: AppColors.brandGradient),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(Icons.smart_toy_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'قوانین و هوش مصنوعی',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
                Text(
                  'دستیار بانک قوانین پارلینک',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          if (_messages.isNotEmpty)
            IconButton(
              tooltip: 'پاک کردن گفتگو',
              onPressed: _clearChat,
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.textMuted),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? _WelcomeView(onAsk: _send)
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                    itemCount: _messages.length + (_loading ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index >= _messages.length) {
                        return const _TypingBubble();
                      }
                      return _MessageBubble(
                        message: _messages[index],
                        onSourceTap: _openLaw,
                        onHistoryTap: _openHistory,
                      );
                    },
                  ),
          ),
          _InputBar(controller: _input, enabled: !_loading, onSend: _send),
        ],
      ),
    );
  }
}

class _WelcomeView extends StatelessWidget {
  const _WelcomeView({required this.onAsk});

  final ValueChanged<String> onAsk;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      children: [
        const SizedBox(height: 8),
        Center(
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: AppColors.brandGradient),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.25),
                  blurRadius: 20,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Icon(Icons.smart_toy_rounded, color: Colors.white, size: 32),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'از بانک قوانین پارلینک بپرسید',
          textAlign: TextAlign.center,
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Text(
          'من به «بانک قوانین پارلینک» متصل‌ام و دربارهٔ قوانین مصوب مجلس، '
          'آیین‌نامه‌ها، اصلاحیه‌ها و سرگذشت هر قانون پاسخ می‌دهم.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                height: 1.7,
              ),
        ),
        const SizedBox(height: 20),
        Text(
          'پرسش‌های پیشنهادی',
          style: Theme.of(context)
              .textTheme
              .titleSmall
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in _suggestions)
              ActionChip(
                onPressed: () => onAsk(s),
                avatar: const Icon(Icons.arrow_upward_rounded, size: 16, color: AppColors.primary),
                label: Text(s),
                backgroundColor: AppColors.surface,
                side: const BorderSide(color: AppColors.border),
                labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
          ],
        ),
      ],
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.onSourceTap,
    required this.onHistoryTap,
  });

  final _ChatMessage message;
  final ValueChanged<LawChatSource> onSourceTap;
  final ValueChanged<LawChatSource> onHistoryTap;

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == 'user';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              width: 32,
              height: 32,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: AppColors.brandGradient),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.smart_toy_rounded, color: Colors.white, size: 17),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isUser ? CrossAxisAlignment.start : CrossAxisAlignment.end,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: isUser ? AppColors.primary : AppColors.surface,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(16),
                      topRight: const Radius.circular(16),
                      bottomLeft: Radius.circular(isUser ? 16 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : 16),
                    ),
                    border: isUser ? null : Border.all(color: AppColors.border),
                  ),
                  child: SelectableText(
                    message.text,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: isUser ? Colors.white : AppColors.textPrimary,
                          height: 1.7,
                        ),
                  ),
                ),
                if (!isUser && message.sources.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'ارجاع‌ها از بانک قوانین',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                  ),
                  const SizedBox(height: 6),
                  for (final source in message.sources)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Material(
                        color: AppColors.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        child: InkWell(
                          onTap: () => onSourceTap(source),
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Icon(Icons.gavel_rounded,
                                  color: AppColors.primary, size: 20),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    source.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  if (source.subject.isNotEmpty ||
                                      source.approvalDateLabel.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      [
                                        if (source.subject.isNotEmpty) source.subject,
                                        if (source.approvalDateLabel.isNotEmpty)
                                          'تصویب ${source.approvalDateLabel}',
                                      ].join(' · '),
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(color: AppColors.textMuted),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            IconButton(
                              tooltip: 'سرگذشت قانون',
                              onPressed: () => onHistoryTap(source),
                              icon: const Icon(Icons.auto_awesome_rounded,
                                  color: AppColors.moduleIndigo, size: 20),
                            ),
                          ],
                        ),
                          ),
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TypingBubble extends StatefulWidget {
  const _TypingBubble();

  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: AppColors.brandGradient),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.smart_toy_rounded, color: Colors.white, size: 17),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 3; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2.5),
                      child: Opacity(
                        opacity: 0.25 + 0.75 * _dotPhase(i),
                        child: const CircleAvatar(
                          radius: 3.5,
                          backgroundColor: AppColors.primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  double _dotPhase(int index) {
    final t = (_controller.value - index * 0.18) % 1.0;
    return t < 0 ? t + 1 : t;
  }
}

class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.controller,
    required this.enabled,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.divider)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => onSend(),
                  decoration: InputDecoration(
                    hintText: 'سؤال خود را دربارهٔ قوانین بپرسید…',
                    filled: true,
                    fillColor: AppColors.background,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: enabled ? onSend : null,
                icon: const Icon(Icons.send_rounded, size: 20),
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.4),
                  minimumSize: const Size(46, 46),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistorySheet extends StatelessWidget {
  const _HistorySheet({required this.history});

  final LawHistory history;

  IconData _kindIcon(LawTimelineKind kind) => switch (kind) {
        LawTimelineKind.approval => Icons.how_to_vote_rounded,
        LawTimelineKind.announcement => Icons.campaign_rounded,
        LawTimelineKind.amendment => Icons.edit_note_rounded,
        LawTimelineKind.executive => Icons.play_circle_rounded,
        LawTimelineKind.note => Icons.info_rounded,
      };

  Color _kindColor(LawTimelineKind kind) => switch (kind) {
        LawTimelineKind.approval => AppColors.primary,
        LawTimelineKind.announcement => AppColors.secondary,
        LawTimelineKind.amendment => const Color(0xFF9A6A00),
        LawTimelineKind.executive => const Color(0xFF2E7D4F),
        LawTimelineKind.note => AppColors.textMuted,
      };

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.auto_awesome_rounded, color: AppColors.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'سرگذشت قانون — تحلیل هوش مصنوعی',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              history.summary,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.8,
                  ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: ListView.builder(
                itemCount: history.timeline.length,
                itemBuilder: (context, index) {
                  final event = history.timeline[index];
                  final color = _kindColor(event.kind);
                  final isLast = index == history.timeline.length - 1;
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Column(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(_kindIcon(event.kind), color: color, size: 17),
                            ),
                            if (!isLast)
                              Expanded(
                                child: Container(width: 2, color: AppColors.divider),
                              ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        event.title,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    if (event.dateLabel.isNotEmpty)
                                      Text(
                                        event.dateLabel,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelSmall
                                            ?.copyWith(color: AppColors.textMuted),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  event.description,
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: AppColors.textSecondary,
                                        height: 1.7,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
