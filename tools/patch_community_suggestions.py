import os

p = r'parlink/lib/features/community/presentation/pages/community_suggestions_page.dart'
with open(p, 'rb') as f:
    text = f.read().decode('utf-8')

is_crlf = '\r\n' in text
nl = '\r\n' if is_crlf else '\n'

def norm(s):
    return s.replace('\r\n', '\n').replace('\n', nl)

# 1. Imports
imp_target = norm("import 'package:parlink/features/suggestions/presentation/pages/create_suggestion_page.dart';")
imp_rep = norm("""import 'package:parlink/features/suggestions/presentation/pages/create_suggestion_page.dart';
import 'package:parlink/features/suggestions/data/suggestions_repository.dart';
import 'package:parlink/features/suggestions/domain/models/suggestion_models.dart';
import 'package:parlink/features/suggestions/presentation/pages/suggestion_timeline_page.dart';""")
assert imp_target in text, "imp_target not found"
text = text.replace(imp_target, imp_rep, 1)

# 2. State variables and loadMySuggestions
state_target = norm("""class _CommunitySuggestionsPageState extends State<CommunitySuggestionsPage> {
  final _searchController = TextEditingController();""")

state_rep = norm("""class _CommunitySuggestionsPageState extends State<CommunitySuggestionsPage> {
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
  }""")
assert state_target in text, "state_target not found"
text = text.replace(state_target, state_rep, 1)

# 3. initState
init_target = norm("""    WidgetsBinding.instance.addPostFrameCallback((_) {
      CommunityStore.instance.syncFromServer();
    });""")

init_rep = norm("""    WidgetsBinding.instance.addPostFrameCallback((_) {
      CommunityStore.instance.syncFromServer();
      _loadMySuggestions();
    });""")
assert init_target in text, "init_target not found"
text = text.replace(init_target, init_rep, 1)

# 4. Tab click
tab_target = norm("onTap: () => setState(() => _tabIndex = i),")
tab_rep = norm("""onTap: () {
                setState(() => _tabIndex = i);
                if (i == 1) _loadMySuggestions();
              },""")
assert tab_target in text, "tab_target not found"
text = text.replace(tab_target, tab_rep, 1)

# 5. RefreshIndicator around CustomScrollView
scroll_target = norm("""                    return CustomScrollView(
                      slivers: [""")
scroll_rep = norm("""                    return RefreshIndicator(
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
                        slivers: [""")
assert scroll_target in text, "scroll_target not found"
text = text.replace(scroll_target, scroll_rep, 1)

scroll_end_target = norm("""                        // ۵. بدنه محتوا
                        ..._buildCardsList(),
                      ],
                    );""")

scroll_end_rep = norm("""                        // ۵. بدنه محتوا
                        ..._buildCardsList(),
                      ],
                    ),
                  );""")
assert scroll_end_target in text, "scroll_end_target not found"
text = text.replace(scroll_end_target, scroll_end_rep, 1)

# 6. Tab 1 replacement with real suggestions
old_tab1 = norm("""    if (_tabIndex == 1) {
      // تب پیشنهادهای من (GAP-CS-005)
      return [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // ۱. کارت نیاز به توضیح شما
              _buildMyProposalCard(
                statusLabel: 'نیاز به توضیح شما',
                statusBg: const Color(0xFFFEF7E6),
                statusText: const Color(0xFFB45309),
                statusIcon: Icons.error_outline_rounded,
                title: 'کلاس‌های مهارت در ساعت عصر',
                meta: 'کد ۳۱۸۷ • دفتر مریم راد',
                desc: 'محل برگزاری و ساعت پیشنهادی را مشخص کنید.',
                footerNotice: 'هنوز منتشر نشده',
                actionLabel: 'تکمیل توضیح',
                isActionOutlined: true,
                onAction: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const CompleteExplanationPage(
                        suggestionId: '3187',
                        suggestionTitle: 'کلاس‌های مهارت در ساعت عصر',
                        officeQuestion: 'لطفاً محل‌های پیشنهادی خود را با جزئیات بیشتر مشخص کنید.',
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),

              // ۲. کارت پیش‌نویس
              _buildMyProposalCard(
                statusLabel: 'پیش‌نویس',
                statusBg: const Color(0xFFF1F5F9),
                statusText: const Color(0xFF475569),
                statusIcon: Icons.description_outlined,
                title: 'دسترسی ساده‌تر به متن قوانین',
                meta: 'فقط برای شما',
                desc: 'یادداشت‌ها و ایده‌های خود را تکمیل کنید.',
                actionLabel: 'ادامۀ نوشتن',
                onAction: _openCreateProposal,
              ),
              const SizedBox(height: 12),

              // ۳. کارت پاسخ دفتر منتشر شد
              _buildMyProposalCard(
                statusLabel: 'پاسخ دفتر منتشر شد',
                statusBg: const Color(0xFFE0F4EE),
                statusText: const Color(0xFF0F5B44),
                statusIcon: Icons.chat_bubble_outline_rounded,
                title: 'دسترسی بهتر به کلاس‌های آموزشی',
                meta: 'دفتر مریم راد',
                desc: 'پاسخ دفتر به پیشنهاد شما منتشر شده است.',
                actionLabel: 'دیدن پاسخ',
                onAction: () => _openDetail(context, 'sugg_mock_1'),
              ),
            ]),
          ),
        ),
      ];
    }""")

new_tab1 = norm("""    if (_tabIndex == 1) {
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
    }""")
assert old_tab1 in text, "old_tab1 not found"
text = text.replace(old_tab1, new_tab1, 1)

with open(p, 'wb') as f:
    f.write(text.encode('utf-8'))

print('Successfully patched community_suggestions_page.dart!')
