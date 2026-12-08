import 'package:flutter/material.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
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
        SnackBar(
          content: Text(
            e is ApiException ? e.message : 'بارگذاری ناموفق بود.',
          ),
        ),
      );
    }
  }

  void _selectTab(int idx) {
    if (_tabIndex == idx) return;
    _tabs.animateTo(idx);
    setState(() => _tabIndex = idx);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(
        context,
        title: 'فعالیت من',
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const DialogueHeroBanner(
                  asset: DialogueAssets.bannerActivity,
                  title: 'فعالیت من در شبکه افراد',
                  subtitle: 'پست‌ها، پاسخ‌ها و مطالب ذخیره‌شدهٔ شما در یک نگاه.',
                  height: 116,
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      _ActivityTabPill(
                        label: 'پست‌ها',
                        count: _posts.length,
                        selected: _tabIndex == 0,
                        onTap: () => _selectTab(0),
                      ),
                      const SizedBox(width: 4),
                      _ActivityTabPill(
                        label: 'پاسخ‌ها',
                        count: _replies.length,
                        selected: _tabIndex == 1,
                        onTap: () => _selectTab(1),
                      ),
                      const SizedBox(width: 4),
                      _ActivityTabPill(
                        label: 'ذخیره‌ها',
                        count: _saved.length,
                        selected: _tabIndex == 2,
                        onTap: () => _selectTab(2),
                      ),
                    ],
                  ),
                ),
                if (_tabIndex == 0) ...[
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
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
                ],
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : TabBarView(
                    controller: _tabs,
                    children: [
                      _PostsTab(
                        posts: _posts,
                        emptyIcon: Icons.article_outlined,
                        emptyTitle: 'هنوز پستی ثبت نکرده‌اید',
                        emptySubtitle:
                            'پست‌ها و گفتگوهایی که در شبکه افراد منتشر می‌کنید اینجا نمایش داده می‌شوند.',
                        onRefresh: _load,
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
                        onRefresh: _load,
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
                        emptyIcon: Icons.bookmark_border_rounded,
                        emptyTitle: 'مطلب ذخیره‌شده‌ای ندارید',
                        emptySubtitle:
                            'با زدن آیکون بوکمارک روی هر گفتگو می‌توانید آن را برای مطالعه بعدی ذخیره کنید.',
                        onRefresh: _load,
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

class _ActivityTabPill extends StatelessWidget {
  const _ActivityTabPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryDark],
                )
              : null,
          borderRadius: BorderRadius.circular(12),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.24),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: selected ? Colors.white : AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? Colors.white.withValues(alpha: 0.22)
                          : AppColors.backgroundAccent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      toPersianDigits('$count'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : AppColors.primaryDark,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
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
      selectedColor: AppColors.backgroundAccent,
      backgroundColor: AppColors.surface,
      side: BorderSide(
        color: selected ? AppColors.primary : AppColors.border,
      ),
      labelStyle: TextStyle(
        color: selected ? AppColors.primaryDark : AppColors.textSecondary,
        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        fontSize: 12.5,
      ),
    );
  }
}

class _PostsTab extends StatelessWidget {
  const _PostsTab({
    required this.posts,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.onRefresh,
    required this.onOpen,
  });

  final List<PeoplePost> posts;
  final IconData emptyIcon;
  final String emptyTitle;
  final String emptySubtitle;
  final Future<void> Function() onRefresh;
  final ValueChanged<PeoplePost> onOpen;

  @override
  Widget build(BuildContext context) {
    if (posts.isEmpty) {
      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 56),
            _EmptyActivityView(
              icon: emptyIcon,
              title: emptyTitle,
              subtitle: emptySubtitle,
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        itemCount: posts.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final p = posts[i];
          return DialoguePostCard(post: p, onTap: () => onOpen(p));
        },
      ),
    );
  }
}

class _RepliesTab extends StatelessWidget {
  const _RepliesTab({
    required this.replies,
    required this.onRefresh,
    required this.onOpen,
  });

  final List<PeopleMyReplyItem> replies;
  final Future<void> Function() onRefresh;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    if (replies.isEmpty) {
      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 56),
            _EmptyActivityView(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'هنوز پاسخی نداده‌اید',
              subtitle:
                  'پاسخ‌ها و نظراتی که در گفتگوهای شبکه افراد می‌نویسید اینجا نمایش داده می‌شوند.',
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        itemCount: replies.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          final r = replies[i];
          return SurfaceCard(
            padding: EdgeInsets.zero,
            child: InkWell(
              onTap: () => onOpen(r.postId),
              borderRadius: BorderRadius.circular(18),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: AppColors.backgroundAccent,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: const Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 16,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            r.postTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.backgroundAccent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            'مشاهده',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(10),
                        border: const Border(
                          right: BorderSide(color: AppColors.primary, width: 3),
                        ),
                      ),
                      child: Text(
                        r.body,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          height: 1.55,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _EmptyActivityView extends StatelessWidget {
  const _EmptyActivityView({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: AppColors.backgroundAccent,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 30, color: AppColors.primaryDark),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
