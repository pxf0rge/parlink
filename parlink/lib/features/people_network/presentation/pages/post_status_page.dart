import 'package:flutter/material.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/core/widgets/parlink_app_bar.dart';
import 'package:parlink/features/people_network/data/people_dialogue_repository.dart';
import 'package:parlink/features/people_network/domain/people_dialogue_models.dart';
import 'package:parlink/features/people_network/presentation/pages/write_post_page.dart';
import 'package:parlink/features/people_network/presentation/widgets/dialogue_widgets.dart';

class PostStatusPage extends StatefulWidget {
  const PostStatusPage({super.key, required this.postId});

  final int postId;

  @override
  State<PostStatusPage> createState() => _PostStatusPageState();
}

class _PostStatusPageState extends State<PostStatusPage> {
  final _repo = PeopleDialogueRepository();
  final _appealCtrl = TextEditingController();
  PeoplePost? _post;
  bool _loading = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _appealCtrl.dispose();
    super.dispose();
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

  Future<void> _appeal() async {
    final text = _appealCtrl.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('توضیح درخواست بازبینی را بنویسید.')),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      final bundle = await _repo.appealPost(
        postId: widget.postId,
        explanation: text,
      );
      if (!mounted) return;
      setState(() {
        _post = bundle.post;
        _submitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('درخواست بازبینی ثبت شد.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'ثبت درخواست ناموفق بود.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final post = _post;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(context, title: 'وضعیت پست'),
      body: _loading || post == null
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.moduleGreen),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                DialogueHeroBanner(
                  asset: DialogueAssets.iconNeedsEdit,
                  title: post.status.label,
                  subtitle: post.reviewReason ??
                      'وضعیت فعلی این پست را اینجا می‌بینید.',
                  height: 130,
                ),
                const SizedBox(height: 14),
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        post.title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        post.body,
                        maxLines: 6,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                      if (post.reviewerNote != null &&
                          post.reviewerNote!.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        const Text(
                          'یادداشت ناظر',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        Text(post.reviewerNote!),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton.tonal(
                  onPressed: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => WritePostPage(editPostId: post.id),
                      ),
                    );
                    _load();
                  },
                  child: const Text('ویرایش پست'),
                ),
                if (post.status == PeoplePostStatus.needsEdit) ...[
                  const SizedBox(height: 16),
                  SurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'درخواست بازبینی',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _appealCtrl,
                          minLines: 3,
                          maxLines: 5,
                          decoration: const InputDecoration(
                            hintText: 'توضیح دهید چرا پست باید دوباره بررسی شود…',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 10),
                        FilledButton(
                          onPressed: _submitting ? null : _appeal,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.moduleGreen,
                          ),
                          child: _submitting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('ارسال درخواست بازبینی'),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
    );
  }
}
