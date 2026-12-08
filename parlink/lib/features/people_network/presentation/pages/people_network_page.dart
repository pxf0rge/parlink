import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/core/widgets/app_cached_image.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/features/community/presentation/pages/community_suggestions_page.dart';
import 'package:parlink/features/people_network/data/people_network_repository.dart';
import 'package:parlink/features/people_network/domain/network_models.dart';
import 'package:parlink/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:parlink/features/suggestions/presentation/pages/create_suggestion_page.dart';

enum _FeedFilter { all, chat, polls, suggestions, images }

/// گفتگوی استانی شهروندان — شبکه افراد.
class PeopleNetworkPage extends StatefulWidget {
  const PeopleNetworkPage({super.key});

  @override
  State<PeopleNetworkPage> createState() => _PeopleNetworkPageState();
}

class _PeopleNetworkPageState extends State<PeopleNetworkPage>
    with SingleTickerProviderStateMixin {
  final _repo = PeopleNetworkRepository();
  final _textController = TextEditingController();
  final _searchController = TextEditingController();
  final _scroll = ScrollController();
  final _picker = ImagePicker();

  NetworkRoom? _room;
  final List<NetworkMessage> _messages = [];
  NetworkMessage? _replyTo;
  bool _loading = true;
  bool _loadingMore = false;
  bool _sending = false;
  bool _hasMore = true;
  String? _error;
  Timer? _pollTimer;

  _FeedFilter _filter = _FeedFilter.all;
  bool _searchOpen = false;
  String _searchQuery = '';
  bool _scrolledAway = false;
  int _pendingNew = 0;
  bool _tipVisible = true;

  late final AnimationController _pulse;

  static const _starters = [
    'سلام هم‌استانی‌ها، امروز چه خبر؟',
    'برای محله‌مون چه پیشنهادی دارید؟',
    'یک مشکل عمومی که باید پیگیری شود…',
  ];

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
    _scroll.addListener(_onScroll);
    _bootstrap();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _pulse.dispose();
    _textController.dispose();
    _searchController.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    final away = _scroll.position.pixels > 180;
    if (away != _scrolledAway) {
      setState(() => _scrolledAway = away);
    }
    if (!_hasMore || _loadingMore || _loading) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 200) {
      _loadOlder();
    }
  }

  Future<void> _bootstrap() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final room = await _repo.fetchRoom();
      final messages = await _repo.fetchMessages(limit: 40);
      if (!mounted) return;
      setState(() {
        _room = room;
        _messages
          ..clear()
          ..addAll(messages.reversed);
        _hasMore = messages.length >= 40;
        _loading = false;
        _pendingNew = 0;
      });
      _startPolling();
      WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToBottom());
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } on Object catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'بارگذاری شبکه افراد ناموفق بود.';
        _loading = false;
      });
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) => _pollNew());
  }

  Future<void> _pollNew() async {
    if (_loading || _sending || _messages.isEmpty) return;
    try {
      final newestId = _messages.first.id;
      final fresh = await _repo.fetchMessages(afterId: newestId, limit: 30);
      if (!mounted || fresh.isEmpty) return;
      var added = 0;
      setState(() {
        for (final msg in fresh) {
          if (_messages.every((m) => m.id != msg.id)) {
            _messages.insert(0, msg);
            added++;
          }
        }
        if (_scrolledAway && added > 0) {
          _pendingNew += added;
        }
      });
    } on Object catch (_) {}
  }

  Future<void> _loadOlder() async {
    if (_messages.isEmpty) return;
    setState(() => _loadingMore = true);
    try {
      final oldestId = _messages.last.id;
      final older = await _repo.fetchMessages(beforeId: oldestId, limit: 30);
      if (!mounted) return;
      setState(() {
        _messages.addAll(older.reversed);
        _hasMore = older.length >= 30;
        _loadingMore = false;
      });
    } on Object catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  void _jumpToBottom({bool animate = false}) {
    if (!_scroll.hasClients) return;
    if (animate) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scroll.jumpTo(0);
    }
    setState(() {
      _pendingNew = 0;
      _scrolledAway = false;
    });
  }

  List<NetworkMessage> get _filtered {
    Iterable<NetworkMessage> list = _messages;
    switch (_filter) {
      case _FeedFilter.all:
        break;
      case _FeedFilter.chat:
        list = list.where((m) => m.type == 'text');
        break;
      case _FeedFilter.polls:
        list = list.where((m) => m.type == 'poll');
        break;
      case _FeedFilter.suggestions:
        list = list.where((m) => m.type == 'suggestion');
        break;
      case _FeedFilter.images:
        list = list.where((m) => m.type == 'image');
        break;
    }
    final q = _searchQuery.trim();
    if (q.isNotEmpty) {
      list = list.where((m) {
        final hay = [
          m.body ?? '',
          m.author.displayName,
          m.author.cityName ?? '',
          m.poll?.question ?? '',
          m.suggestion?.title ?? '',
          m.suggestion?.description ?? '',
        ].join(' ').toLowerCase();
        return hay.contains(q.toLowerCase());
      });
    }
    return list.toList();
  }

  int get _pollCount => _messages.where((m) => m.type == 'poll').length;
  int get _suggestionCount =>
      _messages.where((m) => m.type == 'suggestion').length;

  Future<void> _sendText() async {
    final text = _textController.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final msg = await _repo.sendText(
        body: text,
        replyToId: _replyTo?.id,
      );
      if (!mounted) return;
      _textController.clear();
      setState(() {
        _messages.insert(0, msg);
        _replyTo = null;
        _sending = false;
        _filter = _FeedFilter.all;
      });
      _jumpToBottom();
    } on ApiException catch (error) {
      _showError(error.message);
      if (mounted) setState(() => _sending = false);
    } on Object catch (_) {
      _showError('ارسال پیام ناموفق بود.');
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _pickAndSendImage() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (file == null || !mounted) return;

    final fileBytes = await file.readAsBytes();
    if (!mounted) return;

    final caption = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _ImageCaptionSheet(previewBytes: fileBytes),
    );
    if (caption == null || !mounted) return;

    setState(() => _sending = true);
    try {
      final msg = await _repo.sendImage(
        bytes: fileBytes,
        filename: file.name,
        replyToId: _replyTo?.id,
        caption: caption.trim().isEmpty ? null : caption.trim(),
      );
      if (!mounted) return;
      setState(() {
        _messages.insert(0, msg);
        _replyTo = null;
        _sending = false;
        _filter = _FeedFilter.all;
      });
      _jumpToBottom();
    } on ApiException catch (error) {
      _showError(error.message);
      if (mounted) setState(() => _sending = false);
    } on Object catch (_) {
      _showError('ارسال تصویر ناموفق بود.');
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _createPoll() async {
    final result =
        await showModalBottomSheet<({String question, List<String> options})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _PollComposerSheet(),
    );
    if (result == null) return;
    setState(() => _sending = true);
    try {
      final msg = await _repo.sendPoll(
        question: result.question,
        options: result.options,
        replyToId: _replyTo?.id,
      );
      if (!mounted) return;
      setState(() {
        _messages.insert(0, msg);
        _replyTo = null;
        _sending = false;
        _filter = _FeedFilter.all;
      });
      _jumpToBottom();
    } on ApiException catch (error) {
      _showError(error.message);
      if (mounted) setState(() => _sending = false);
    } on Object catch (_) {
      _showError('ایجاد نظرسنجی ناموفق بود.');
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _react(NetworkMessage message, String value) async {
    final next = message.myReaction == value ? null : value;
    try {
      final updated = await _repo.react(messageId: message.id, value: next);
      _replaceMessage(updated);
    } on ApiException catch (error) {
      _showError(error.message);
    }
  }

  Future<void> _vote(NetworkMessage message, int optionId) async {
    final poll = message.poll;
    if (poll == null) return;
    try {
      final updated = await _repo.votePoll(pollId: poll.id, optionId: optionId);
      _replaceMessage(updated);
    } on ApiException catch (error) {
      _showError(error.message);
    }
  }

  void _replaceMessage(NetworkMessage updated) {
    final index = _messages.indexWhere((m) => m.id == updated.id);
    if (index < 0) return;
    setState(() => _messages[index] = updated);
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _messageActions(NetworkMessage message) async {
    final hasText = (message.body ?? '').trim().isNotEmpty;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.reply_rounded, color: AppColors.primary),
                title: const Text('پاسخ'),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _replyTo = message);
                },
              ),
              if (hasText)
                ListTile(
                  leading: const Icon(Icons.copy_rounded),
                  title: const Text('کپی متن'),
                  onTap: () async {
                    await Clipboard.setData(
                      ClipboardData(text: message.body!.trim()),
                    );
                    if (!ctx.mounted) return;
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('متن کپی شد.'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
              ListTile(
                leading: const Icon(Icons.thumb_up_alt_outlined),
                title: const Text('پسندیدن'),
                onTap: () {
                  Navigator.pop(ctx);
                  _react(message, 'like');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _useStarter(String text) {
    _textController.text = text;
    _textController.selection = TextSelection.fromPosition(
      TextPosition(offset: text.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = _filtered;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(_searchOpen ? 112 : 64),
        child: _NetworkAppBar(
          room: _room,
          pulse: _pulse,
          searchOpen: _searchOpen,
          searchController: _searchController,
          onToggleSearch: () {
            setState(() {
              _searchOpen = !_searchOpen;
              if (!_searchOpen) {
                _searchQuery = '';
                _searchController.clear();
              }
            });
          },
          onSearchChanged: (v) => setState(() => _searchQuery = v),
          onOpenSuggestions: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const CommunitySuggestionsPage(),
              ),
            );
          },
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : _error != null
              ? _ErrorBody(
                  message: _error!,
                  needsProfile: _error!.contains('استان') ||
                      _error!.contains('شهر') ||
                      _error!.contains('پروفایل'),
                  onRetry: _bootstrap,
                  onEditProfile: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const EditProfilePage(),
                      ),
                    );
                    await _bootstrap();
                  },
                )
              : Column(
                  children: [
                    _RoomPulseBar(
                      province: _room?.provinceName ?? '',
                      messageCount: _messages.length,
                      pollCount: _pollCount,
                      suggestionCount: _suggestionCount,
                      pulse: _pulse,
                    ),
                    _FilterStrip(
                      filter: _filter,
                      onChanged: (f) => setState(() => _filter = f),
                      counts: {
                        _FeedFilter.all: _messages.length,
                        _FeedFilter.chat:
                            _messages.where((m) => m.type == 'text').length,
                        _FeedFilter.polls: _pollCount,
                        _FeedFilter.suggestions: _suggestionCount,
                        _FeedFilter.images:
                            _messages.where((m) => m.type == 'image').length,
                      },
                    ),
                    if (_tipVisible)
                      _WelcomeTip(
                        onDismiss: () => setState(() => _tipVisible = false),
                        onCreateSuggestion: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const CreateSuggestionPage(),
                            ),
                          );
                        },
                      ),
                    Expanded(
                      child: Stack(
                        children: [
                          const Positioned.fill(child: _ChatBackdrop()),
                          if (visible.isEmpty)
                            _EmptyChatHint(
                              filtered: _messages.isNotEmpty,
                              onStarter: _useStarter,
                              starters: _starters,
                            )
                          else
                            ListView.builder(
                              controller: _scroll,
                              reverse: true,
                              padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
                              itemCount:
                                  visible.length + (_loadingMore ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (index >= visible.length) {
                                  return const Padding(
                                    padding: EdgeInsets.all(16),
                                    child: Center(
                                      child: SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    ),
                                  );
                                }
                                final message = visible[index];
                                final newer =
                                    index > 0 ? visible[index - 1] : null;
                                final showAvatar = !message.isMine &&
                                    (newer == null ||
                                        newer.author.id != message.author.id);
                                final showDate = newer == null ||
                                    !_sameDay(
                                      message.createdAt,
                                      newer.createdAt,
                                    );

                                return Column(
                                  children: [
                                    if (showDate)
                                      _DateChip(date: message.createdAt),
                                    _MessageBubble(
                                      message: message,
                                      showAvatar: showAvatar,
                                      onReply: () =>
                                          setState(() => _replyTo = message),
                                      onLike: () => _react(message, 'like'),
                                      onDislike: () =>
                                          _react(message, 'dislike'),
                                      onVote: (optionId) =>
                                          _vote(message, optionId),
                                      onLongPress: () =>
                                          _messageActions(message),
                                      onOpenSuggestion: () {
                                        Navigator.of(context).push(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                const CommunitySuggestionsPage(),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                );
                              },
                            ),
                          if (_pendingNew > 0 && _scrolledAway)
                            Positioned(
                              bottom: 16,
                              left: 0,
                              right: 0,
                              child: Center(
                                child: _JumpLatestChip(
                                  count: _pendingNew,
                                  onTap: () => _jumpToBottom(animate: true),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: _replyTo == null
                          ? const SizedBox.shrink()
                          : _ReplyBanner(
                              key: ValueKey(_replyTo!.id),
                              message: _replyTo!,
                              onClear: () => setState(() => _replyTo = null),
                            ),
                    ),
                    _Composer(
                      controller: _textController,
                      sending: _sending,
                      onSend: _sendText,
                      onImage: _pickAndSendImage,
                      onPoll: _createPoll,
                    ),
                  ],
                ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) {
    final x = a.toLocal();
    final y = b.toLocal();
    return x.year == y.year && x.month == y.month && x.day == y.day;
  }
}

class _NetworkAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _NetworkAppBar({
    required this.room,
    required this.pulse,
    required this.searchOpen,
    required this.searchController,
    required this.onToggleSearch,
    required this.onSearchChanged,
    required this.onOpenSuggestions,
  });

  final NetworkRoom? room;
  final AnimationController pulse;
  final bool searchOpen;
  final TextEditingController searchController;
  final VoidCallback onToggleSearch;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onOpenSuggestions;

  @override
  Size get preferredSize => Size.fromHeight(searchOpen ? 112 : 64);

  @override
  Widget build(BuildContext context) {
    final province = room?.provinceName ?? '';
    return AppBar(
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.transparent,
      foregroundColor: AppColors.textPrimary,
      titleSpacing: 0,
      title: Column(
        children: [
          Row(
            children: [
              const AccentIconBox(
                icon: ParlinkIcons.people,
                color: AppColors.moduleGreen,
                size: 42,
                iconSize: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'شبکه افراد',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryDark,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        FadeTransition(
                          opacity: Tween(begin: 0.35, end: 1.0).animate(pulse),
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.moduleGreen,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            province.isEmpty
                                ? 'گفتگوی زنده شهروندان'
                                : 'زنده · استان $province',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(color: AppColors.textMuted),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onToggleSearch,
                tooltip: 'جستجو',
                icon: Icon(
                  searchOpen ? Icons.close_rounded : Icons.search_rounded,
                  color: AppColors.primaryDark,
                ),
              ),
              IconButton(
                onPressed: onOpenSuggestions,
                tooltip: 'پیشنهادهای مردمی',
                icon: const Icon(
                  ParlinkIcons.lamp,
                  color: AppColors.moduleOrange,
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
          if (searchOpen)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
              child: TextField(
                controller: searchController,
                autofocus: true,
                onChanged: onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'جستجو در پیام‌ها، نام یا شهر…',
                  filled: true,
                  fillColor: AppColors.surface,
                  prefixIcon: const Icon(Icons.search_rounded, size: 20),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RoomPulseBar extends StatelessWidget {
  const _RoomPulseBar({
    required this.province,
    required this.messageCount,
    required this.pollCount,
    required this.suggestionCount,
    required this.pulse,
  });

  final String province;
  final int messageCount;
  final int pollCount;
  final int suggestionCount;
  final AnimationController pulse;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.moduleGreen.withValues(alpha: 0.12),
            AppColors.secondary.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.moduleGreen.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          ScaleTransition(
            scale: Tween(begin: 0.92, end: 1.08).animate(
              CurvedAnimation(parent: pulse, curve: Curves.easeInOut),
            ),
            child: const Icon(
              Icons.forum_rounded,
              size: 20,
              color: AppColors.moduleGreen,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              province.isEmpty
                  ? 'اتاق گفتگوی استانی شما'
                  : 'اتاق $province — صدای شهروندان',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
                color: AppColors.primaryDark,
              ),
            ),
          ),
          _MiniStat(label: 'پیام', value: messageCount),
          const SizedBox(width: 6),
          _MiniStat(label: 'نظرسنجی', value: pollCount),
          const SizedBox(width: 6),
          _MiniStat(label: 'پیشنهاد', value: suggestionCount),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        '${toPersianNumber(value)} $label',
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _FilterStrip extends StatelessWidget {
  const _FilterStrip({
    required this.filter,
    required this.onChanged,
    required this.counts,
  });

  final _FeedFilter filter;
  final ValueChanged<_FeedFilter> onChanged;
  final Map<_FeedFilter, int> counts;

  @override
  Widget build(BuildContext context) {
    final items = <(_FeedFilter, String, IconData)>[
      (_FeedFilter.all, 'همه', Icons.all_inclusive_rounded),
      (_FeedFilter.chat, 'گفتگو', Icons.chat_bubble_outline_rounded),
      (_FeedFilter.polls, 'نظرسنجی', Icons.poll_rounded),
      (_FeedFilter.suggestions, 'پیشنهاد', Icons.lightbulb_outline_rounded),
      (_FeedFilter.images, 'تصویر', Icons.image_outlined),
    ];
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final (f, label, icon) = items[i];
          final selected = filter == f;
          final count = counts[f] ?? 0;
          return FilterChip(
            selected: selected,
            showCheckmark: false,
            avatar: Icon(
              icon,
              size: 16,
              color: selected ? Colors.white : AppColors.primaryDark,
            ),
            label: Text(
              count > 0 ? '$label · ${toPersianNumber(count)}' : label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 12,
                color: selected ? Colors.white : AppColors.primaryDark,
              ),
            ),
            selectedColor: AppColors.moduleGreen,
            backgroundColor: AppColors.surface,
            side: BorderSide(
              color: selected
                  ? AppColors.moduleGreen
                  : AppColors.border,
            ),
            onSelected: (_) => onChanged(f),
          );
        },
      ),
    );
  }
}

class _WelcomeTip extends StatelessWidget {
  const _WelcomeTip({
    required this.onDismiss,
    required this.onCreateSuggestion,
  });

  final VoidCallback onDismiss;
  final VoidCallback onCreateSuggestion;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      decoration: BoxDecoration(
        color: AppColors.moduleOrange.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.moduleOrange.withValues(alpha: 0.22),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.tips_and_updates_rounded,
              color: AppColors.moduleOrange, size: 20),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'نظرسنجی بسازید، پیشنهاد ثبت کنید، یا از هم‌استانی‌ها بپرسید.',
              style: TextStyle(fontSize: 12, height: 1.4),
            ),
          ),
          TextButton(
            onPressed: onCreateSuggestion,
            child: const Text(
              'پیشنهاد',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: AppColors.moduleOrange,
                fontSize: 12,
              ),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: const Icon(Icons.close_rounded, size: 18),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _JumpLatestChip extends StatelessWidget {
  const _JumpLatestChip({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 4,
      borderRadius: BorderRadius.circular(99),
      color: AppColors.primaryDark,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.arrow_downward_rounded,
                  color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(
                '${toPersianNumber(count)} پیام جدید',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.88),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            _label(date),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.textMuted,
            ),
          ),
        ),
      ),
    );
  }

  String _label(DateTime dt) {
    final local = dt.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(local.year, local.month, local.day);
    if (day == today) return 'امروز';
    if (day == today.subtract(const Duration(days: 1))) return 'دیروز';
    return toPersianDigits(
      '${local.year}/${local.month.toString().padLeft(2, '0')}/${local.day.toString().padLeft(2, '0')}',
    );
  }
}

class _ChatBackdrop extends StatelessWidget {
  const _ChatBackdrop();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ChatPatternPainter(),
      child: const SizedBox.expand(),
    );
  }
}

class _ChatPatternPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.background,
          AppColors.backgroundAccent,
          AppColors.background,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bg);

    final dot = Paint()..color = AppColors.primary.withValues(alpha: 0.045);
    const step = 28.0;
    for (var y = 0.0; y < size.height; y += step) {
      for (var x = 0.0; x < size.width; x += step) {
        final offset = ((y / step).floor().isEven) ? step / 2 : 0.0;
        canvas.drawCircle(Offset(x + offset, y), 1.6, dot);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _EmptyChatHint extends StatelessWidget {
  const _EmptyChatHint({
    required this.filtered,
    required this.onStarter,
    required this.starters,
  });

  final bool filtered;
  final ValueChanged<String> onStarter;
  final List<String> starters;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.08),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  filtered ? Icons.filter_alt_off_rounded : Icons.forum_rounded,
                  color: AppColors.primary,
                  size: 30,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                filtered ? 'چیزی در این فیلتر نیست' : 'اولین پیام را بنویسید',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                filtered
                    ? 'فیلتر دیگری را امتحان کنید یا جستجو را پاک کنید.'
                    : 'اینجا شهروندان هم‌استان شما گفتگو می‌کنند، نظرسنجی می‌سازند و پیشنهادها را می‌بینند.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.6,
                    ),
              ),
              if (!filtered) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: starters
                      .map(
                        (s) => ActionChip(
                          label: Text(
                            s.length > 28 ? '${s.substring(0, 28)}…' : s,
                            style: const TextStyle(fontSize: 12),
                          ),
                          onPressed: () => onStarter(s),
                          backgroundColor: AppColors.backgroundAccent,
                          side: const BorderSide(color: AppColors.border),
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorBody extends StatelessWidget {
  const _ErrorBody({
    required this.message,
    required this.needsProfile,
    required this.onRetry,
    required this.onEditProfile,
  });

  final String message;
  final bool needsProfile;
  final VoidCallback onRetry;
  final VoidCallback onEditProfile;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  needsProfile
                      ? Icons.location_city_rounded
                      : Icons.cloud_off_rounded,
                  size: 34,
                  color: needsProfile ? AppColors.accent : AppColors.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(height: 1.65),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: needsProfile ? onEditProfile : onRetry,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(needsProfile ? 'تکمیل پروفایل' : 'تلاش دوباره'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReplyBanner extends StatelessWidget {
  const _ReplyBanner({required this.message, required this.onClear, super.key});

  final NetworkMessage message;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.divider)),
          color: AppColors.backgroundAccent.withValues(alpha: 0.55),
        ),
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(99),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'پاسخ به ${message.author.displayName}',
                    style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message.body ??
                        (message.type == 'image'
                            ? 'تصویر'
                            : message.type == 'poll'
                                ? 'نظرسنجی'
                                : 'پیام'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onClear,
              icon: const Icon(Icons.close_rounded, size: 20),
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
    required this.sending,
    required this.onSend,
    required this.onImage,
    required this.onPoll,
  });

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;
  final VoidCallback onImage;
  final VoidCallback onPoll;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      child: SafeArea(
        top: false,
        child: Container(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.divider)),
          ),
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _ComposerIconButton(
                icon: Icons.poll_rounded,
                tooltip: 'نظرسنجی',
                onTap: sending ? null : onPoll,
              ),
              const SizedBox(width: 4),
              _ComposerIconButton(
                icon: Icons.image_rounded,
                tooltip: 'تصویر',
                onTap: sending ? null : onImage,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: TextField(
                    controller: controller,
                    minLines: 1,
                    maxLines: 5,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => onSend(),
                    decoration: const InputDecoration(
                      hintText: 'پیامی برای هم‌استانی‌ها…',
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: sending
                        ? [AppColors.primaryLight, AppColors.primaryLight]
                        : [AppColors.primary, AppColors.primaryDark],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.28),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: IconButton(
                  onPressed: sending ? null : onSend,
                  icon: sending
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded, color: Colors.white),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ComposerIconButton extends StatelessWidget {
  const _ComposerIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.backgroundAccent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Icon(icon, color: AppColors.primaryDark, size: 22),
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.showAvatar,
    required this.onReply,
    required this.onLike,
    required this.onDislike,
    required this.onVote,
    required this.onLongPress,
    required this.onOpenSuggestion,
  });

  final NetworkMessage message;
  final bool showAvatar;
  final VoidCallback onReply;
  final VoidCallback onLike;
  final VoidCallback onDislike;
  final ValueChanged<int> onVote;
  final VoidCallback onLongPress;
  final VoidCallback onOpenSuggestion;

  Color get _authorColor {
    final palette = [
      AppColors.primaryDark,
      AppColors.secondary,
      const Color(0xFF0F766E),
      const Color(0xFF0369A1),
      const Color(0xFFB45309),
      const Color(0xFF7C3AED),
    ];
    return palette[message.author.id.abs() % palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final mine = message.isMine;
    final bubbleColor =
        mine ? AppColors.moduleGreen.withValues(alpha: 0.14) : AppColors.surface;
    final textColor = AppColors.textPrimary;
    final city = message.author.cityName?.trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment:
            mine ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!mine) ...[
            SizedBox(
              width: 34,
              child: showAvatar
                  ? _AuthorAvatar(
                      author: message.author,
                      color: _authorColor,
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width * 0.78,
              ),
              child: Column(
                crossAxisAlignment:
                    mine ? CrossAxisAlignment.start : CrossAxisAlignment.end,
                children: [
                  if (!mine)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4, right: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            message.author.displayName,
                            style: TextStyle(
                              color: _authorColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                            ),
                          ),
                          if (city != null && city.isNotEmpty) ...[
                            Text(
                              ' · $city',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w600,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: bubbleColor,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(20),
                        topRight: const Radius.circular(20),
                        bottomLeft: Radius.circular(mine ? 6 : 20),
                        bottomRight: Radius.circular(mine ? 20 : 6),
                      ),
                      border: Border.all(
                        color: mine
                            ? AppColors.moduleGreen.withValues(alpha: 0.28)
                            : AppColors.border,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onLongPress: onLongPress,
                        borderRadius: BorderRadius.circular(20),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (message.replyTo != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(9),
                                  margin: const EdgeInsets.only(bottom: 8),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(12),
                                    border: const Border(
                                      right: BorderSide(
                                        color: AppColors.primary,
                                        width: 3,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    '${message.replyTo!.authorDisplayName}\n${message.replyTo!.body ?? '…'}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: textColor.withValues(alpha: 0.8),
                                      fontSize: 12,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                              ],
                              if (message.type == 'image' &&
                                  message.imageUrl != null)
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(14),
                                  child: AspectRatio(
                                    aspectRatio: 4 / 3,
                                    child: AppCachedNetworkImage(
                                      imageUrl: message.imageUrl!,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (_, error, stackTrace) => Container(
                                        color: AppColors.background,
                                        alignment: Alignment.center,
                                        child: Text(
                                          'تصویر در دسترس نیست',
                                          style: TextStyle(color: textColor),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              if (message.type == 'poll' &&
                                  message.poll != null)
                                _PollCard(
                                  poll: message.poll!,
                                  onVote: onVote,
                                ),
                              if (message.type == 'suggestion' &&
                                  message.suggestion != null)
                                _SuggestionCard(
                                  suggestion: message.suggestion!,
                                  onOpen: onOpenSuggestion,
                                ),
                              if (message.body != null &&
                                  message.body!.isNotEmpty &&
                                  message.type != 'poll') ...[
                                if (message.type == 'image')
                                  const SizedBox(height: 8),
                                Text(
                                  message.body!,
                                  style: TextStyle(
                                    color: textColor,
                                    height: 1.55,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  _ReactChip(
                                    icon: Icons.thumb_up_alt_outlined,
                                    activeIcon: Icons.thumb_up_alt_rounded,
                                    count: message.likeCount,
                                    active: message.myReaction == 'like',
                                    activeColor: AppColors.primary,
                                    onTap: onLike,
                                  ),
                                  const SizedBox(width: 4),
                                  _ReactChip(
                                    icon: Icons.thumb_down_alt_outlined,
                                    activeIcon: Icons.thumb_down_alt_rounded,
                                    count: message.dislikeCount,
                                    active: message.myReaction == 'dislike',
                                    activeColor: const Color(0xFFE53935),
                                    onTap: onDislike,
                                  ),
                                  const Spacer(),
                                  InkWell(
                                    onTap: onReply,
                                    borderRadius: BorderRadius.circular(99),
                                    child: const Padding(
                                      padding: EdgeInsets.all(4),
                                      child: Icon(
                                        Icons.reply_rounded,
                                        size: 17,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    _timeLabel(message.createdAt),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: AppColors.textMuted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (mine) const SizedBox(width: 8),
        ],
      ),
    );
  }

  String _timeLabel(DateTime dt) {
    final local = dt.toLocal();
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return toPersianDigits('$h:$m');
  }
}

class _AuthorAvatar extends StatelessWidget {
  const _AuthorAvatar({required this.author, required this.color});

  final NetworkAuthor author;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final initial = author.firstName.isNotEmpty
        ? String.fromCharCode(author.firstName.runes.first)
        : '؟';
    if (author.avatarUrl != null && author.avatarUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: 16,
        backgroundImage: appCachedImageProvider(author.avatarUrl!),
        backgroundColor: color.withValues(alpha: 0.15),
      );
    }
    return CircleAvatar(
      radius: 16,
      backgroundColor: color.withValues(alpha: 0.15),
      child: Text(
        initial,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w800,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _ReactChip extends StatelessWidget {
  const _ReactChip({
    required this.icon,
    required this.activeIcon,
    required this.count,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final int count;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? activeColor : AppColors.textMuted;
    return Material(
      color: active ? activeColor.withValues(alpha: 0.1) : Colors.transparent,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(active ? activeIcon : icon, size: 15, color: color),
              if (count > 0) ...[
                const SizedBox(width: 3),
                Text(
                  toPersianNumber(count),
                  style: TextStyle(
                    fontSize: 11,
                    color: color,
                    fontWeight: FontWeight.w700,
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

class _PollCard extends StatelessWidget {
  const _PollCard({required this.poll, required this.onVote});

  final NetworkPollData poll;
  final ValueChanged<int> onVote;

  @override
  Widget build(BuildContext context) {
    final total = math.max(1, poll.totalVotes);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(99),
              ),
              child: const Text(
                'نظرسنجی',
                style: TextStyle(
                  color: AppColors.secondary,
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          poll.question,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            height: 1.45,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 12),
        for (final option in poll.options) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: () => onVote(option.id),
              borderRadius: BorderRadius.circular(14),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: LinearProgressIndicator(
                        value: option.voteCount / total,
                        backgroundColor: AppColors.background,
                        color: poll.myOptionId == option.id
                            ? AppColors.primary.withValues(alpha: 0.28)
                            : AppColors.secondary.withValues(alpha: 0.12),
                        minHeight: 44,
                      ),
                    ),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: poll.myOptionId == option.id
                              ? AppColors.primary
                              : AppColors.border,
                          width: poll.myOptionId == option.id ? 1.4 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          if (poll.myOptionId == option.id)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.check_circle_rounded,
                                size: 18,
                                color: AppColors.primary,
                              ),
                            ),
                          Expanded(
                            child: Text(
                              option.label,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          Text(
                            '${toPersianNumber(((option.voteCount / total) * 100).round())}٪',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        Text(
          '${toPersianNumber(poll.totalVotes)} رأی',
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({
    required this.suggestion,
    required this.onOpen,
  });

  final NetworkSuggestionData suggestion;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            AppColors.accent.withValues(alpha: 0.12),
            AppColors.primary.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.lightbulb_rounded,
                  size: 16,
                  color: Color(0xFF9A6A00),
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'پیشنهاد شهروندی',
                  style: TextStyle(
                    color: Color(0xFF9A6A00),
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
              if (suggestion.authorName.isNotEmpty)
                Text(
                  suggestion.authorName,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            suggestion.title,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              height: 1.4,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            suggestion.description,
            maxLines: 5,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              height: 1.5,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onOpen,
              icon: const Icon(Icons.open_in_new_rounded, size: 16),
              label: const Text('مشاهده پیشنهادها'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.moduleOrange,
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ImageCaptionSheet extends StatefulWidget {
  const _ImageCaptionSheet({required this.previewBytes});

  final Uint8List previewBytes;

  @override
  State<_ImageCaptionSheet> createState() => _ImageCaptionSheetState();
}

class _ImageCaptionSheetState extends State<_ImageCaptionSheet> {
  final _caption = TextEditingController();

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'ارسال تصویر',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: 16 / 10,
                child: Image.memory(
                  widget.previewBytes,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _caption,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'توضیح اختیاری برای تصویر…',
                filled: true,
                fillColor: AppColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('انصراف'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, _caption.text),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                    ),
                    child: const Text('ارسال'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PollComposerSheet extends StatefulWidget {
  const _PollComposerSheet();

  @override
  State<_PollComposerSheet> createState() => _PollComposerSheetState();
}

class _PollComposerSheetState extends State<_PollComposerSheet> {
  final _question = TextEditingController();
  final _options = [
    TextEditingController(),
    TextEditingController(),
  ];

  @override
  void dispose() {
    _question.dispose();
    for (final c in _options) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() {
    final q = _question.text.trim();
    final opts = _options
        .map((c) => c.text.trim())
        .where((o) => o.isNotEmpty)
        .toList();
    if (q.isEmpty || opts.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('سؤال و حداقل دو گزینه لازم است.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    Navigator.pop(context, (question: q, options: opts));
  }

  InputDecoration _field(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: AppColors.background,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottom),
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.poll_rounded,
                      color: AppColors.secondary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'نظرسنجی جدید',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              TextField(controller: _question, decoration: _field('سؤال')),
              const SizedBox(height: 12),
              for (var i = 0; i < _options.length; i++) ...[
                TextField(
                  controller: _options[i],
                  decoration: _field('گزینه ${toPersianNumber(i + 1)}'),
                ),
                const SizedBox(height: 10),
              ],
              if (_options.length < 5)
                TextButton.icon(
                  onPressed: () => setState(
                    () => _options.add(TextEditingController()),
                  ),
                  icon: const Icon(Icons.add_circle_outline),
                  label: const Text('افزودن گزینه'),
                ),
              const SizedBox(height: 8),
              SizedBox(
                height: 52,
                child: FilledButton(
                  onPressed: _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'ارسال نظرسنجی',
                    style: TextStyle(fontWeight: FontWeight.w700),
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
