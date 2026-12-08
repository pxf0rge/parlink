import 'package:flutter/material.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/core/widgets/parlink_app_bar.dart';
import 'package:parlink/features/people_network/data/people_dialogue_repository.dart';
import 'package:parlink/features/people_network/domain/people_dialogue_models.dart';
import 'package:parlink/features/people_network/presentation/pages/post_detail_page.dart';
import 'package:parlink/features/people_network/presentation/pages/post_status_page.dart';
import 'package:parlink/features/people_network/presentation/pages/write_post_page.dart';
import 'package:parlink/features/people_network/presentation/widgets/dialogue_widgets.dart';

class MyActivityPage extends StatefulWidget {
  const MyActivityPage({super.key});

  @override
  State<MyActivityPage> createState() => _MyActivityPageState();
}

class _MyActivityPageState extends State<MyActivityPage>
    with SingleTickerProviderStateMixin {
  final _repo = PeopleDialogueRepository();
  late final TabController _tabs;
  List<PeoplePost> _posts = [];
  List<PeopleMyReplyItem> _replies = [];
  List<PeoplePost> _saved = [];
  String _filter = 'all';
  bool _loading = true;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _tabs.addListener(() {
      if (_tabs.indexIsChanging) return;
      if (_tabIndex != _tabs.index) {
        setState(() => _tabIndex = _tabs.index);
      }
    });
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final posts = await _repo.fetchMyPosts(filter: _filter);
      final replies = await _repo.fetchMyReplies();
      final saved = await _repo.fetchSavedPosts();
      if (!mounted) return;
      setState(() {
        _posts = posts;
        _replies = replies;
        _saved = saved;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'بارگذاری ناموفق بود.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(
        context,
        title: 'فعالیت من',
        bottom: TabBar(
          controller: _tabs,
          labelColor: AppColors.moduleGreen,
          unselectedLabelColor: AppColors.textMuted,
          indicatorColor: AppColors.moduleGreen,
          tabs: const [
            Tab(text: 'پست‌ها'),
            Tab(text: 'پاسخ‌ها'),
            Tab(text: 'ذخیره‌ها'),
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: const DialogueHeroBanner(
              asset: DialogueAssets.bannerActivity,
              title: 'فعالیت من',
              subtitle: 'پست‌ها، پاسخ‌ها و ذخیره‌های شما در یک نگاه.',
              height: 120,
            ),
          ),
          if (_tabIndex == 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Row(
                children: [
                  _FilterChip(
                    label: 'همه',
                    selected: _filter == 'all',
                    onTap: () {
                      setState(() => _filter = 'all');
                      _load();
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'پیش‌نویس',
                    selected: _filter == 'drafts',
                    onTap: () {
                      setState(() => _filter = 'drafts');
                      _load();
                    },
                  ),
                  const SizedBox(width: 8),
                  _FilterChip(
                    label: 'نیاز به توجه',
                    selected: _filter == 'needs_attention',
                    onTap: () {
                      setState(() => _filter = 'needs_attention');
                      _load();
                    },
                  ),
                ],
              ),
            ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.moduleGreen),
                  )
                : TabBarView(
                    controller: _tabs,
                    children: [
                      _PostsTab(
                        posts: _posts,
                        onOpen: (p) async {
                          if (p.status == PeoplePostStatus.needsEdit ||
                              p.status == PeoplePostStatus.pendingReview) {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => PostStatusPage(postId: p.id),
                              ),
                            );
                          } else if (p.status == PeoplePostStatus.draft) {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => WritePostPage(editPostId: p.id),
                              ),
                            );
                          } else {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => PostDetailPage(postId: p.id),
                              ),
                            );
                          }
                          _load();
                        },
                      ),
                      _RepliesTab(
                        replies: _replies,
                        onOpen: (id) async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => PostDetailPage(postId: id),
                            ),
                          );
                          _load();
                        },
                      ),
                      _PostsTab(
                        posts: _saved,
                        onOpen: (p) async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => PostDetailPage(postId: p.id),
                            ),
                          );
                          _load();
                        },
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.moduleGreen.withValues(alpha: 0.15),
      labelStyle: TextStyle(
        color: selected ? AppColors.moduleGreen : AppColors.textSecondary,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _PostsTab extends StatelessWidget {
  const _PostsTab({required this.posts, required this.onOpen});

  final List<PeoplePost> posts;
  final ValueChanged<PeoplePost> onOpen;

  @override
  Widget build(BuildContext context) {
    if (posts.isEmpty) {
      return const Center(child: Text('موردی نیست.'));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: posts.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final p = posts[i];
        return DialoguePostCard(post: p, onTap: () => onOpen(p));
      },
    );
  }
}

class _RepliesTab extends StatelessWidget {
  const _RepliesTab({required this.replies, required this.onOpen});

  final List<PeopleMyReplyItem> replies;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    if (replies.isEmpty) {
      return const Center(child: Text('هنوز پاسخی نداده‌اید.'));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: replies.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final r = replies[i];
        return SurfaceCard(
          child: InkWell(
            onTap: () => onOpen(r.postId),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.postTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: AppColors.moduleGreen,
                  ),
                ),
                const SizedBox(height: 6),
                Text(r.body),
              ],
            ),
          ),
        );
      },
    );
  }
}
