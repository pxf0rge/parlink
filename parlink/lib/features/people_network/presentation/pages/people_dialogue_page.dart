import 'dart:async';

import 'package:flutter/material.dart';
import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/parlink_app_bar.dart';
import 'package:parlink/features/people_network/data/people_dialogue_repository.dart';
import 'package:parlink/features/people_network/domain/people_dialogue_models.dart';
import 'package:parlink/features/people_network/presentation/pages/my_activity_page.dart';
import 'package:parlink/features/people_network/presentation/pages/people_network_page.dart';
import 'package:parlink/features/people_network/presentation/pages/post_detail_page.dart';
import 'package:parlink/features/people_network/presentation/pages/write_post_page.dart';
import 'package:parlink/features/people_network/presentation/widgets/dialogue_widgets.dart';
import 'package:parlink/features/people_network/presentation/widgets/district_topic_filter_sheet.dart';

enum _FeedTab { all, suggestions, followed, mine }

/// فید اصلی «گفتگوی مردم» (شبکه افراد) یا «گفتگوی محله» (شورای شهر).
class PeopleDialoguePage extends StatefulWidget {
  const PeopleDialoguePage({
    super.key,
    this.isCouncil = false,
    this.cityId,
  });

  final bool isCouncil;
  final int? cityId;

  @override
  State<PeopleDialoguePage> createState() => _PeopleDialoguePageState();
}

class _PeopleDialoguePageState extends State<PeopleDialoguePage> {
  final _repo = PeopleDialogueRepository();
  final _searchCtrl = TextEditingController();
  final _scroll = ScrollController();

  List<PeopleTopic> _topics = [];
  final List<PeoplePost> _posts = [];
  _FeedTab _tab = _FeedTab.all;
  int? _topicId;
  int? _userCityId;
  String? _selectedDistrict;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  int _page = 1;
  String? _error;
  String _query = '';
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _bootstrap();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients || _loadingMore || !_hasMore || _loading) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 240) {
      _loadMore();
    }
  }

  Future<void> _bootstrap() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = await AppServices.sessionStorage.readCachedUser();
      _userCityId = user?.cityId;
      final topics = await _repo.fetchTopics(
        scope: widget.isCouncil ? 'council' : 'parliament',
      );
      if (!mounted) return;
      setState(() => _topics = topics);
      await _reloadFeed();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e is ApiException ? e.message : 'بارگذاری گفتگوی مردم ناموفق بود.';
      });
    }
  }

  Future<void> _reloadFeed() async {
    setState(() {
      _loading = true;
      _error = null;
      _page = 1;
      _hasMore = true;
    });
    try {
      final result = await _repo.fetchFeed(
        tab: switch (_tab) {
          _FeedTab.all => 'all',
          _FeedTab.suggestions => 'suggestions',
          _FeedTab.followed => 'followed',
          _FeedTab.mine => 'mine',
        },
        topicId: _topicId,
        query: _query,
        district: _selectedDistrict,
        scope: widget.isCouncil ? 'council' : 'parliament',
        cityId: widget.cityId ?? _userCityId,
        page: 1,
      );
      if (!mounted) return;
      setState(() {
        _posts
          ..clear()
          ..addAll(result.items);
        _hasMore = _posts.length < result.total;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e is ApiException ? e.message : 'بارگذاری فید ناموفق بود.';
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    final next = _page + 1;
    try {
      final result = await _repo.fetchFeed(
        tab: switch (_tab) {
          _FeedTab.all => 'all',
          _FeedTab.suggestions => 'suggestions',
          _FeedTab.followed => 'followed',
          _FeedTab.mine => 'mine',
        },
        topicId: _topicId,
        query: _query,
        district: _selectedDistrict,
        scope: widget.isCouncil ? 'council' : 'parliament',
        cityId: widget.cityId ?? _userCityId,
        page: next,
      );
      if (!mounted) return;
      setState(() {
        _page = next;
        _posts.addAll(result.items);
        _hasMore = _posts.length < result.total;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _query = value.trim();
      _reloadFeed();
    });
  }

  Future<void> _openWrite() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => WritePostPage(
          isCouncil: widget.isCouncil,
          cityId: widget.cityId,
        ),
      ),
    );
    if (created == true) _reloadFeed();
  }

  Future<void> _openDetail(PeoplePost post) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => PostDetailPage(postId: post.id)),
    );
    if (changed == true) _reloadFeed();
  }

  Future<void> _toggleSave(PeoplePost post) async {
    try {
      final updated = await _repo.toggleSave(post.id);
      if (!mounted) return;
      setState(() {
        final i = _posts.indexWhere((p) => p.id == post.id);
        if (i >= 0) _posts[i] = updated;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'ذخیره ناموفق بود.')),
      );
    }
  }

  Future<void> _vote(PeoplePost post, int optionId) async {
    final poll = post.poll;
    if (poll == null) return;
    try {
      final updatedPoll = await _repo.votePoll(pollId: poll.id, optionId: optionId);
      if (!mounted) return;
      setState(() {
        final i = _posts.indexWhere((p) => p.id == post.id);
        if (i < 0) return;
        final old = _posts[i];
        _posts[i] = PeoplePost(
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
          poll: updatedPoll,
          replyCount: old.replyCount,
          saveCount: old.saveCount,
          savedByMe: old.savedByMe,
          reviewReason: old.reviewReason,
          reviewerNote: old.reviewerNote,
          publishedAt: old.publishedAt,
          createdAt: old.createdAt,
          isMine: old.isMine,
        );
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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(
        context,
        title: widget.isCouncil ? 'گفتگوی محله' : 'گفتگوی مردم',
        actions: [
          IconButton(
            tooltip: 'چت هم‌حوزه‌ای‌ها',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PeopleNetworkPage()),
              );
            },
            icon: const Icon(Icons.forum_outlined),
          ),
          IconButton(
            tooltip: 'فعالیت من',
            onPressed: () async {
              await Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MyActivityPage()),
              );
              _reloadFeed();
            },
            icon: const Icon(Icons.folder_special_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openWrite,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 3,
        icon: const Icon(Icons.edit_outlined),
        label: Text(
          widget.isCouncil ? 'گفتگوی جدید' : 'نوشتن پست',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _reloadFeed,
        child: CustomScrollView(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const DialogueHeroBanner(
                      asset: DialogueAssets.bannerFeed,
                      title: 'گفتگوی مردم',
                      subtitle:
                          'مسائل محله و حوزه را مطرح کنید، گفتگو کنید و پیشنهادهای عمومی را دنبال کنید.',
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _searchCtrl,
                      textInputAction: TextInputAction.search,
                      onChanged: (v) {
                        setState(() {});
                        _onSearchChanged(v);
                      },
                      onSubmitted: (v) {
                        _debounce?.cancel();
                        _query = v.trim();
                        _reloadFeed();
                      },
                      decoration: InputDecoration(
                        hintText: 'جستجو در گفتگوها…',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  _debounce?.cancel();
                                  setState(() => _query = '');
                                  _reloadFeed();
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () async {
                        final res = await DistrictTopicFilterSheet.show(
                          context,
                          initialDistrict: _selectedDistrict ?? 'همهٔ حوزه‌ها',
                          initialTopicId: _topicId,
                          topics: _topics,
                        );
                        if (res != null && mounted) {
                          final rawDistrict = (res['district'] as String?)?.trim();
                          setState(() {
                            _selectedDistrict = (rawDistrict == null ||
                                    rawDistrict.isEmpty ||
                                    rawDistrict == 'همهٔ حوزه‌ها')
                                ? null
                                : rawDistrict;
                            _topicId = res['topicId'] as int?;
                          });
                          _reloadFeed();
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.place_outlined, size: 17, color: AppColors.primaryDark),
                            const SizedBox(width: 6),
                            Text(
                              _selectedDistrict ?? 'همهٔ حوزه‌ها',
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(width: 1, height: 14, color: AppColors.divider),
                            const SizedBox(width: 8),
                            const Icon(Icons.tag_rounded, size: 17, color: AppColors.primaryDark),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _topicId == null
                                    ? 'همهٔ موضوع‌ها'
                                    : _topics
                                        .where((t) => t.id == _topicId)
                                        .map((t) => t.title)
                                        .firstOrNull ??
                                        'همهٔ موضوع‌ها',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: AppColors.backgroundAccent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(Icons.tune_rounded, size: 16, color: AppColors.primaryDark),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 38,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          _TopicChip(
                            label: 'همه موضوعات',
                            selected: _topicId == null,
                            onTap: () {
                              setState(() => _topicId = null);
                              _reloadFeed();
                            },
                          ),
                          ..._topics.map(
                            (t) => _TopicChip(
                              label: t.title,
                              selected: _topicId == t.id,
                              onTap: () {
                                setState(() => _topicId = t.id);
                                _reloadFeed();
                              },
                            ),
                          ),
                        ],
                      ),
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
                          _TabPill(
                            label: 'همه',
                            selected: _tab == _FeedTab.all,
                            onTap: () {
                              setState(() => _tab = _FeedTab.all);
                              _reloadFeed();
                            },
                          ),
                          const SizedBox(width: 4),
                          _TabPill(
                            label: 'پیشنهادها',
                            selected: _tab == _FeedTab.suggestions,
                            onTap: () {
                              setState(() => _tab = _FeedTab.suggestions);
                              _reloadFeed();
                            },
                          ),
                          const SizedBox(width: 4),
                          _TabPill(
                            label: 'دنبال‌شده‌ها',
                            selected: _tab == _FeedTab.followed,
                            onTap: () {
                              setState(() => _tab = _FeedTab.followed);
                              _reloadFeed();
                            },
                          ),
                          const SizedBox(width: 4),
                          _TabPill(
                            label: 'فعالیت من',
                            selected: _tab == _FeedTab.mine,
                            onTap: () {
                              setState(() => _tab = _FeedTab.mine);
                              _reloadFeed();
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
            if (_loading)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (_error != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _bootstrap,
                          child: const Text('تلاش دوباره'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (_posts.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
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
                          child: const Icon(
                            Icons.forum_outlined,
                            size: 30,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'هنوز گفتگویی در این بخش نیست',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'می‌توانید اولین گفتگو یا پیشنهاد را با دیگران به اشتراک بگذارید.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                sliver: SliverList.separated(
                  itemCount: _posts.length + (_loadingMore ? 1 : 0),
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    if (index >= _posts.length) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primary,
                          ),
                        ),
                      );
                    }
                    final post = _posts[index];
                    return DialoguePostCard(
                      post: post,
                      onTap: () => _openDetail(post),
                      onSave: () => _toggleSave(post),
                      onVote: (optId) => _vote(post, optId),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TopicChip extends StatelessWidget {
  const _TopicChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => onTap(),
        selectedColor: AppColors.backgroundAccent,
        labelStyle: TextStyle(
          color: selected ? AppColors.primaryDark : AppColors.textSecondary,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          fontSize: 12.5,
        ),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
        ),
        backgroundColor: AppColors.surface,
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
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
              padding: const EdgeInsets.symmetric(vertical: 9),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: selected ? Colors.white : AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
