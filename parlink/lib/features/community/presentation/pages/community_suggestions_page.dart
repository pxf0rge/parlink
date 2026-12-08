import 'package:flutter/material.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/features/community/data/community_store.dart';
import 'package:parlink/features/community/domain/community_models.dart';
import 'package:parlink/features/community/presentation/pages/community_suggestion_detail_page.dart';
import 'package:parlink/features/suggestions/presentation/pages/complete_explanation_page.dart';
import 'package:parlink/features/suggestions/presentation/pages/create_suggestion_page.dart';
import 'package:parlink/features/suggestions/data/suggestions_repository.dart';
import 'package:parlink/features/suggestions/domain/models/suggestion_models.dart';
import 'package:parlink/features/suggestions/presentation/pages/suggestion_timeline_page.dart';

/// صفحه فید اصلی پیشنهادات مردمی (SCR-01)
class CommunitySuggestionsPage extends StatefulWidget {
  const CommunitySuggestionsPage({super.key});

  @override
  State<CommunitySuggestionsPage> createState() =>
      _CommunitySuggestionsPageState();
}

class _CommunitySuggestionsPageState extends State<CommunitySuggestionsPage> {
  final _searchController = TextEditingController();
  final _suggestionsRepo = SuggestionsRepository();
  List<Suggestion> _mySuggestions = [];
  bool _loadingMine = false;
  String? _mineError;

  Future<void> _loadMySuggestions() async {
    setState(() {
      _loadingMine = true;
      _mineError = null;
    });
    try {
      final list = await _suggestionsRepo.fetchMine();
      if (mounted) {
        setState(() {
          _mySuggestions = list;
          _loadingMine = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _mineError = 'خطا در دریافت پیشنهادهای شما.';
          _loadingMine = false;
        });
      }
    }
  }
  int _tabIndex = 0; // 0: همه, 1: پیشنهادهای من, 2: حمایت‌های من
  String _selectedDistrict = 'همۀ حوزه‌ها';
  String _selectedSort = 'تازه‌ترین';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      CommunityStore.instance.syncFromServer();
      _loadMySuggestions();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openDetail(BuildContext context, String id) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CommunitySuggestionDetailPage(suggestionId: id),
      ),
    );
  }

  void _openCreateProposal() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const CreateSuggestionPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: Padding(
            padding: const EdgeInsets.all(10),
            child: Image.asset(
              'assets/images/branding/parlink_logo.png',
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Icon(Icons.hub_rounded, color: Color(0xFF0F5B44)),
            ),
          ),
          centerTitle: true,
          title: const Text(
            'پیشنهادهای مردم',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F2925),
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListenableBuilder(
                  listenable: CommunityStore.instance,
                  builder: (context, _) {
                    return RefreshIndicator(
                      onRefresh: () async {
                        if (_tabIndex == 1) {
                          await _loadMySuggestions();
                        } else {
                          await CommunityStore.instance.syncFromServer();
                        }
                      },
                      color: const Color(0xFF0F5B44),
                      child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                        // ۱. بنر سه‌بعدی متناسب با تب فعال
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                            child: _buildHeroBanner(),
                          ),
                        ),

                        // ۲. فیلد جستجو
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            child: _buildSearchBar(),
                          ),
                        ),

                        // ۳. تب‌های سه‌گانه کپسولی (همه / پیشنهادهای من / حمایت‌های من)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: _buildSegmentedTabs(),
                          ),
                        ),

                        // ۴. نوار فیلتر حوزه و مرتب‌سازی در صورت قرارگیری در تب «همه»
                        if (_tabIndex == 0)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
                              child: _buildFilterAndSortRow(),
                            ),
                          ),

                        // ۵. بدنه محتوا
                        ..._buildCardsList(),
                      ],
                    ),
                  );
                  },
                ),
              ),

              // نوار شناور چسبان دکمه ثبت پیشنهاد تازه (GAP-CS-004)
              _buildFloatingCTA(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroBanner() {
    final isMyProposals = _tabIndex == 1;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: isMyProposals
              ? const [Color(0xFFFFF9EA), Color(0xFFE7F7F1)]
              : const [Color(0xFFEAFBF5), Color(0xFFF0FDF4)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isMyProposals ? const Color(0xFFFDE68A) : const Color(0xFFA3DEC9),
          width: 1,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(
        children: [
          // تصویرسازی سه‌بعدی
          Image.asset(
            isMyProposals
                ? 'assets/images/3d/sheets_bookmark_3d.webp'
                : 'assets/images/3d/lightbulb_bubbles_3d.webp',
            width: 76,
            height: 76,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => Icon(
              isMyProposals ? Icons.bookmark_rounded : Icons.lightbulb_rounded,
              size: 48,
              color: const Color(0xFF0F5B44),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isMyProposals ? 'ایده‌های شما، یک‌جا' : 'با هم، یک راه بهتر',
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0F2925),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isMyProposals
                      ? 'پیش‌نویس‌ها و پاسخ‌ها را دنبال کنید.'
                      : 'ایده بدهید، گفتگو کنید و نتیجه را ببینید.',
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: TextField(
        controller: _searchController,
        style: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 13,
          color: Color(0xFF0F2925),
        ),
        decoration: InputDecoration(
          hintText: _tabIndex == 1 ? 'جستجو در پیشنهادهای من' : 'جستجو در پیشنهادها',
          hintStyle: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12.5,
            color: Color(0xFF94A3B8),
          ),
          prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF0F5B44), size: 20),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18, color: Color(0xFF64748B)),
                  onPressed: () => _searchController.clear(),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      ),
    );
  }

  Widget _buildSegmentedTabs() {
    final tabs = ['همه', 'پیشنهادهای من', 'حمایت‌های من'];

    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(999),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          for (var i = 0; i < tabs.length; i++) ...[
            Expanded(
              child: GestureDetector(
                onTap: () {
                setState(() => _tabIndex = i);
                if (i == 1) _loadMySuggestions();
              },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: BoxDecoration(
                    color: _tabIndex == i ? const Color(0xFFE0F4EE) : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                    border: _tabIndex == i
                        ? Border.all(color: const Color(0xFFA3DEC9), width: 1.2)
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    tabs[i],
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12.5,
                      fontWeight: _tabIndex == i ? FontWeight.w800 : FontWeight.w600,
                      color: _tabIndex == i ? const Color(0xFF0F5B44) : const Color(0xFF475569),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFilterAndSortRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // دراپ‌داون انتخاب حوزه
        PopupMenuButton<String>(
          initialValue: _selectedDistrict,
          onSelected: (val) => setState(() => _selectedDistrict = val),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.filter_list_rounded, size: 16, color: Color(0xFF64748B)),
              const SizedBox(width: 4),
              Text(
                _selectedDistrict,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
              const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Color(0xFF64748B)),
            ],
          ),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'همۀ حوزه‌ها', child: Text('همۀ حوزه‌ها')),
            PopupMenuItem(value: 'حوزه تهران، ری، شمیرانات', child: Text('حوزه تهران، ری، شمیرانات')),
            PopupMenuItem(value: 'حوزه اصفهان', child: Text('حوزه اصفهان')),
            PopupMenuItem(value: 'حوزه مشهد و کلات', child: Text('حوزه مشهد و کلات')),
          ],
        ),

        // دراپ‌داون مرتب‌سازی
        PopupMenuButton<String>(
          initialValue: _selectedSort,
          onSelected: (val) => setState(() => _selectedSort = val),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'مرتب‌سازی: $_selectedSort',
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
              const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Color(0xFF64748B)),
            ],
          ),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'تازه‌ترین', child: Text('تازه‌ترین')),
            PopupMenuItem(value: 'بیشترین حمایت', child: Text('بیشترین حمایت')),
          ],
        ),
      ],
    );
  }

  List<Widget> _buildCardsList() {
    final query = _searchController.text.trim();

    if (_tabIndex == 1) {
      if (_loadingMine && _mySuggestions.isEmpty) {
        return [
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: CircularProgressIndicator(color: Color(0xFF0F5B44)),
            ),
          ),
        ];
      }

      if (_mineError != null && _mySuggestions.isEmpty) {
        return [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline_rounded, color: Color(0xFFDC2626), size: 40),
                  const SizedBox(height: 8),
                  Text(_mineError!, style: const TextStyle(fontFamily: 'Vazirmatn', color: Color(0xFF64748B))),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _loadMySuggestions,
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0F5B44)),
                    child: const Text('تلاش مجدد', style: TextStyle(fontFamily: 'Vazirmatn')),
                  ),
                ],
              ),
            ),
          ),
        ];
      }

      var items = _mySuggestions;
      if (query.isNotEmpty) {
        items = items.where((s) => s.title.contains(query) || s.description.contains(query)).toList();
      }

      if (items.isEmpty) {
        return [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset(
                      'assets/images/3d/hero_lightbulb_burst.png',
                      width: 90,
                      height: 90,
                      errorBuilder: (_, __, ___) => const Icon(Icons.lightbulb_outline_rounded, size: 50, color: Color(0xFF0F5B44)),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'هنوز پیشنهادی ثبت نکرده‌اید',
                      style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF0F2925)),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'پیشنهادهای شما مستقیماً به دفتر نماینده یا شورای شهر ارسال می‌شوند.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5, color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _openCreateProposal,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0F5B44),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('ثبت پیشنهاد تازه', style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ];
      }

      return [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          sliver: SliverList.separated(
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final s = items[index];
              final isClarificationNeeded = s.clarificationRequested && s.clarificationAnswer == null;
              final hasOfficialResponse = s.officialResponse != null && s.officialResponse!.trim().isNotEmpty;

              String statusLabel = 'در حال بررسی';
              Color statusBg = const Color(0xFFF1F5F9);
              Color statusText = const Color(0xFF475569);
              IconData statusIcon = Icons.schedule_rounded;
              String actionLabel = 'پیگیری مسیر بررسی';
              bool isActionOutlined = false;

              VoidCallback onAction = () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => SuggestionTimelinePage(
                      suggestion: s,
                      suggestionId: s.id,
                      title: s.title,
                      code: s.id,
                      officeName: s.targetOfficeName,
                    ),
                  ),
                );
              };

              if (isClarificationNeeded) {
                statusLabel = 'نیاز به توضیح شما';
                statusBg = const Color(0xFFFEF7E6);
                statusText = const Color(0xFFB45309);
                statusIcon = Icons.error_outline_rounded;
                actionLabel = 'تکمیل توضیح';
                isActionOutlined = true;
                onAction = () async {
                  final updated = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => CompleteExplanationPage(
                        suggestion: s,
                        suggestionId: s.id,
                        suggestionTitle: s.title,
                        officeQuestion: s.clarificationQuestion,
                      ),
                    ),
                  );
                  if (updated == true) {
                    _loadMySuggestions();
                  }
                };
              } else if (hasOfficialResponse) {
                statusLabel = 'پاسخ دفتر ثبت شد';
                statusBg = const Color(0xFFE0F4EE);
                statusText = const Color(0xFF0F5B44);
                statusIcon = Icons.mark_email_read_rounded;
                actionLabel = 'مشاهده پاسخ دفتر';
                isActionOutlined = false;
              } else if (s.status == SuggestionStatus.published) {
                statusLabel = 'منتشر شده';
                statusBg = const Color(0xFFDCF5ED);
                statusText = const Color(0xFF0F5B44);
                statusIcon = Icons.check_circle_outline_rounded;
              }

              final metaText = 'کد ${PersianDigits.toPersian(s.id)} • ${s.targetOfficeName ?? 'دفتر نماینده'}';
              final footerNotice = s.publishToPeopleNetwork ? 'منتشر در شبکه مردمی' : 'فقط دفتر';

              return _buildMyProposalCard(
                statusLabel: statusLabel,
                statusBg: statusBg,
                statusText: statusText,
                statusIcon: statusIcon,
                title: s.title,
                meta: metaText,
                desc: s.description,
                footerNotice: footerNotice,
                actionLabel: actionLabel,
                isActionOutlined: isActionOutlined,
                onAction: onAction,
              );
            },
          ),
        ),
      ];
    }

    // تب همه یا حمایت‌های من
    var items = CommunityStore.instance.suggestions;
    if (_tabIndex == 2) {
      items = items.where((s) => s.supportedByMe).toList();
    }
    if (query.isNotEmpty) {
      items = items.where((s) => s.title.contains(query) || s.description.contains(query)).toList();
    }

    if (items.isEmpty) {
      return [
        const SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Text(
                'پیشنهادی یافت نشد.',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  color: Color(0xFF64748B),
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        sliver: SliverList.separated(
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final s = items[index];
            return _buildPublicProposalCard(s);
          },
        ),
      ),
    ];
  }

  Widget _buildPublicProposalCard(CommunitySuggestion s) {
    return InkWell(
      onTap: () => _openDetail(context, s.id),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x06000000),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // سطر نویسنده و تاریخ
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE0F4EE),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    s.authorName.isNotEmpty ? s.authorName.characters.first : 'ع',
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F5B44),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  s.authorName.isNotEmpty ? s.authorName : 'علی رضایی',
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F2925),
                  ),
                ),
                const Spacer(),
                Text(
                  'حوزۀ نمونه • ${PersianDigits.toPersian(7)} مهر',
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // عنوان و دسته‌بندی
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF7E6),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          s.category.isNotEmpty ? s.category : 'بهبود خدمات عمومی',
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF8D5906),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s.title,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F2925),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Image.asset(
                  'assets/images/3d/book_stack_3d.webp',
                  width: 52,
                  height: 52,
                  fit: BoxFit.contain,
                  errorBuilder: (_, _, _) => const Icon(Icons.menu_book_rounded, size: 36, color: Color(0xFF0F5B44)),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // خلاصه متن پیشنهاد
            Text(
              s.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                color: Color(0xFF64748B),
                height: 1.45,
              ),
            ),
            const SizedBox(height: 12),

            // وضعیت بررسی دفتر و آمار حمایت
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.schedule_rounded, size: 12, color: Color(0xFF334155)),
                      SizedBox(width: 4),
                      Text(
                        'در حال بررسی دفتر',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF334155),
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Row(
                  children: [
                    const Icon(Icons.favorite_rounded, size: 14, color: Color(0xFF0F5B44)),
                    const SizedBox(width: 4),
                    Text(
                      '${PersianDigits.toPersian(s.supportCount)} حمایت',
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F5B44),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMyProposalCard({
    required String statusLabel,
    required Color statusBg,
    required Color statusText,
    required IconData statusIcon,
    required String title,
    required String meta,
    required String desc,
    String? footerNotice,
    required String actionLabel,
    bool isActionOutlined = false,
    required VoidCallback onAction,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 13, color: statusText),
                    const SizedBox(width: 4),
                    Text(
                      statusLabel,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: statusText,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.more_horiz_rounded, size: 20, color: Color(0xFF94A3B8)),
                onPressed: () {},
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F2925),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            meta,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11.5,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            desc,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12.5,
              color: Color(0xFF334155),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (footerNotice != null)
                Row(
                  children: [
                    const Icon(Icons.schedule_rounded, size: 14, color: Color(0xFF94A3B8)),
                    const SizedBox(width: 4),
                    Text(
                      footerNotice,
                      style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 11, color: Color(0xFF94A3B8)),
                    ),
                  ],
                )
              else
                const SizedBox.shrink(),
              if (isActionOutlined)
                OutlinedButton.icon(
                  onPressed: onAction,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0F5B44),
                    side: const BorderSide(color: Color(0xFF0F5B44), width: 1.2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  ),
                  icon: const Icon(Icons.chevron_left_rounded, size: 18),
                  label: Text(
                    actionLabel,
                    style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                )
              else
                TextButton.icon(
                  onPressed: onAction,
                  icon: const Icon(Icons.chevron_left_rounded, size: 18, color: Color(0xFF0F5B44)),
                  label: Text(
                    actionLabel,
                    style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF0F5B44)),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingCTA() {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: SizedBox(
        width: double.infinity,
        height: 50,
        child: FilledButton.icon(
          onPressed: _openCreateProposal,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF0F5B44),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
          label: const Text(
            '+ ثبت پیشنهاد تازه',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}
