import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/app_cached_image.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/core/widgets/parlink_app_bar.dart';
import 'package:parlink/features/people_network/data/people_dialogue_repository.dart';
import 'package:parlink/features/people_network/domain/people_dialogue_models.dart';
import 'package:parlink/features/people_network/presentation/pages/conversation_to_suggestion_page.dart';
import 'package:parlink/features/people_network/presentation/pages/post_status_page.dart';
import 'package:parlink/features/people_network/presentation/pages/write_post_page.dart';
import 'package:parlink/features/people_network/presentation/widgets/dialogue_widgets.dart';

class PostDetailPage extends StatefulWidget {
  const PostDetailPage({
    super.key,
    required this.postId,
    this.initialPost,
    this.initialReplies,
  });

  final int postId;
  final PeoplePost? initialPost;
  final List<PeopleReply>? initialReplies;

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  final _repo = PeopleDialogueRepository();
  final _replyCtrl = TextEditingController();
  PeoplePost? _post;
  List<PeopleReply> _replies = [];
  int? _replyParentId;
  bool _loading = true;
  bool _sending = false;
  bool _changed = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _post = widget.initialPost ??
        PeopleDialogueRepository.demoPosts.firstWhere(
          (p) => p.id == widget.postId,
          orElse: () => PeopleDialogueRepository.demoPosts.first,
        );
    _replies = widget.initialReplies ?? const [
      PeopleReply(
        id: 1,
        body: 'برای من مهارت‌های رایانه‌ای کاربردی‌تر است.',
        author: PeopleAuthor(id: 3, fullName: 'زهرا احمدی'),
      ),
      PeopleReply(
        id: 2,
        body: 'این گفتگو را دنبال می‌کنیم. می‌توانید جمع‌بندی را برای بررسی به دفتر بفرستید.',
        author: PeopleAuthor(id: 4, fullName: 'دفتر مریم راد', role: 'office'),
      ),
    ];
    _loading = false;
    _load();
  }

  @override
  void dispose() {
    _replyCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_post == null) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final bundle = await _repo.fetchPost(widget.postId);
      if (!mounted) return;
      setState(() {
        _post = bundle.post;
        _replies = bundle.replies;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (_post == null) {
          _error = e is ApiException ? e.message : 'بارگذاری ناموفق بود.';
        }
      });
    }
  }

  Future<void> _sendReply() async {
    final body = _replyCtrl.text.trim();
    if (body.isEmpty) return;
    setState(() => _sending = true);
    try {
      final bundle = await _repo.addReply(
        postId: widget.postId,
        body: body,
        parentReplyId: _replyParentId,
      );
      if (!mounted) return;
      setState(() {
        _post = bundle.post;
        _replies = bundle.replies;
        _replyCtrl.clear();
        _replyParentId = null;
        _sending = false;
        _changed = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'ارسال پاسخ ناموفق بود.')),
      );
    }
  }

  Future<void> _toggleSave() async {
    final post = _post;
    if (post == null) return;
    try {
      final updated = await _repo.toggleSave(post.id);
      if (!mounted) return;
      setState(() {
        _post = updated;
        _changed = true;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'ذخیره ناموفق بود.')),
      );
    }
  }

  Future<void> _report() async {
    final reason = await showDialogueReportSheet(context);
    if (reason == null) return;
    try {
      await _repo.reportPost(postId: widget.postId, reason: reason);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('گزارش ثبت شد. از مشارکت شما سپاسگزاریم.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'گزارش ناموفق بود.')),
      );
    }
  }

  Future<void> _vote(int optionId) async {
    final poll = _post?.poll;
    if (poll == null) return;
    try {
      final updated = await _repo.votePoll(pollId: poll.id, optionId: optionId);
      if (!mounted || _post == null) return;
      final old = _post!;
      setState(() {
        _post = PeoplePost(
          id: old.id,
          title: old.title,
          body: old.body,
          status: old.status,
          author: old.author,
          districtLabel: old.districtLabel,
          topic: old.topic,
          imageUrl: old.imageUrl,
          linkedSuggestionId: old.linkedSuggestionId,
          linkedLawId: old.linkedLawId,
          poll: updated,
          replyCount: old.replyCount,
          saveCount: old.saveCount,
          savedByMe: old.savedByMe,
          reviewReason: old.reviewReason,
          reviewerNote: old.reviewerNote,
          publishedAt: old.publishedAt,
          createdAt: old.createdAt,
          isMine: old.isMine,
        );
        _changed = true;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'رأی‌گیری ناموفق بود.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        Navigator.pop(context, _changed);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: parlinkAppBar(
          context,
          title: 'گفتگو',
          actions: [
            if (_post != null &&
                (_post!.status == PeoplePostStatus.needsEdit ||
                    _post!.status == PeoplePostStatus.draft ||
                    _post!.status == PeoplePostStatus.pendingReview) &&
                _post!.isMine)
              IconButton(
                tooltip: 'وضعیت',
                onPressed: () async {
                  await Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PostStatusPage(postId: widget.postId),
                    ),
                  );
                  _load();
                },
                icon: Image.asset(DialogueAssets.iconNeedsEdit, width: 26, height: 26),
              ),
            IconButton(
              onPressed: _report,
              icon: const Icon(Icons.flag_outlined),
            ),
            IconButton(
              onPressed: () {
                Clipboard.setData(
                  ClipboardData(text: _post?.title ?? 'گفتگوی مردم'),
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('عنوان برای اشتراک کپی شد.')),
                );
              },
              icon: const Icon(Icons.ios_share_rounded),
            ),
          ],
        ),
        body: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.moduleGreen),
              )
            : _error != null
                ? Center(child: Text(_error!))
                : Column(
                    children: [
                      Expanded(
                        child: RefreshIndicator(
                          color: AppColors.moduleGreen,
                          onRefresh: _load,
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                            children: [
                              _PostHeader(post: _post!),
                              if (_post!.poll != null) ...[
                                const SizedBox(height: 12),
                                DialoguePollBlock(
                                  poll: _post!.poll!,
                                  onVote: _vote,
                                ),
                              ],
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  TextButton.icon(
                                    onPressed: _toggleSave,
                                    icon: Icon(
                                      _post!.savedByMe
                                          ? Icons.bookmark
                                          : Icons.bookmark_border,
                                    ),
                                    label: Text(
                                      _post!.savedByMe ? 'ذخیره شده' : 'ذخیره',
                                    ),
                                  ),
                                  if (_post!.status == PeoplePostStatus.published)
                                    TextButton.icon(
                                      onPressed: () async {
                                        final ok = await Navigator.of(context)
                                            .push<bool>(
                                          MaterialPageRoute(
                                            builder: (_) =>
                                                ConversationToSuggestionPage(
                                              postId: widget.postId,
                                              initialTitle: _post!.title,
                                            ),
                                          ),
                                        );
                                        if (ok == true && mounted) {
                                          _changed = true;
                                        }
                                      },
                                      icon: const Icon(Icons.lightbulb_outline),
                                      label: const Text('تبدیل به پیشنهاد'),
                                    ),
                                  if (_post!.isMine &&
                                      _post!.status == PeoplePostStatus.draft)
                                    TextButton(
                                      onPressed: () async {
                                        final ok = await Navigator.of(context)
                                            .push<bool>(
                                          MaterialPageRoute(
                                            builder: (_) => WritePostPage(
                                              editPostId: widget.postId,
                                            ),
                                          ),
                                        );
                                        if (ok == true) _load();
                                      },
                                      child: const Text('ویرایش'),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'پاسخ‌ها (${toPersianDigits('${_replies.length}')})',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 8),
                              if (_replies.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 24),
                                  child: Text(
                                    'هنوز پاسخی ثبت نشده. اولین نفر باشید.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: AppColors.textMuted),
                                  ),
                                )
                              else
                                ..._replies.map(
                                  (r) => _ReplyTile(
                                    reply: r,
                                    onReply: () => setState(() {
                                      _replyParentId = r.id;
                                    }),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (_post!.status == PeoplePostStatus.published)
                        _ReplyComposer(
                          controller: _replyCtrl,
                          sending: _sending,
                          parentId: _replyParentId,
                          onClearParent: () => setState(() => _replyParentId = null),
                          onSend: _sendReply,
                        ),
                    ],
                  ),
      ),
    );
  }
}

class _PostHeader extends StatelessWidget {
  const _PostHeader({required this.post});

  final PeoplePost post;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DialogueAuthorAvatar(author: post.author, size: 44),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      post.author.fullName,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      [
                        if (post.districtLabel.isNotEmpty) post.districtLabel,
                        if (post.timeLabel.isNotEmpty) post.timeLabel,
                      ].join(' · '),
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (post.topic != null) ...[
            const SizedBox(height: 10),
            Text(
              post.topic!.title,
              style: textTheme.labelMedium?.copyWith(
                color: AppColors.moduleGreen,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            post.title,
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            post.body,
            style: textTheme.bodyMedium?.copyWith(
              height: 1.55,
              color: AppColors.textSecondary,
            ),
          ),
          if (post.linkedResolutionTitle != null ||
              post.linkedCouncilSuggestionTitle != null ||
              post.linkedLawId != null ||
              post.linkedSuggestionId != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.moduleGreen.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.link_rounded, size: 16, color: AppColors.moduleGreen),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      post.linkedResolutionTitle != null
                          ? 'مرتبط با مصوبه: ${post.linkedResolutionTitle}'
                          : post.linkedCouncilSuggestionTitle != null
                              ? 'مرتبط با پیشنهاد شورا: ${post.linkedCouncilSuggestionTitle}'
                              : post.linkedLawId != null
                                  ? 'قانون شماره ${post.linkedLawId}'
                                  : 'پیشنهاد شماره ${post.linkedSuggestionId}',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.moduleGreen,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (post.imageUrl != null && post.imageUrl!.isNotEmpty) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: AppCachedNetworkImage(
                imageUrl: post.imageUrl!,
                fit: BoxFit.cover,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReplyTile extends StatelessWidget {
  const _ReplyTile({required this.reply, required this.onReply});

  final PeopleReply reply;
  final VoidCallback onReply;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                DialogueAuthorAvatar(author: reply.author, size: 34),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              reply.author.fullName,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (reply.isOffice) ...[
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.verified_rounded,
                              size: 16,
                              color: AppColors.secondary,
                            ),
                          ],
                        ],
                      ),
                      if (reply.officeTitle != null)
                        Text(
                          reply.officeTitle!,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.secondary,
                          ),
                        ),
                    ],
                  ),
                ),
                TextButton(onPressed: onReply, child: const Text('پاسخ')),
              ],
            ),
            const SizedBox(height: 8),
            Text(reply.body, style: const TextStyle(height: 1.45)),
            if (reply.children.isNotEmpty) ...[
              const SizedBox(height: 10),
              ...reply.children.map(
                (c) => Padding(
                  padding: const EdgeInsets.only(right: 18, bottom: 8),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5FAF8),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            DialogueAuthorAvatar(author: c.author, size: 28),
                            const SizedBox(width: 6),
                            Text(
                              c.author.fullName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            if (c.isOffice)
                              const Padding(
                                padding: EdgeInsets.only(right: 4),
                                child: Icon(
                                  Icons.verified_rounded,
                                  size: 14,
                                  color: AppColors.secondary,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(c.body),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReplyComposer extends StatelessWidget {
  const _ReplyComposer({
    required this.controller,
    required this.sending,
    required this.parentId,
    required this.onClearParent,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool sending;
  final int? parentId;
  final VoidCallback onClearParent;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 8,
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (parentId != null)
                Row(
                  children: [
                    const Text(
                      'در پاسخ به یک نظر',
                      style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                    const Spacer(),
                    TextButton(onPressed: onClearParent, child: const Text('لغو')),
                  ],
                ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      minLines: 1,
                      maxLines: 4,
                      decoration: InputDecoration(
                        hintText: 'پاسخ خود را بنویسید…',
                        filled: true,
                        fillColor: AppColors.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: sending ? null : onSend,
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.moduleGreen,
                    ),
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
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
