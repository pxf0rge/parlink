import 'package:flutter/material.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/app_cached_image.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/core/widgets/parlink_app_bar.dart';
import 'package:parlink/features/people_network/data/people_dialogue_repository.dart';
import 'package:parlink/features/people_network/domain/people_dialogue_models.dart';
import 'package:parlink/features/people_network/presentation/widgets/dialogue_widgets.dart';

class PostReviewPage extends StatefulWidget {
  const PostReviewPage({
    super.key,
    required this.postId,
    this.initialPost,
  });

  final int postId;
  final PeoplePost? initialPost;

  @override
  State<PostReviewPage> createState() => _PostReviewPageState();
}

class _PostReviewPageState extends State<PostReviewPage> {
  final _repo = PeopleDialogueRepository();
  PeoplePost? _post;
  bool _loading = true;
  bool _publishing = false;
  bool _agreed = false;

  @override
  void initState() {
    super.initState();
    _post = widget.initialPost ??
        PeopleDialogueRepository.demoPosts.firstWhere(
          (p) => p.id == widget.postId,
          orElse: () => PeopleDialogueRepository.demoPosts.first,
        );
    _loading = false;
    _load();
  }

  Future<void> _load() async {
    try {
      final bundle = await _repo.fetchPost(widget.postId);
      if (!mounted) return;
      setState(() {
        _post = bundle.post;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'خطا')),
      );
    }
  }

  Future<void> _publish() async {
    if (!_agreed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ابتدا اصول گفتگو را بپذیرید.')),
      );
      return;
    }
    setState(() => _publishing = true);
    try {
      await _repo.publishPost(widget.postId);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _publishing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'انتشار ناموفق بود.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = _post;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(context, title: 'بازبینی پست'),
      body: _loading || post == null
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.moduleGreen),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                const DialogueHeroBanner(
                  asset: DialogueAssets.bannerReview,
                  title: 'یک نگاه آخر',
                  subtitle: 'قبل از انتشار، موضوع و متن را بررسی کنید.',
                  height: 130,
                ),
                const SizedBox(height: 14),
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (post.topic != null)
                        Text(
                          'موضوع: ${post.topic!.title}',
                          style: const TextStyle(
                            color: AppColors.moduleGreen,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      if (post.districtLabel.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          'محل انتشار: ${post.districtLabel}',
                          style: const TextStyle(color: AppColors.textSecondary),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Text(
                        post.title,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        post.body,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              height: 1.55,
                              color: AppColors.textSecondary,
                            ),
                      ),
                      if (post.imageUrl != null) ...[
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: AppCachedNetworkImage(
                            imageUrl: post.imageUrl!,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ],
                      if (post.poll != null) ...[
                        const SizedBox(height: 12),
                        DialoguePollBlock(poll: post.poll!),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'اصول گفتگو',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 8),
                      const Text('• احترام به دیگران و پرهیز از توهین'),
                      const Text('• عدم انتشار اطلاعات شخصی افراد'),
                      const Text('• تمرکز روی مسئله عمومی و راهکار'),
                      const SizedBox(height: 8),
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _agreed,
                        onChanged: (v) => setState(() => _agreed = v ?? false),
                        title: const Text('اصول گفتگو را می‌پذیرم'),
                        controlAffinity: ListTileControlAffinity.leading,
                        activeColor: AppColors.moduleGreen,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _publishing ? null : _publish,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.moduleGreen,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: _publishing
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('انتشار در گفتگوی مردم'),
                ),
              ],
            ),
    );
  }
}
