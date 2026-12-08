import 'dart:async';
import 'package:flutter/material.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/core/utils.dart';
import 'package:parlink_web/features/people_network/data/people_network_repository.dart';
import 'package:parlink_web/features/people_network/domain/network_models.dart';

class PeopleNetworkWebPage extends StatefulWidget {
  const PeopleNetworkWebPage({super.key});

  @override
  State<PeopleNetworkWebPage> createState() => _PeopleNetworkWebPageState();
}

class _PeopleNetworkWebPageState extends State<PeopleNetworkWebPage> {
  final _repo = PeopleNetworkRepository();
  final _textController = TextEditingController();
  final _scroll = ScrollController();

  NetworkRoom? _room;
  final List<NetworkMessage> _messages = [];
  NetworkMessage? _replyTo;
  bool _loading = true;
  bool _sending = false;
  String? _error;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _load();
    _pollTimer = Timer.periodic(const Duration(seconds: 15), (_) => _pollNew());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _textController.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final room = await _repo.fetchRoom();
      final msgs = await _repo.fetchMessages(limit: 50);
      if (!mounted) return;
      setState(() {
        _room = room;
        _messages.clear();
        _messages.addAll(msgs);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'خطا در بارگذاری اتاق گفتگو.';
        _loading = false;
      });
    }
  }

  Future<void> _pollNew() async {
    if (_messages.isEmpty) return;
    try {
      final latestId = _messages.first.id;
      final newMsgs = await _repo.fetchMessages(afterId: latestId, limit: 20);
      if (newMsgs.isNotEmpty && mounted) {
        setState(() {
          _messages.insertAll(0, newMsgs);
        });
      }
    } catch (_) {}
  }

  Future<void> _send() async {
    final text = _textController.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);
    try {
      final msg = await _repo.sendText(
        body: text,
        replyToId: _replyTo?.id,
      );
      if (!mounted) return;
      setState(() {
        _messages.insert(0, msg);
        _textController.clear();
        _replyTo = null;
        _sending = false;
      });
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('خطا در ارسال پیام.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _react(NetworkMessage msg, String reaction) async {
    try {
      await _repo.react(messageId: msg.id, reaction: reaction);
      final idx = _messages.indexWhere((m) => m.id == msg.id);
      if (idx != -1 && mounted) {
        final current = _messages[idx];
        final isLike = reaction == 'like';
        setState(() {
          _messages[idx] = current.copyWith(
            myReaction: current.myReaction == reaction ? null : reaction,
            likeCount: current.likeCount + (isLike ? (current.myReaction == 'like' ? -1 : 1) : 0),
            dislikeCount: current.dislikeCount + (!isLike ? (current.myReaction == 'dislike' ? -1 : 1) : 0),
          );
        });
      }
    } catch (_) {}
  }

  Future<void> _votePoll(NetworkMessage msg, int optionId) async {
    try {
      await _repo.votePoll(messageId: msg.id, optionId: optionId);
      final idx = _messages.indexWhere((m) => m.id == msg.id);
      if (idx != -1 && mounted && msg.poll != null) {
        final poll = msg.poll!;
        final updatedOpts = poll.options.map((opt) {
          if (opt.id == optionId) {
            return NetworkPollOption(id: opt.id, label: opt.label, voteCount: opt.voteCount + 1);
          }
          return opt;
        }).toList();

        setState(() {
          _messages[idx] = msg.copyWith(
            poll: NetworkPollData(
              id: poll.id,
              question: poll.question,
              options: updatedOpts,
              totalVotes: poll.totalVotes + 1,
              myOptionId: optionId,
            ),
          );
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final roomTitle = _room?.title.isNotEmpty == true
        ? _room!.title
        : 'گفتگوی استانی شهروندان';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(roomTitle, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              if (_room?.provinceName.isNotEmpty == true)
                Text('استان ${_room!.provinceName}', style: const TextStyle(fontSize: 12, color: AppColors.primary)),
            ],
          ),
          centerTitle: true,
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'تازه‌سازی',
              onPressed: _load,
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!, style: const TextStyle(color: Colors.red)),
                            const SizedBox(height: 12),
                            FilledButton(onPressed: _load, child: const Text('تلاش مجدد')),
                          ],
                        ),
                      )
                    : Column(
                        children: [
                          // Messages List
                          Expanded(
                            child: _messages.isEmpty
                                ? const Center(
                                    child: Text(
                                      'پیامی در این اتاق ثبت نشده است. اولین پیام را ارسال کنید!',
                                      style: TextStyle(color: AppColors.textSecondary),
                                    ),
                                  )
                                : ListView.separated(
                                    controller: _scroll,
                                    reverse: true,
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                                    itemCount: _messages.length,
                                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                                    itemBuilder: (context, i) {
                                      final msg = _messages[i];
                                      return _buildMessageCard(msg);
                                    },
                                  ),
                          ),

                          // Reply preview
                          if (_replyTo != null)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              color: AppColors.surface,
                              child: Row(
                                children: [
                                  const Icon(Icons.reply_rounded, color: AppColors.primary, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'پاسخ به ${_replyTo!.author.displayName}: ${_replyTo!.body ?? ''}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.close, size: 18),
                                    onPressed: () => setState(() => _replyTo = null),
                                  ),
                                ],
                              ),
                            ),

                          // Compose Bar
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              border: const Border(top: BorderSide(color: AppColors.border)),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _textController,
                                    maxLines: 4,
                                    minLines: 1,
                                    decoration: InputDecoration(
                                      hintText: 'نظر یا پیشنهاد خود را برای هم‌استانی‌ها بنویسید…',
                                      filled: true,
                                      fillColor: AppColors.background,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(20),
                                        borderSide: BorderSide.none,
                                      ),
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                IconButton.filled(
                                  onPressed: _sending ? null : _send,
                                  style: IconButton.styleFrom(backgroundColor: AppColors.primary),
                                  icon: _sending
                                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                      : const Icon(Icons.send_rounded, color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
          ),
        ),
      ),
    );
  }

  Widget _buildMessageCard(NetworkMessage msg) {
    final isMine = msg.isMine;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isMine ? AppColors.primary.withValues(alpha: 0.08) : AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isMine ? AppColors.primary.withValues(alpha: 0.25) : AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Author Header
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                child: Text(
                  msg.author.displayName.isNotEmpty ? msg.author.displayName.substring(0, 1) : 'ش',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.primaryDark),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      msg.author.displayName,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                    ),
                    if (msg.author.cityName?.isNotEmpty == true)
                      Text('ساکن ${msg.author.cityName}', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                  ],
                ),
              ),
              Text(
                '${msg.createdAt.hour.toString().padLeft(2, '0')}:${msg.createdAt.minute.toString().padLeft(2, '0')}',
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Message Body
          if (msg.body?.isNotEmpty == true)
            Text(
              msg.body!,
              style: const TextStyle(fontSize: 14, height: 1.5, color: AppColors.textPrimary),
            ),

          // Poll Widget
          if (msg.poll != null) ...[
            const SizedBox(height: 12),
            _buildPollWidget(msg),
          ],

          // Footer Actions (Likes, Replies)
          const SizedBox(height: 10),
          Row(
            children: [
              InkWell(
                onTap: () => _react(msg, 'like'),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Row(
                    children: [
                      Icon(
                        msg.myReaction == 'like' ? Icons.thumb_up_rounded : Icons.thumb_up_outlined,
                        size: 16,
                        color: msg.myReaction == 'like' ? AppColors.primary : AppColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Text(toPersianDigits(msg.likeCount.toString()), style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              InkWell(
                onTap: () => _react(msg, 'dislike'),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Row(
                    children: [
                      Icon(
                        msg.myReaction == 'dislike' ? Icons.thumb_down_rounded : Icons.thumb_down_outlined,
                        size: 16,
                        color: msg.myReaction == 'dislike' ? Colors.redAccent : AppColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Text(toPersianDigits(msg.dislikeCount.toString()), style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => setState(() => _replyTo = msg),
                icon: const Icon(Icons.reply_rounded, size: 16),
                label: const Text('پاسخ', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPollWidget(NetworkMessage msg) {
    final poll = msg.poll!;
    final hasVoted = poll.myOptionId != null;
    final total = poll.totalVotes;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.poll_rounded, color: AppColors.primary, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  poll.question,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...poll.options.map((opt) {
            final isSelected = poll.myOptionId == opt.id;
            final pct = total > 0 ? (opt.voteCount / total) * 100 : 0.0;
            return Container(
              margin: const EdgeInsets.only(bottom: 6),
              child: InkWell(
                onTap: hasVoted ? null : () => _votePoll(msg, opt.id),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primary.withValues(alpha: 0.15) : AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: isSelected ? AppColors.primary : AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          opt.label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ),
                      if (hasVoted) ...[
                        Text(
                          '${toPersianDigits(pct.toStringAsFixed(0))}%',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primaryDark),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 4),
          Text(
            'مجموع آرا: ${toPersianDigits(total.toString())}',
            style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}
