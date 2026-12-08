import 'package:flutter/material.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/router/app_shell_nav.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/features/representatives/data/representatives_repository.dart';
import 'package:parlink/features/representatives/domain/models/rep_post.dart';
import 'package:parlink/features/representatives/presentation/pages/rep_video_player_page.dart';
import 'package:parlink/features/representatives/presentation/widgets/rich_body_view.dart';

class RepPostDetailPage extends StatefulWidget {
  const RepPostDetailPage({required this.postId, this.initialPost, super.key});

  final int postId;
  final RepPost? initialPost;

  @override
  State<RepPostDetailPage> createState() => _RepPostDetailPageState();
}

class _RepPostDetailPageState extends State<RepPostDetailPage> {
  final _repo = RepresentativesRepository();
  final _commentCtrl = TextEditingController();
  late RepPost _post;
  List<RepPostComment> _comments = const [];
  bool _loading = true;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _post = widget.initialPost ??
        RepPost(id: widget.postId, repUserId: 0, body: '');
    _load();
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final detail = await _repo.fetchPostDetail(widget.postId);
      if (!mounted) return;
      setState(() {
        _post = detail.post;
        _comments = detail.comments;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'بارگذاری مطلب ناموفق بود.';
        _loading = false;
      });
    }
  }

  Future<void> _toggleLike() async {
    final prev = _post;
    setState(() {
      _post = _post.copyWith(
        likedByMe: !_post.likedByMe,
        likeCount: _post.likedByMe
            ? (_post.likeCount - 1).clamp(0, 1 << 30)
            : _post.likeCount + 1,
      );
    });
    try {
      final liked = await _repo.togglePostLike(_post.id);
      if (!mounted) return;
      setState(() {
        _post = _post.copyWith(
          likedByMe: liked,
          likeCount: liked
              ? (prev.likedByMe ? prev.likeCount : prev.likeCount + 1)
              : (prev.likedByMe
                  ? (prev.likeCount - 1).clamp(0, 1 << 30)
                  : prev.likeCount),
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _post = prev);
    }
  }

  Future<void> _toggleSave() async {
    final prev = _post;
    setState(() => _post = _post.copyWith(savedByMe: !_post.savedByMe));
    try {
      final saved = await _repo.togglePostSave(_post.id);
      if (!mounted) return;
      setState(() => _post = _post.copyWith(savedByMe: saved));
      if (saved) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('در علاقه‌مندی‌ها ذخیره شد'),
            action: SnackBarAction(
              label: 'مشاهده علاقه‌مندی‌ها',
              onPressed: () {
                Navigator.of(context).popUntil((r) => r.isFirst);
                AppShellNav.goToFavorites();
              },
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _post = prev);
    }
  }

  Future<void> _sendComment() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final comment = await _repo.addComment(_post.id, text);
      if (!mounted) return;
      setState(() {
        _comments = [..._comments, comment];
        _post = _post.copyWith(commentCount: _post.commentCount + 1);
        _commentCtrl.clear();
        _sending = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ارسال نظر ناموفق بود.')),
      );
    }
  }

  Future<void> _toggleCommentLike(int index) async {
    final c = _comments[index];
    final prev = c;
    setState(() {
      final liked = !c.likedByMe;
      _comments = [..._comments];
      _comments[index] = c.copyWith(
        likedByMe: liked,
        likeCount: liked
            ? c.likeCount + 1
            : (c.likeCount - 1).clamp(0, 1 << 30),
      );
    });
    try {
      final liked = await _repo.toggleCommentLike(c.id);
      if (!mounted) return;
      setState(() {
        _comments = [..._comments];
        _comments[index] = prev.copyWith(
          likedByMe: liked,
          likeCount: liked
              ? (prev.likedByMe ? prev.likeCount : prev.likeCount + 1)
              : (prev.likedByMe
                  ? (prev.likeCount - 1).clamp(0, 1 << 30)
                  : prev.likeCount),
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _comments = [..._comments];
        _comments[index] = prev;
      });
    }
  }

  Future<void> _reportComment(RepPostComment c) async {
    try {
      await _repo.reportComment(c.id, reason: 'نامناسب');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('گزارش ثبت شد')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ثبت گزارش ناموفق بود')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('مطلب'),
        backgroundColor: AppColors.background,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _load,
                          child: const Text('تلاش مجدد'),
                        ),
                      ],
                    ),
                  ),
                )
              : Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                        children: [
                          if (_post.isPinned)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    'گفتگوی هفته',
                                    style: textTheme.labelSmall?.copyWith(
                                      color: AppColors.primaryDark,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          if ((_post.title ?? '').trim().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                _post.title!,
                                style: textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ),
                          if (_post.isVideo &&
                              (_post.mediaUrl ?? '').trim().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: FilledButton.icon(
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => RepVideoPlayerPage(
                                        videoUrl: _post.mediaUrl!.trim(),
                                        title: _post.title,
                                        caption: _post.body,
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.play_circle_filled_rounded),
                                label: const Text('پخش ویدیو'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.primaryDark,
                                  minimumSize: const Size.fromHeight(48),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                            ),
                          RichBodyView(body: _post.body),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              IconButton(
                                onPressed: _toggleLike,
                                icon: Icon(
                                  _post.likedByMe
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color: _post.likedByMe
                                      ? Colors.redAccent
                                      : AppColors.textMuted,
                                ),
                              ),
                              Text(
                                toPersianNumber(_post.likeCount),
                                style: textTheme.labelMedium,
                              ),
                              IconButton(
                                onPressed: _toggleSave,
                                icon: Icon(
                                  _post.savedByMe
                                      ? Icons.bookmark
                                      : Icons.bookmark_border,
                                  color: _post.savedByMe
                                      ? AppColors.primary
                                      : AppColors.textMuted,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '${toPersianNumber(_comments.length)} نظر',
                                style: textTheme.labelMedium?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const Divider(height: 28),
                          Text(
                            'نظرها',
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (_comments.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 24),
                              child: Text(
                                'هنوز نظری ثبت نشده است.',
                                textAlign: TextAlign.center,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                            )
                          else
                            for (var i = 0; i < _comments.length; i++)
                              _CommentTile(
                                comment: _comments[i],
                                onLike: () => _toggleCommentLike(i),
                                onReport: () => _reportComment(_comments[i]),
                              ),
                        ],
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _commentCtrl,
                                minLines: 1,
                                maxLines: 3,
                                decoration: InputDecoration(
                                  hintText: 'نظر خود را بنویسید…',
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide(
                                      color: AppColors.glassBorder,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: BorderSide(
                                      color: AppColors.glassBorder,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filled(
                              onPressed: _sending ? null : _sendComment,
                              icon: _sending
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.send),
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

class _CommentTile extends StatelessWidget {
  const _CommentTile({
    required this.comment,
    required this.onLike,
    required this.onReport,
  });

  final RepPostComment comment;
  final VoidCallback onLike;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  comment.displayName,
                  style: textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (v) {
                  if (v == 'report') onReport();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'report', child: Text('گزارش')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(comment.body, style: textTheme.bodyMedium?.copyWith(height: 1.5)),
          Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: onLike,
                icon: Icon(
                  comment.likedByMe ? Icons.favorite : Icons.favorite_border,
                  size: 18,
                  color: comment.likedByMe
                      ? Colors.redAccent
                      : AppColors.textMuted,
                ),
              ),
              Text(
                toPersianNumber(comment.likeCount),
                style: textTheme.labelSmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
