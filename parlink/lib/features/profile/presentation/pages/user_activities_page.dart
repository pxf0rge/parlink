import 'package:flutter/material.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/parlink_app_bar.dart';
import 'package:parlink/features/representatives/data/representatives_repository.dart';
import 'package:parlink/features/representatives/domain/models/rep_post.dart';
import 'package:parlink/features/representatives/presentation/pages/rep_post_detail_page.dart';
import 'package:parlink/features/suggestions/data/suggestions_repository.dart';
import 'package:parlink/features/suggestions/domain/models/suggestion_models.dart';
import 'package:parlink/features/suggestions/presentation/pages/suggestion_details_page.dart';

enum _ActivityFilter { all, liked, saved }

enum _ActivityKind {
  likedRepPost,
  savedRepPost,
  likedSuggestion,
  savedSuggestion,
}

class _ActivityEntry {
  const _ActivityEntry({
    required this.kind,
    this.repPost,
    this.suggestion,
  });

  final _ActivityKind kind;
  final RepPost? repPost;
  final Suggestion? suggestion;

  bool get isLike =>
      kind == _ActivityKind.likedRepPost ||
      kind == _ActivityKind.likedSuggestion;

  bool get isSave =>
      kind == _ActivityKind.savedRepPost ||
      kind == _ActivityKind.savedSuggestion;
}

/// صفحه فعالیت‌های کاربر (لایک‌ها و ذخیره‌های مطالب نماینده و پیشنهادها)
class UserActivitiesPage extends StatefulWidget {
  const UserActivitiesPage({super.key});

  @override
  State<UserActivitiesPage> createState() => _UserActivitiesPageState();
}

class _UserActivitiesPageState extends State<UserActivitiesPage> {
  final _suggestionsRepo = SuggestionsRepository();
  final _repRepo = RepresentativesRepository();

  bool _loading = true;
  String? _errorMessage;
  _ActivityFilter _filter = _ActivityFilter.all;
  List<_ActivityEntry> _entries = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        _suggestionsRepo.fetchSupported(),
        _suggestionsRepo.fetchSaved(),
        _repRepo.fetchFavorites(),
      ]);
      if (!mounted) return;

      final supportedSuggestions = results[0] as List<Suggestion>;
      final savedSuggestions = results[1] as List<Suggestion>;
      final repFavorites = results[2] as FavoritesResult;

      final entries = <_ActivityEntry>[
        for (final p in repFavorites.liked)
          _ActivityEntry(kind: _ActivityKind.likedRepPost, repPost: p),
        for (final p in repFavorites.saved)
          _ActivityEntry(kind: _ActivityKind.savedRepPost, repPost: p),
        for (final s in supportedSuggestions)
          _ActivityEntry(kind: _ActivityKind.likedSuggestion, suggestion: s),
        for (final s in savedSuggestions)
          _ActivityEntry(kind: _ActivityKind.savedSuggestion, suggestion: s),
      ];

      setState(() {
        _entries = entries;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            e is ApiException ? e.message : 'خطا در بارگذاری فعالیت‌ها.';
        _loading = false;
      });
    }
  }

  List<_ActivityEntry> get _filteredEntries => switch (_filter) {
        _ActivityFilter.all => _entries,
        _ActivityFilter.liked => _entries.where((e) => e.isLike).toList(),
        _ActivityFilter.saved => _entries.where((e) => e.isSave).toList(),
      };

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: parlinkAppBar(
          context,
          title: 'فعالیت‌های من',
        ),
        body: RefreshIndicator(
          onRefresh: _load,
          color: AppColors.primary,
          child: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded,
                  size: 48, color: Colors.redAccent),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  color: Colors.redAccent,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: const Text('تلاش مجدد'),
              ),
            ],
          ),
        ),
      );
    }

    final visible = _filteredEntries;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
          child: Row(
            children: [
              _FilterChipButton(
                label: 'همه (${toPersianNumber(_entries.length)})',
                selected: _filter == _ActivityFilter.all,
                onTap: () => setState(() => _filter = _ActivityFilter.all),
              ),
              const SizedBox(width: 8),
              _FilterChipButton(
                label:
                    'لایک‌ها (${toPersianNumber(_entries.where((e) => e.isLike).length)})',
                selected: _filter == _ActivityFilter.liked,
                onTap: () => setState(() => _filter = _ActivityFilter.liked),
              ),
              const SizedBox(width: 8),
              _FilterChipButton(
                label:
                    'ذخیره‌ها (${toPersianNumber(_entries.where((e) => e.isSave).length)})',
                selected: _filter == _ActivityFilter.saved,
                onTap: () => setState(() => _filter = _ActivityFilter.saved),
              ),
            ],
          ),
        ),
        Expanded(
          child: visible.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: const BoxDecoration(
                                color: Color(0xFFDCF5ED),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.volunteer_activism_outlined,
                                size: 36,
                                color: Color(0xFF0F5B44),
                              ),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'هنوز فعالیتی ثبت نشده است',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F2925),
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'مطالب نماینده و پیشنهادهایی که لایک یا ذخیره می‌کنید، اینجا نمایش داده می‌شوند.',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 12,
                                color: Color(0xFF64748B),
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              : ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  itemCount: visible.length,
                  itemBuilder: (context, index) {
                    final entry = visible[index];
                    if (entry.repPost != null) {
                      return _buildRepPostCard(entry.repPost!, entry.isSave);
                    }
                    return _buildSuggestionCard(
                        entry.suggestion!, entry.isSave);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildRepPostCard(RepPost post, bool isSave) {
    final title = (post.title ?? '').trim().isNotEmpty
        ? post.title!.trim()
        : (post.body.trim().isNotEmpty ? post.body.trim() : 'مطلب نماینده');
    final author = '${post.repFirstName ?? ''} ${post.repLastName ?? ''}'.trim();

    return _ActivityCardShell(
      typeBadge: isSave ? 'ذخیره‌شده · مطلب نماینده' : 'لایک‌شده · مطلب نماینده',
      badgeColor: isSave ? AppColors.primary : Colors.redAccent,
      badgeBg: isSave
          ? AppColors.primary.withValues(alpha: 0.1)
          : Colors.redAccent.withValues(alpha: 0.1),
      trailingLabel: author,
      title: title,
      subtitle: post.body.trim(),
      footerLeft: '${toPersianNumber(post.likeCount)} پسند',
      footerRight: post.isVideo ? 'ویدیو' : 'مطلب',
      onTap: () {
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
      },
    );
  }

  String _suggestionStatusLabel(SuggestionStatus status) => switch (status) {
        SuggestionStatus.pending => 'در انتظار بررسی',
        SuggestionStatus.underReview => 'در حال بررسی',
        SuggestionStatus.approved => 'تأییدشده',
        SuggestionStatus.rejected => 'ردشده',
        SuggestionStatus.published => 'منتشرشده',
        SuggestionStatus.archived => 'بایگانی‌شده',
      };

  Widget _buildSuggestionCard(Suggestion item, bool isSave) {
    return _ActivityCardShell(
      typeBadge: isSave ? 'ذخیره‌شده · پیشنهاد' : 'لایک‌شده · پیشنهاد',
      badgeColor: isSave ? AppColors.primary : const Color(0xFF0F5B44),
      badgeBg: const Color(0xFFDCF5ED),
      trailingLabel: item.authorName,
      title: item.title,
      subtitle: item.description,
      footerLeft: '${toPersianNumber(item.supportCount)} حمایت',
      footerRight: _suggestionStatusLabel(item.status),
      onTap: () {
        Navigator.of(context)
            .push(
              MaterialPageRoute(
                builder: (_) => SuggestionDetailsPage(suggestion: item),
              ),
            )
            .then((_) {
          if (mounted) _load();
        });
      },
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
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
      label: Text(
        label,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 12,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
        ),
      ),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: AppColors.primary.withValues(alpha: 0.15),
    );
  }
}

class _ActivityCardShell extends StatelessWidget {
  const _ActivityCardShell({
    required this.typeBadge,
    required this.badgeColor,
    required this.badgeBg,
    required this.trailingLabel,
    required this.title,
    required this.subtitle,
    required this.footerLeft,
    required this.footerRight,
    required this.onTap,
  });

  final String typeBadge;
  final Color badgeColor;
  final Color badgeBg;
  final String trailingLabel;
  final String title;
  final String subtitle;
  final String footerLeft;
  final String footerRight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        typeBadge,
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: badgeColor,
                        ),
                      ),
                    ),
                    const Spacer(),
                    if (trailingLabel.isNotEmpty)
                      Flexible(
                        child: Text(
                          trailingLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 11,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F2925),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      color: Color(0xFF475569),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      footerLeft,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF055B53),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      footerRight,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
