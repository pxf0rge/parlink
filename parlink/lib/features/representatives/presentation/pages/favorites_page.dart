import 'package:flutter/material.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/representatives/data/representatives_repository.dart';
import 'package:parlink/features/representatives/domain/models/rep_post.dart';
import 'package:parlink/features/representatives/presentation/pages/rep_post_detail_page.dart';

/// علاقه‌مندی‌ها — ذخیره‌شده و پسندیده‌شده.
class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  final _repo = RepresentativesRepository();
  int _tab = 0;
  List<RepPost> _saved = const [];
  List<RepPost> _liked = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _repo.fetchFavorites();
      if (!mounted) return;
      setState(() {
        _saved = result.saved;
        _liked = result.liked;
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
        _error = 'بارگذاری علاقه‌مندی‌ها ناموفق بود.';
        _loading = false;
      });
    }
  }

  void _openPost(RepPost post) {
    Navigator.of(context)
        .push(
      MaterialPageRoute(
        builder: (_) => RepPostDetailPage(
          postId: post.id,
          initialPost: post,
        ),
      ),
    )
        .then((_) {
      if (mounted) _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final posts = _tab == 0 ? _saved : _liked;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: parlinkAppBar(
        context,
        title: 'علاقه‌مندی‌ها',
        implyLeading: false,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'مطالب ذخیره‌شده و پسندیده‌شدهٔ نمایندگان',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.45,
                      ),
                ),
                const SizedBox(height: 12),
                _SegmentedTabs(
                  index: _tab,
                  savedCount: _saved.length,
                  likedCount: _liked.length,
                  onChanged: (i) => setState(() => _tab = i),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.cloud_off_rounded,
                                size: 40,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 14),
                              FilledButton(
                                onPressed: _load,
                                child: const Text('تلاش مجدد'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : _FavoritesList(
                        posts: posts,
                        emptyLabel: _tab == 0
                            ? 'هنوز مطلبی ذخیره نکرده‌اید.'
                            : 'هنوز مطلبی را نپسندیده‌اید.',
                        emptyHint: _tab == 0
                            ? 'از صفحهٔ نماینده، روی ذخیره بزنید تا اینجا ببینید.'
                            : 'با پسندیدن مطالب نمایندگان، اینجا جمع می‌شوند.',
                        emptyIcon: _tab == 0
                            ? Icons.bookmark_border_rounded
                            : Icons.favorite_border_rounded,
                        onOpen: _openPost,
                        onRefresh: _load,
                        showBookmark: _tab == 0,
                      ),
          ),
        ],
      ),
    );
  }
}

class _SegmentedTabs extends StatelessWidget {
  const _SegmentedTabs({
    required this.index,
    required this.savedCount,
    required this.likedCount,
    required this.onChanged,
  });

  final int index;
  final int savedCount;
  final int likedCount;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: _SegItem(
              label: 'ذخیره‌شده',
              count: savedCount,
              selected: index == 0,
              onTap: () => onChanged(0),
            ),
          ),
          Expanded(
            child: _SegItem(
              label: 'پسندیده‌شده',
              count: likedCount,
              selected: index == 1,
              onTap: () => onChanged(1),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegItem extends StatelessWidget {
  const _SegItem({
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
    return Material(
      color: selected ? AppColors.primary.withValues(alpha: 0.12) : Colors.transparent,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: selected ? AppColors.primaryDark : AppColors.textMuted,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary.withValues(alpha: 0.18)
                      : AppColors.border.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  toPersianNumber(count),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color:
                        selected ? AppColors.primaryDark : AppColors.textMuted,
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

class _FavoritesList extends StatelessWidget {
  const _FavoritesList({
    required this.posts,
    required this.emptyLabel,
    required this.emptyHint,
    required this.emptyIcon,
    required this.onOpen,
    required this.onRefresh,
    required this.showBookmark,
  });

  final List<RepPost> posts;
  final String emptyLabel;
  final String emptyHint;
  final IconData emptyIcon;
  final ValueChanged<RepPost> onOpen;
  final Future<void> Function() onRefresh;
  final bool showBookmark;

  @override
  Widget build(BuildContext context) {
    if (posts.isEmpty) {
      return RefreshIndicator(
        color: AppColors.primary,
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
          children: [
            Icon(emptyIcon, size: 52, color: AppColors.textMuted),
            const SizedBox(height: 14),
            Text(
              emptyLabel,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              emptyHint,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: onRefresh,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        itemCount: posts.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final p = posts[i];
          final name = p.repDisplayName.isEmpty ? 'نماینده' : p.repDisplayName;
          final initial = String.fromCharCode(name.runes.first);
          return SurfaceCard(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
            radius: 18,
            onTap: () => onOpen(p),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                      child: Text(
                        initial,
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryDark,
                                ),
                          ),
                          if (p.topic != null && p.topic!.isNotEmpty)
                            Text(
                              p.topic!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                            ),
                        ],
                      ),
                    ),
                    Icon(
                      showBookmark
                          ? Icons.bookmark_rounded
                          : Icons.favorite_rounded,
                      size: 18,
                      color: showBookmark
                          ? AppColors.primary
                          : const Color(0xFFE53935),
                    ),
                  ],
                ),
                if (p.title != null && p.title!.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    p.title!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          height: 1.35,
                        ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  p.preview,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.5,
                      ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Icon(
                      p.likedByMe
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      size: 15,
                      color: p.likedByMe
                          ? const Color(0xFFE53935)
                          : AppColors.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      toPersianNumber(p.likeCount),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(width: 14),
                    const Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 15,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      toPersianNumber(p.commentCount),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const Spacer(),
                    Text(
                      'مشاهده',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.chevron_left_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
