import 'package:flutter/material.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/features/community/data/community_store.dart';
import 'package:parlink/features/community/domain/community_models.dart';
import 'package:parlink/features/community/presentation/pages/proposal_discussion_page.dart';
import 'package:parlink/features/suggestions/presentation/pages/suggestion_timeline_page.dart';

/// صفحه جزئیات پیشنهاد مردمی (SCR-02)
class CommunitySuggestionDetailPage extends StatefulWidget {
  const CommunitySuggestionDetailPage({
    required this.suggestionId,
    super.key,
  });

  final String suggestionId;

  @override
  State<CommunitySuggestionDetailPage> createState() =>
      _CommunitySuggestionDetailPageState();
}

class _CommunitySuggestionDetailPageState
    extends State<CommunitySuggestionDetailPage> {
  bool _isBookmarked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      CommunityStore.instance.refreshDetail(widget.suggestionId);
    });
  }

  void _share(CommunitySuggestion s) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('پیوند پیشنهاد «${s.title}» کپی شد.'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF0F5B44),
      ),
    );
  }

  void _toggleBookmark() {
    setState(() => _isBookmarked = !_isBookmarked);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_isBookmarked ? 'به نشان‌شده‌ها افزوده شد.' : 'از نشان‌شده‌ها حذف شد.'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  ({String problem, String solution}) _parseProblemSolution(String desc) {
    if (desc.contains('مسئله:') || desc.contains('راه‌حل پیشنهادی:')) {
      final parts = desc.split('راه‌حل پیشنهادی:');
      final prob = parts.first.replaceAll('مسئله:', '').trim();
      final sol = parts.length > 1 ? parts[1].trim() : '';
      return (
        problem: prob.isNotEmpty ? prob : desc,
        solution: sol.isNotEmpty ? sol : 'طرح اجرای آزمایشی و ارزیابی نتایج در بازه ۶ ماهه.',
      );
    }
    return (
      problem: desc,
      solution: 'برگزاری دوره‌های آزمایشی و تنظیم زمان‌بندی مناسب جهت استفاده عموم شهروندان.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: ListenableBuilder(
        listenable: CommunityStore.instance,
        builder: (context, _) {
          final store = CommunityStore.instance;
          final suggestion = store.byId(widget.suggestionId);

          if (suggestion == null) {
            return Scaffold(
              backgroundColor: const Color(0xFFF8FAFC),
              appBar: AppBar(
                title: const Text('پیشنهاد'),
                leading: IconButton(
                  icon: const Icon(Icons.arrow_forward_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              body: const Center(child: Text('این پیشنهاد یافت نشد.')),
            );
          }

          final parsed = _parseProblemSolution(suggestion.description);
          final authorInitial = suggestion.authorName.isNotEmpty
              ? suggestion.authorName.characters.first
              : 'ع';

          return Scaffold(
            backgroundColor: const Color(0xFFF8FAFC),
            appBar: AppBar(
              backgroundColor: Colors.white,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.arrow_forward_rounded, color: Color(0xFF0F2925)),
                onPressed: () => Navigator.of(context).pop(),
              ),
              centerTitle: true,
              title: const Text(
                'جزئیات پیشنهاد',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F2925),
                ),
              ),
              actions: [
                IconButton(
                  icon: Icon(
                    _isBookmarked ? Icons.bookmark_rounded : Icons.bookmark_outline_rounded,
                    color: const Color(0xFF0F5B44),
                  ),
                  onPressed: _toggleBookmark,
                ),
                IconButton(
                  icon: const Icon(Icons.share_outlined, color: Color(0xFF64748B)),
                  onPressed: () => _share(suggestion),
                ),
              ],
            ),
            body: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                          // ۱. سربرگ اطلاعات نویسنده
                          _buildAuthorHeader(suggestion, authorInitial),
                          const SizedBox(height: 12),

                          // ۲. چیپ موضوع
                          Align(
                            alignment: Alignment.centerRight,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFEF7E6),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.account_balance_outlined, size: 14, color: Color(0xFF8D5906)),
                                  const SizedBox(width: 6),
                                  Text(
                                    suggestion.category.isNotEmpty ? suggestion.category : 'بهبود خدمات عمومی',
                                    style: const TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF8D5906),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),

                          // ۳. بخش هیرو: تصویرسازی ۳بعدی کتاب‌ها و عنوان
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Image.asset(
                                'assets/images/3d/book_stack_3d.webp',
                                width: 90,
                                height: 75,
                                fit: BoxFit.contain,
                                errorBuilder: (_, _, _) => const Icon(Icons.menu_book_rounded, size: 50, color: Color(0xFF0F5B44)),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  suggestion.title,
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF0F2925),
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // ۴. کارت محتوای ساختاریافته (مسئله چیست؟ / راه پیشنهادی)
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x06000000),
                                  blurRadius: 10,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'مسئله چیست؟',
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0F2925),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  parsed.problem,
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 13,
                                    color: Color(0xFF334155),
                                    height: 1.5,
                                  ),
                                ),
                                const Divider(height: 24, color: Color(0xFFF1F5F9)),
                                const Text(
                                  'راه پیشنهادی',
                                  style: TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0F2925),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  parsed.solution,
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 13,
                                    color: Color(0xFF334155),
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // ۵. کارت وضعیت بررسی و ارجاع با تصویر ۳بعدی ساعت پرونده
                          _buildReviewStatusCard(context),
                          const SizedBox(height: 12),

                          // ۶. سلب مسئولیت حقوقی
                          const Row(
                            children: [
                              Icon(Icons.info_outline_rounded, size: 14, color: Color(0xFF64748B)),
                              SizedBox(width: 6),
                              Text(
                                'انتشار پیشنهاد به معنی پذیرش آن نیست.',
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 11,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          // ۷. نوار آمار (تعداد حمایت‌ها و نظرات)
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: const Color(0xFFE2E8F0)),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.people_alt_outlined, size: 18, color: Color(0xFF0F5B44)),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${PersianDigits.toPersian(suggestion.supportCount)} نفر حمایت کرده‌اند',
                                        style: const TextStyle(
                                          fontFamily: 'Vazirmatn',
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF0F2925),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: const Color(0xFFE2E8F0)),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.chat_bubble_outline_rounded, size: 18, color: Color(0xFF64748B)),
                                      const SizedBox(width: 8),
                                      Text(
                                        '${PersianDigits.toPersian(suggestion.comments.length > 0 ? suggestion.comments.length : 12)} نظر',
                                        style: const TextStyle(
                                          fontFamily: 'Vazirmatn',
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF0F2925),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // نوار دکمه‌های پایینی چسبان درون SafeArea مستقل
                  SafeArea(
                    top: false,
                    child: _buildStickyActions(context, suggestion, store),
                  ),
                ],
              ),
            );
          },
        ),
      );
  }

  Widget _buildAuthorHeader(CommunitySuggestion suggestion, String initial) {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: Color(0xFFE0F4EE),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            initial,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F5B44),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              suggestion.authorName.isNotEmpty ? suggestion.authorName : 'علی رضایی',
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F2925),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'حوزۀ نمونه • ${PersianDigits.toPersian(7)} مهر ۱۴۰۵',
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11.5,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildReviewStatusCard(BuildContext context) {
    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const SuggestionTimelinePage(),
          ),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFEAFBF5),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFA3DEC9)),
        ),
        child: Row(
          children: [
            Image.asset(
              'assets/images/3d/status_doc_clock_3d.webp',
              width: 50,
              height: 50,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Icon(Icons.assignment_outlined, size: 36, color: Color(0xFF0F5B44)),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'وضعیت بررسی: در حال بررسی دفتر',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F5B44),
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'دفتر مریم راد',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11.5,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ),
            ),
            const Row(
              children: [
                Text(
                  'دیدن مسیر و پاسخ‌ها',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F5B44),
                  ),
                ),
                Icon(Icons.chevron_left_rounded, size: 18, color: Color(0xFF0F5B44)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStickyActions(
    BuildContext context,
    CommunitySuggestion suggestion,
    CommunityStore store,
  ) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
        boxShadow: [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 8,
            offset: Offset(0, -3),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ProposalDiscussionPage(
                            proposalTitle: suggestion.title,
                            supportCount: suggestion.supportCount,
                            isSupported: suggestion.supportedByMe,
                            suggestion: suggestion,
                          ),
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF0F5B44),
                      side: const BorderSide(color: Color(0xFF0F5B44), width: 1.2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                    label: const Text(
                      'ورود به گفتگو',
                      style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: () => store.toggleSupport(suggestion.id),
                    style: FilledButton.styleFrom(
                      backgroundColor: suggestion.supportedByMe ? const Color(0xFF0A3D2E) : const Color(0xFF0F5B44),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: Icon(
                      suggestion.supportedByMe ? Icons.favorite_rounded : Icons.volunteer_activism_rounded,
                      size: 18,
                    ),
                    label: Text(
                      suggestion.supportedByMe ? 'حمایت کرده‌اید' : 'حمایت می‌کنم',
                      style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'هر نفر یک حمایت؛ هر زمان قابل برداشتن است.',
            style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11, color: Color(0xFF94A3B8)),
          ),
        ],
      ),
    );
  }
}
