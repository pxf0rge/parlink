import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/api/law_chat_api.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/widgets/common.dart';
import 'package:parlink_representatives_web/domain/models/law_explorer.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';

/// «قوانین و هوش مصنوعی» — چت‌بات بانک قوانین پارلینک.
///
/// کاربر سؤالش را دربارهٔ قوانین می‌پرسد؛ بک‌اند بانک قوانین (همان ۲۹۰+ قانون
/// نسخهٔ شهروندان) را جست‌وجو می‌کند و با هوش مصنوعی پاسخ می‌دهد. قوانین
/// ارجاع‌داده‌شده زیر پاسخ، قابل باز کردن با جزئیات کامل‌اند.
class LawExplorerPage extends StatefulWidget {
  const LawExplorerPage({super.key});

  @override
  State<LawExplorerPage> createState() => _LawExplorerPageState();
}

class _ChatMessage {
  _ChatMessage.user(this.text)
      : role = 'user',
        sources = const [],
        aiAvailable = true;

  _ChatMessage.bot(this.text, {required this.sources, required this.aiAvailable})
      : role = 'bot';

  final String role; // 'user' | 'bot'
  final String text;
  final List<LawChatSource> sources;
  final bool aiAvailable;
}

const _suggestions = [
  'جدیدترین قوانین مصوب مجلس کدام‌اند؟',
  'قانون ساماندهی صنعت خودرو چه می‌گوید؟',
  'قوانین حوزه مسکن و اجاره',
  'اصلاحات قانون بودجه سال ۱۴۰۵',
  'قوانین حمایت از خانواده و جوانی جمعیت',
];

class _LawExplorerPageState extends State<LawExplorerPage> {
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
      // سرور در دسترس نیست — پاسخ از بانک قوانین نمایشی.
      final fallback = _localFallback(text);
      setState(() {
        _loading = false;
        _messages.add(_ChatMessage.bot(
          fallback.answer,
          sources: fallback.sources,
          aiAvailable: false,
        ));
      });
    }
    _scrollToBottom();
  }

  ({String answer, List<LawChatSource> sources}) _localFallback(String text) {
    final found = MockStore.instance.searchLaws(text);
    if (found.isEmpty) {
      return (
        answer: 'در بانک قوانین پارلینک قانون مرتبطی با «$text» پیدا نشد.\n'
            'لطفاً موضوع را دقیق‌تر بپرسید یا از واژه‌های دیگری استفاده کنید.',
        sources: const <LawChatSource>[],
      );
    }
    final lines = [
      'قوانین مرتبط با «$text» در بانک قوانین پارلینک:',
      ...found.take(4).map((law) => '\n• ${law.title}'
          '${law.approvalDateLabel.isEmpty ? '' : ' — تصویب ${law.approvalDateLabel}'}'),
      '\n(سرور در دسترس نیست؛ این پاسخ از دادهٔ نمایشی است.)',
    ];
    return (
      answer: lines.join(),
      sources: found
          .take(4)
          .map((law) => LawChatSource(
                id: int.tryParse(law.id.replaceAll(RegExp(r'\D'), '')) ?? 0,
                title: law.title,
                subject: law.subject,
                status: law.status,
                approvalDateLabel: law.approvalDateLabel,
                summary: law.summary,
                isRewritten: false,
                sourceUrl: law.sourceUrl,
              ))
          .toList(growable: false),
    );
  }

  /// حذف نشانه‌های مارک‌داون ساده تا پاسخ خواناتر شود.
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
                        onSourceTap: (source) =>
                            _openLaw(context, source),
                      );
                    },
                  ),
          ),
          _InputBar(controller: _input, enabled: !_loading, onSend: _send),
        ],
      ),
    );
  }

  void _openLaw(BuildContext context, LawChatSource source) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => _LawDetailPage(source: source)),
    );
  }
}

// ---------------------------------------------------------------------------
// ویجت‌های گفتگو
// ---------------------------------------------------------------------------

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
          'آیین‌نامه‌ها و اصلاحیه‌ها پاسخ می‌دهم. سؤال خود را بنویسید یا از '
          'پرسش‌های پیشنهادی استفاده کنید.',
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
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              ),
          ],
        ),
      ],
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.onSourceTap});

  final _ChatMessage message;
  final ValueChanged<LawChatSource> onSourceTap;

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == 'user';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        // در چیدمان RTL: پیام خود کاربر سمت راست، پاسخ دستیار سمت چپ.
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
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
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
                        child: _SourceCard(
                          source: source,
                          onTap: () => onSourceTap(source),
                        ),
                      ),
                  ],
                  if (!isUser && !message.aiAvailable)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'پاسخ آفلاین — از دادهٔ نمایشی',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.textMuted,
                              fontSize: 10,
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
}

class _SourceCard extends StatelessWidget {
  const _SourceCard({required this.source, required this.onTap});

  final LawChatSource source;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GroupCard(
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(Icons.gavel_rounded, color: AppColors.primary, size: 20),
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
                if (source.subject.isNotEmpty || source.approvalDateLabel.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    [
                      if (source.subject.isNotEmpty) source.subject,
                      if (source.approvalDateLabel.isNotEmpty)
                        'تصویب ${source.approvalDateLabel}',
                    ].join(' · '),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                  ),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_left_rounded, color: AppColors.textMuted, size: 20),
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
  const _InputBar({required this.controller, required this.enabled, required this.onSend});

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

// ---------------------------------------------------------------------------
// جزئیات قانون (دادهٔ واقعی بک‌اند + سرگذشت هوش مصنوعی)
// ---------------------------------------------------------------------------

class _LawDetailPage extends StatefulWidget {
  const _LawDetailPage({required this.source});

  final LawChatSource source;

  @override
  State<_LawDetailPage> createState() => _LawDetailPageState();
}

class _LawDetailPageState extends State<_LawDetailPage> {
  Map<String, dynamic>? _law;
  bool _loading = true;
  bool _analyzing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final detail = await LawChatApi.lawDetail(widget.source.id);
    if (!mounted) return;
    setState(() {
      _law = detail;
      _loading = false;
    });
  }

  Future<void> _analyze() async {
    setState(() => _analyzing = true);
    final history = await _resolveHistory();
    if (!mounted) return;
    setState(() => _analyzing = false);

    if (history == null) {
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

  Future<LawHistory?> _resolveHistory() async {
    LawHistory? history;
    try {
      history = await LawChatApi.lawHistory(widget.source.id);
      if (history == null || history.timeline.isEmpty) {
        // fallback نمایشی وقتی بک‌اند در دسترس نیست.
        history = _demoHistory();
      }
    } on Object {
      history = _demoHistory();
    }
    return history;
  }

  LawHistory? _demoHistory() {
    try {
      return MockStore.instance.lawHistory('law-${widget.source.id}');
    } on Object {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        title: const Text('جزئیات قانون'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _LawDetailBody(
              source: widget.source,
              law: _law,
              analyzing: _analyzing,
              onAnalyze: _analyze,
            ),
    );
  }
}

class _LawDetailBody extends StatelessWidget {
  const _LawDetailBody({
    required this.source,
    required this.law,
    required this.analyzing,
    required this.onAnalyze,
  });

  final LawChatSource source;
  final Map<String, dynamic>? law;
  final bool analyzing;
  final VoidCallback onAnalyze;

  String get _title => (law?['title'] as String?)?.isNotEmpty == true
      ? (law?['title'] as String)
      : source.title;

  String get _subject => (law?['subject'] as String?) ?? source.subject;

  String get _status => (law?['status'] as String?) ?? source.status;

  String get _date =>
      (law?['approvalDateJalali'] as String?) ?? source.approvalDateLabel;

  String get _summary {
    final fromLaw = (law?['summary'] as String?) ?? '';
    return fromLaw.isNotEmpty ? fromLaw : source.summary;
  }

  @override
  Widget build(BuildContext context) {
    final bodyText = (law?['bodyText'] as String?) ?? '';
    final bodyTextRaw = (law?['bodyTextRaw'] as String?) ?? '';
    final announcementNumber = (law?['announcementNumber'] as String?) ?? '';
    final gazetteNumber = (law?['gazetteNumber'] as String?) ?? '';
    final sourceUrl = (law?['sourceUrl'] as String?) ?? source.sourceUrl;
    final offline = law == null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        InfoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _title,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (_subject.isNotEmpty)
                    _MetaChip(icon: Icons.category_rounded, label: _subject),
                  if (_date.isNotEmpty)
                    _MetaChip(icon: Icons.event_rounded, label: 'تصویب $_date'),
                  if (_status.isNotEmpty)
                    _MetaChip(
                      icon: Icons.verified_rounded,
                      label: _status,
                      color: AppColors.secondary,
                    ),
                ],
              ),
              if (_summary.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  _summary,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.8,
                      ),
                ),
              ],
            ],
          ),
        ),
        if (offline)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'سرور در دسترس نیست؛ اطلاعات نمایشی است.',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
            ),
          ),
        if (bodyText.isNotEmpty) ...[
          const SizedBox(height: 16),
          _BodySection(
            title: 'متن بازنویسی‌شده',
            icon: Icons.auto_awesome_rounded,
            color: AppColors.primary,
            body: bodyText,
          ),
        ],
        if (bodyTextRaw.isNotEmpty && bodyTextRaw != bodyText) ...[
          const SizedBox(height: 16),
          _BodySection(
            title: 'متن رسمی قانون',
            icon: Icons.description_rounded,
            color: AppColors.secondary,
            body: bodyTextRaw,
          ),
        ],
        if (announcementNumber.isNotEmpty || gazetteNumber.isNotEmpty) ...[
          const SizedBox(height: 16),
          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (announcementNumber.isNotEmpty) ...[
                  _MetaRow(label: 'شماره ابلاغ', value: announcementNumber),
                  const SizedBox(height: 6),
                ],
                if (gazetteNumber.isNotEmpty)
                  _MetaRow(label: 'روزنامه رسمی', value: gazetteNumber),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: analyzing ? null : onAnalyze,
          icon: analyzing
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.auto_awesome_rounded, size: 20),
          label: Text(
            analyzing ? 'هوش مصنوعی در حال تحلیل…' : 'سرگذشت این قانون با هوش مصنوعی',
          ),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            minimumSize: const Size.fromHeight(50),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            'مسیر تصویب، ابلاغ، اصلاحیه‌ها و اجرا — در یک خط زمانی',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.textMuted,
                ),
          ),
        ),
        if (sourceUrl.isNotEmpty) ...[
          const SizedBox(height: 12),
          Center(
            child: InkWell(
              onTap: () {
                // در دمو وب آدرس را باز نمی‌کنیم؛ فقط نمایش می‌دهیم.
              },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Text(
                  sourceUrl,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.primary,
                      ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label, this.color = AppColors.primary});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label: ',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: AppColors.textMuted,
              ),
        ),
        Expanded(
          child: Text(
            value,
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _BodySection extends StatelessWidget {
  const _BodySection({
    required this.title,
    required this.icon,
    required this.color,
    required this.body,
  });

  final String title;
  final IconData icon;
  final Color color;
  final String body;

  @override
  Widget build(BuildContext context) {
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(
                title,
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SelectableText(
            body,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.9,
                ),
          ),
        ],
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
            Center(
              child: Text(
                'سرگذشت از بانک قوانین پارلینک · تحلیل هوش مصنوعی',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textMuted,
                      fontSize: 11,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}