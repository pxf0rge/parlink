import 'dart:async';

import 'package:flutter/material.dart';
import 'package:parlink/core/constants/app_assets.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/semantics/app_semantics.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/app_cached_image.dart';
import 'package:parlink/core/widgets/verified_seal.dart';
import 'package:parlink/features/auth/data/auth_repository.dart';
import 'package:parlink/features/auth/data/auth_session_storage.dart';
import 'package:parlink/features/auth/domain/models/auth_models.dart';
import 'package:parlink/features/city_council/data/city_council_repository.dart';
import 'package:parlink/features/city_council/domain/council_models.dart';
import 'package:parlink/features/city_council/presentation/pages/council_member_detail_page.dart';
import 'package:parlink/features/representatives/data/representatives_repository.dart';
import 'package:parlink/features/representatives/domain/district_match.dart';
import 'package:parlink/features/representatives/domain/models/representative.dart';
import 'package:parlink/features/representatives/presentation/pages/representative_profile_page.dart';
import 'package:parlink/features/representatives/presentation/pages/representative_section_pages.dart';

enum SwitcherMode { parliament, council }

/// فهرست یکپارچه نمایندگان مجلس و اعضای شورای اسلامی شهر.
/// منطبق بر طراحی‌های گرافیکی و اسکرین‌شات‌های ماژول نماینده‌ها.
class RepresentativesPage extends StatefulWidget {
  const RepresentativesPage({
    super.key,
    this.initialProvince,
    this.initialMode = SwitcherMode.parliament,
    this.title,
    this.isPicker = false,
  });

  final String? initialProvince;
  final SwitcherMode initialMode;
  final String? title;
  final bool isPicker;

  static Future<void> openMyProvince(BuildContext context) async {
    final user = await AuthSessionStorage().readCachedUser();
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RepresentativesPage(
          initialProvince: user?.province,
        ),
      ),
    );
  }

  @override
  State<RepresentativesPage> createState() => _RepresentativesPageState();
}

class _RepresentativesPageState extends State<RepresentativesPage> {
  final _repRepo = RepresentativesRepository();
  final _councilRepo = CityCouncilRepository();
  final _authRepo = AuthRepository();
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  late SwitcherMode _mode;
  int _domainTabIndex = 0; // 0: حوزه/شهر من, 1: همه حوزه‌ها/شهرها, 2: دنبال‌شده‌ها
  AuthUser? _user;

  List<Representative> _repItems = [];
  List<CouncilMemberItem> _councilItems = [];
  List<String> _provinces = [];

  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  int _total = 0;
  int _repPage = 1;
  bool _repHasMore = true;

  String? _selectedProvince;
  final Set<String> _selectedTopics = {};
  String _sortOption = 'نام خانوادگی';

  // موضوعات پیش‌فرض برای فیلتر
  static const List<String> _availableTopics = [
    'اجتماعی',
    'اقتصادی',
    'آموزش',
    'سلامت',
    'محیط‌زیست',
    'فرهنگ',
    'عمران',
  ];

  String get _userLocationLabel => userLocationLabel(
        province: _user?.province,
        city: _user?.cityName,
      );

  bool get _hasLocation => hasUserLocation(
        provinceId: _user?.provinceId,
        province: _user?.province,
        cityId: _user?.cityId,
        city: _user?.cityName,
      );

  int get _activeFilterBadgeCount {
    var count = 0;
    if (_selectedProvince != null && _selectedProvince!.isNotEmpty) count++;
    count += _selectedTopics.length;
    if (_searchController.text.trim().isNotEmpty) count++;
    return count;
  }

  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _mode = widget.initialMode;
    _selectedProvince = widget.initialProvince;
    _searchController.addListener(() => setState(() {}));
    _scrollController.addListener(_onScroll);
    _bootstrap();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        _load(reset: true);
      }
    });
  }

  void _onScroll() {
    if (_mode != SwitcherMode.parliament) return;
    if (!_repHasMore || _loadingMore || _loading) return;
    if (_scrollController.position.pixels >
        _scrollController.position.maxScrollExtent - 300) {
      _load(reset: false);
    }
  }

  Future<void> _bootstrap() async {
    final user = await AuthSessionStorage().readCachedUser();
    if (mounted) setState(() => _user = user);

    try {
      final provinces = await _authRepo.fetchProvinces();
      if (mounted) {
        setState(() {
          _provinces = provinces.map((p) => p.name).toList()..sort();
        });
      }
    } catch (_) {}

    await _load(reset: true);
  }

  Future<void> _load({bool reset = false}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
        if (_mode == SwitcherMode.parliament) {
          _repPage = 1;
          _repItems = [];
          _repHasMore = true;
        } else {
          _councilItems = [];
        }
      });
    } else {
      setState(() => _loadingMore = true);
    }

    try {
      final query = _searchController.text.trim();

      if (_mode == SwitcherMode.parliament) {
        final provinceForApi = _domainTabIndex == 0
            ? (_user?.province?.trim().isNotEmpty == true
                ? _user!.province!.trim()
                : _selectedProvince)
            : _selectedProvince;

        final result = await _repRepo.fetchParlinkRepresentatives(
          page: _repPage,
          perPage: 40,
          query: query,
          province: provinceForApi,
        );

        if (!mounted) return;

        var items = result.items;
        if (_domainTabIndex == 0) {
          items = items.where(_canMessage).toList();
        } else if (_domainTabIndex == 2) {
          items = items.where((r) => r.isFollowing).toList();
        }

        // فیلتر موضوعات
        if (_selectedTopics.isNotEmpty) {
          items = items.where((r) {
            final topic = _getTopicForRep(r);
            return _selectedTopics.contains(topic);
          }).toList();
        }

        setState(() {
          _repItems = reset ? items : [..._repItems, ...items];
          _repHasMore = _domainTabIndex == 0 ? false : result.hasMore;
          _total = _domainTabIndex == 0 ? _repItems.length : result.total;
          _repPage = result.page + 1;
          _loading = false;
          _loadingMore = false;
        });
      } else {
        // شورای شهر
        final cityId = _domainTabIndex == 0 ? _user?.cityId : null;
        final list = await _councilRepo.fetchMembers(
          cityId: cityId,
          q: query.isEmpty ? null : query,
        );

        if (!mounted) return;

        var items = list;
        if (_domainTabIndex == 2) {
          items = items.where((m) => m.isFollowed).toList();
        }

        if (_selectedTopics.isNotEmpty) {
          items = items.where((m) {
            return _selectedTopics.any((t) => m.commission.contains(t));
          }).toList();
        }

        setState(() {
          _councilItems = items;
          _total = items.length;
          _loading = false;
          _loadingMore = false;
        });
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'بارگذاری اطلاعات ناموفق بود.';
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  bool _canMessage(Representative rep) => canMessageRepresentative(
        userProvinceId: _user?.provinceId,
        userProvince: _user?.province,
        userCityId: _user?.cityId,
        userCity: _user?.cityName,
        repProvinceId: rep.provinceId,
        repProvince: rep.provinceName,
        repCityId: rep.cityId,
        repCity: rep.cityName,
      );

  String _getTopicForRep(Representative rep) {
    final seed = rep.id > 0 ? rep.id : rep.fullName.hashCode.abs();
    return _availableTopics[seed % _availableTopics.length];
  }

  String _getAvatarChar(String fullName) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'پ';
    return parts.first.characters.first;
  }

  void _switchMode(SwitcherMode mode) {
    if (_mode == mode) return;
    setState(() {
      _mode = mode;
      _domainTabIndex = 0;
      _selectedTopics.clear();
      _selectedProvince = null;
    });
    _load(reset: true);
  }

  void _clearAllFilters() {
    setState(() {
      _searchController.clear();
      _selectedProvince = null;
      _selectedTopics.clear();
      _domainTabIndex = 1; // بازگشت به همه
    });
    _load(reset: true);
  }

  void _openDetail(Representative rep) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RepresentativeProfilePage(
          representative: rep,
          canMessage: _canMessage(rep),
        ),
      ),
    );
  }

  void _openCouncilDetail(CouncilMemberItem member) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CouncilMemberDetailPage(member: member),
      ),
    );
  }

  void _openOfficeChat(Representative rep) {
    if (!_canMessage(rep)) {
      _showDistrictOnlySnack();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RepresentativeOfficeChatPage(
          representativeName: rep.fullName,
          representativeId: rep.parlinkUserId ?? 0,
          representativePhotoUrl: rep.photoUrl,
        ),
      ),
    );
  }

  void _showDistrictOnlySnack() {
    final label = _userLocationLabel;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            label.isEmpty
                ? 'برای پیام به نماینده، ابتدا استان و شهر را در پروفایل تکمیل کنید.'
                : 'فقط می‌توانید به نمایندگان $label پیام دهید.',
          ),
        ),
      );
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return _FilterBottomSheet(
          provinces: _provinces,
          selectedProvince: _selectedProvince,
          selectedTopics: Set<String>.from(_selectedTopics),
          availableTopics: _availableTopics,
          sortOption: _sortOption,
          mode: _mode,
          onApply: (prov, topics, sort) {
            setState(() {
              _selectedProvince = prov;
              _selectedTopics
                ..clear()
                ..addAll(topics);
              _sortOption = sort;
            });
            _load(reset: true);
          },
          onClear: () {
            setState(() {
              _selectedProvince = null;
              _selectedTopics.clear();
            });
            _load(reset: true);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;
    final canPop = ModalRoute.of(context)?.canPop ?? false;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: RefreshIndicator(
          color: const Color(0xFF055B53),
          onRefresh: () => _load(reset: true),
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // هدر مینیمال
              SliverToBoxAdapter(
                child: _buildHeader(topPadding, canPop),
              ),

              // سوییچر دوگانه مجلس / شورای شهر
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: _buildDualSwitcher(),
                ),
              ),

              // نوار جستجو و دکمه فیلتر
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: _buildSearchAndFilterRow(),
                ),
              ),

              // تب‌های افقی دامنه (حوزه/شهر من، همه، دنبال‌شده‌ها)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: _buildDomainTabs(),
                ),
              ),

              // ردیف چیپ‌های فیلتر فعال (در صورت وجود)
              if (_activeFilterBadgeCount > 0)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: _buildActiveFilterChipsRow(),
                  ),
                ),

              // نوار خلاصه نتایج و مرتب‌سازی
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                  child: _buildSummaryAndSortRow(),
                ),
              ),

              // بدنه اسلایور (لیست کارت‌ها یا استیت خالی)
              ..._buildSliverContent(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(double topPadding, bool canPop) {
    final location = _userLocationLabel.isNotEmpty
        ? _userLocationLabel
        : (_mode == SwitcherMode.parliament ? 'تهران' : 'تهران');

    return Container(
      color: Colors.white,
      padding: EdgeInsets.fromLTRB(16, topPadding + 8, 16, 12),
      child: Row(
        children: [
          if (canPop)
            IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_forward_rounded, color: Color(0xFF0F2925)),
            ),
          // لوگوی سه‌بعدی پارلینک یا نشان گروهی
          Image.asset(
            AppAssets.parlinkLogo3d,
            height: 38,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => Image.asset(
              AppAssets.groupBadge3d,
              height: 38,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Icon(
                Icons.account_balance_rounded,
                color: Color(0xFF055B53),
                size: 32,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _mode == SwitcherMode.parliament ? 'نمایندگان' : 'اعضای شورا',
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F2925),
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(
                      _mode == SwitcherMode.parliament
                          ? 'حوزۀ شما: $location'
                          : 'شهر شما: $location',
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: _showFilterBottomSheet,
                      child: const Text(
                        'تغییر',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF055B53),
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDualSwitcher() {
    final isParl = _mode == SwitcherMode.parliament;
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white, width: 1.5),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              identifier: SemanticsIds.repScopeParliament,
              label: 'مجلس شورای اسلامی',
              button: true,
              selected: isParl,
              child: GestureDetector(
                onTap: () => _switchMode(SwitcherMode.parliament),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOutCubic,
                  decoration: BoxDecoration(
                    color: isParl ? const Color(0xFF055B53) : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'مجلس شورای اسلامی',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13,
                      fontWeight: isParl ? FontWeight.w800 : FontWeight.w600,
                      color: isParl ? Colors.white : const Color(0xFF0F2925),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Semantics(
              identifier: SemanticsIds.repScopeCouncil,
              label: 'شورای اسلامی شهر',
              button: true,
              selected: !isParl,
              child: GestureDetector(
                onTap: () => _switchMode(SwitcherMode.council),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOutCubic,
                  decoration: BoxDecoration(
                    color: !isParl ? const Color(0xFF055B53) : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'شورای اسلامی شهر',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13,
                      fontWeight: !isParl ? FontWeight.w800 : FontWeight.w600,
                      color: !isParl ? Colors.white : const Color(0xFF0F2925),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchAndFilterRow() {
    final hasSearch = _searchController.text.trim().isNotEmpty;
    final badgeCount = _activeFilterBadgeCount;

    return Row(
      children: [
        // کادر جستجو
        Expanded(
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Semantics(
              identifier: SemanticsIds.repSearchInput,
              label: _mode == SwitcherMode.parliament
                  ? 'جستجوی نام نماینده یا حوزۀ انتخابیه'
                  : 'جستجوی نام عضو یا شهر',
              textField: true,
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) {
                  _debounceTimer?.cancel();
                  _load(reset: true);
                },
                onChanged: _onSearchChanged,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  color: Color(0xFF0F2925),
                ),
                decoration: InputDecoration(
                  hintText: _mode == SwitcherMode.parliament
                      ? 'نام نماینده یا حوزۀ انتخابیه'
                      : 'نام عضو یا شهر',
                  hintStyle: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    color: Color(0xFF94A3B8),
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: Color(0xFF055B53),
                    size: 20,
                  ),
                  suffixIcon: hasSearch
                      ? Semantics(
                          identifier: SemanticsIds.repSearchClear,
                          label: 'پاک کردن جستجو',
                          button: true,
                          child: IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18, color: Color(0xFF64748B)),
                            onPressed: () {
                              _debounceTimer?.cancel();
                              _searchController.clear();
                              _load(reset: true);
                            },
                          ),
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        // دکمه فیلتر با نشانگر تعداد فیلتر فعال
        Stack(
          clipBehavior: Clip.none,
          children: [
            Semantics(
              identifier: SemanticsIds.repFilterButton,
              label: 'فیلترها',
              button: true,
              child: InkWell(
                onTap: _showFilterBottomSheet,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: const Icon(
                    Icons.tune_rounded,
                    color: Color(0xFF055B53),
                    size: 22,
                  ),
                ),
              ),
            ),
            if (badgeCount > 0)
              Positioned(
                top: -4,
                left: -4,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: const BoxDecoration(
                    color: Color(0xFF055B53),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    toPersianNumber(badgeCount),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildDomainTabs() {
    final tabs = _mode == SwitcherMode.parliament
        ? ['حوزۀ من', 'همۀ حوزه‌ها', 'دنبال‌شده‌ها']
        : ['شهر من', 'همۀ شهرها', 'دنبال‌شده‌ها'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (var i = 0; i < tabs.length; i++) ...[
            _DomainTabChip(
              label: tabs[i],
              selected: _domainTabIndex == i,
              onTap: () {
                if (_domainTabIndex == i) return;
                setState(() => _domainTabIndex = i);
                _load(reset: true);
              },
            ),
            if (i < tabs.length - 1) const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  Widget _buildActiveFilterChipsRow() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          if (_selectedProvince != null && _selectedProvince!.isNotEmpty)
            _ActiveChip(
              label: _selectedProvince!,
              onRemove: () {
                setState(() => _selectedProvince = null);
                _load(reset: true);
              },
            ),
          for (final topic in _selectedTopics) ...[
            const SizedBox(width: 6),
            _ActiveChip(
              label: topic,
              onRemove: () {
                setState(() => _selectedTopics.remove(topic));
                _load(reset: true);
              },
            ),
          ],
          if (_searchController.text.trim().isNotEmpty) ...[
            const SizedBox(width: 6),
            _ActiveChip(
              label: '«${_searchController.text.trim()}»',
              onRemove: () {
                _searchController.clear();
                _load(reset: true);
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryAndSortRow() {
    final countText = _mode == SwitcherMode.parliament
        ? '${toPersianNumber(_total)} نماینده یافت شد'
        : '${toPersianNumber(_total)} عضو شورا یافت شد';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          countText,
          style: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F2925),
          ),
        ),
        PopupMenuButton<String>(
          initialValue: _sortOption,
          onSelected: (val) {
            setState(() => _sortOption = val);
            _load(reset: true);
          },
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'مرتب‌سازی: $_sortOption',
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF64748B),
                ),
              ),
              const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Color(0xFF64748B)),
            ],
          ),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'نام خانوادگی', child: Text('نام خانوادگی')),
            PopupMenuItem(value: 'حوزه انتخابیه', child: Text('حوزه انتخابیه')),
          ],
        ),
      ],
    );
  }

  List<Widget> _buildSliverContent() {
    if (_loading) {
      return [
        const SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: CircularProgressIndicator(color: Color(0xFF055B53)),
          ),
        ),
      ];
    }

    if (_error != null && _total == 0) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.cloud_off_rounded, size: 48, color: Color(0xFF94A3B8)),
                  const SizedBox(height: 12),
                  Text(_error!, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => _load(reset: true),
                    style: FilledButton.styleFrom(backgroundColor: const Color(0xFF055B53)),
                    child: const Text('تلاش دوباره'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ];
    }

    final isEmpty = _mode == SwitcherMode.parliament ? _repItems.isEmpty : _councilItems.isEmpty;

    if (isEmpty) {
      return [
        SliverFillRemaining(
          hasScrollBody: false,
          child: _buildEmptyState(),
        ),
      ];
    }

    if (_mode == SwitcherMode.parliament) {
      return [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          sliver: SliverList.separated(
            itemCount: _repItems.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final rep = _repItems[index];
              final topic = _getTopicForRep(rep);
              return _RepresentativeCard(
                representative: rep,
                topic: topic,
                avatarChar: _getAvatarChar(rep.fullName),
                onOpen: () => _openDetail(rep),
                onSelectOffice: () {
                  if (widget.isPicker) {
                    Navigator.of(context).pop(rep);
                    return;
                  }
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('دفتر ${rep.fullName} به عنوان دفتر منتخب شما ذخیره شد.'),
                      backgroundColor: const Color(0xFF055B53),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  );
                },
              );
            },
          ),
        ),
        if (_loadingMore)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: 24),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF055B53))),
            ),
          ),
      ];
    } else {
      return [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          sliver: SliverList.separated(
            itemCount: _councilItems.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final member = _councilItems[index];
              return _CouncilCard(
                member: member,
                avatarChar: _getAvatarChar(member.fullName),
                onOpen: () => _openCouncilDetail(member),
                onSelectMember: () {
                  if (widget.isPicker) {
                    Navigator.of(context).pop(member);
                    return;
                  }
                  ScaffoldMessenger.of(context).hideCurrentSnackBar();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${member.fullName} به عنوان عضو منتخب شما ذخیره شد.'),
                      backgroundColor: const Color(0xFF055B53),
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ];
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              AppAssets.emptySearchMagnifier3d,
              width: 140,
              height: 140,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Icon(
                Icons.search_off_rounded,
                size: 72,
                color: Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'نتیجه‌ای پیدا نشد',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F2925),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'نام را کوتاه‌تر بنویسید یا فیلترها را تغییر دهید.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FilledButton(
                  onPressed: _clearAllFilters,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF055B53),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                  child: const Text('پاک‌کردن فیلترها'),
                ),
                if (_searchController.text.trim().isNotEmpty) ...[
                  const SizedBox(width: 10),
                  OutlinedButton(
                    onPressed: () {
                      _searchController.clear();
                      _load(reset: true);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF055B53),
                      side: const BorderSide(color: Color(0xFF055B53)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    child: const Text('پاک‌کردن جستجو'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// -------------------------------------------------------------
// کامپوننت‌های فرعی و ویجت‌های کارت و فیلتر
// -------------------------------------------------------------

class _DomainTabChip extends StatelessWidget {
  const _DomainTabChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFDCF5ED) : Colors.white,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected ? const Color(0xFF055B53) : const Color(0xFFE2E8F0),
              width: selected ? 1.5 : 1.0,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? const Color(0xFF055B53) : const Color(0xFF64748B),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActiveChip extends StatelessWidget {
  const _ActiveChip({
    required this.label,
    required this.onRemove,
  });

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFDCF5ED),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFF055B53).withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF055B53),
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: const Icon(Icons.close_rounded, size: 14, color: Color(0xFF055B53)),
          ),
        ],
      ),
    );
  }
}

Widget _buildMintAvatarSphere({
  required String char,
  String? photoUrl,
  double size = 66,
}) {
  final fallback = Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      image: DecorationImage(
        image: AssetImage(AppAssets.avatarSphereMint),
        fit: BoxFit.contain,
      ),
    ),
    child: Text(
      char,
      style: TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: size * 0.39,
        fontWeight: FontWeight.w900,
        color: const Color(0xFF055B53),
      ),
    ),
  );

  final cleanUrl = photoUrl?.trim();
  if (cleanUrl == null || cleanUrl.isEmpty) {
    return fallback;
  }

  return ClipOval(
    child: SizedBox(
      width: size,
      height: size,
      child: AppCachedNetworkImage(
        imageUrl: cleanUrl,
        width: size,
        height: size,
        fit: BoxFit.cover,
        placeholder: fallback,
        errorWidget: fallback,
      ),
    ),
  );
}

class _RepresentativeCard extends StatelessWidget {
  const _RepresentativeCard({
    required this.representative,
    required this.topic,
    required this.avatarChar,
    required this.onOpen,
    required this.onSelectOffice,
  });

  final Representative representative;
  final String topic;
  final String avatarChar;
  final VoidCallback onOpen;
  final VoidCallback onSelectOffice;

  @override
  Widget build(BuildContext context) {
    final district = representative.electoralDistrict ??
        representative.constituencyLabel ??
        (representative.provinceName != null ? 'حوزه ${representative.provinceName}' : 'حوزه نمونه');

    return Semantics(
      identifier: SemanticsIds.repCard(representative.id.toString()),
      label: 'نماینده ${representative.fullName}',
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D004D40),
              blurRadius: 14,
              offset: Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              // ستون اطلاعات راست
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            representative.fullName,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F2925),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const VerifiedSeal(size: 18),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'نمایندۀ $district',
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF64748B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    _buildTopicChip(topic),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // حباب سه‌بعدی سمت چپ با تک‌حرف نام خانوادگی
              _buildAvatarSphere(avatarChar, representative.photoUrl),
            ],
          ),
          const SizedBox(height: 14),
          // ردیف دکمه‌های اقدام
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: FilledButton.icon(
                    onPressed: onOpen,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF055B53),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.arrow_back_rounded, size: 16),
                    label: const Text(
                      'دیدن صفحه',
                      style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.w700, fontSize: 12.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: OutlinedButton.icon(
                    onPressed: onSelectOffice,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF055B53),
                      side: const BorderSide(color: Color(0xFF055B53), width: 1.2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.account_balance_outlined, size: 16),
                    label: const Text(
                      'انتخاب دفتر',
                      style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.w700, fontSize: 12.5),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

  Widget _buildAvatarSphere(String char, String? photoUrl) {
    return _buildMintAvatarSphere(char: char, photoUrl: photoUrl);
  }

  Widget _buildTopicChip(String topic) {
    final style = _getTopicStyle(topic);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: style.bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 13, color: style.text),
          const SizedBox(width: 4),
          Text(
            topic,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: style.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _CouncilCard extends StatelessWidget {
  const _CouncilCard({
    required this.member,
    required this.avatarChar,
    required this.onOpen,
    required this.onSelectMember,
  });

  final CouncilMemberItem member;
  final String avatarChar;
  final VoidCallback onOpen;
  final VoidCallback onSelectMember;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      identifier: 'council.card.${member.id}',
      label: 'عضو شورا ${member.fullName}',
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D004D40),
              blurRadius: 14,
              offset: Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
              // ستون اطلاعات راست
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            member.fullName,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F2925),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const VerifiedSeal(size: 18),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${member.role} • ${member.district}',
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF64748B),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    _buildTopicChip(member.commission),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              // حباب سه‌بعدی سمت چپ یا تصویر
              _buildMintAvatarSphere(
                char: avatarChar,
                photoUrl: member.fullPhotoUrl ?? member.photoUrl,
              ),
            ],
          ),
          const SizedBox(height: 14),
          // ردیف دکمه‌های اقدام
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: FilledButton.icon(
                    onPressed: onOpen,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF055B53),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.arrow_back_rounded, size: 16),
                    label: const Text(
                      'دیدن صفحه',
                      style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.w700, fontSize: 12.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: OutlinedButton.icon(
                    onPressed: onSelectMember,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF055B53),
                      side: const BorderSide(color: Color(0xFF055B53), width: 1.2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.person_pin_outlined, size: 16),
                    label: const Text(
                      'انتخاب عضو',
                      style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.w700, fontSize: 12.5),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

  Widget _buildTopicChip(String commission) {
    final style = _getTopicStyle(commission);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: style.bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 13, color: style.text),
          const SizedBox(width: 4),
          Text(
            commission,
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: style.text,
            ),
          ),
        ],
      ),
    );
  }
}

// استایل پاستلی موضوعات
({Color bg, Color text, IconData icon}) _getTopicStyle(String topic) {
  if (topic.contains('اجتماع')) {
    return (bg: const Color(0xFFE0F2FE), text: const Color(0xFF0369A1), icon: Icons.groups_rounded);
  }
  if (topic.contains('اقتصاد')) {
    return (bg: const Color(0xFFFEF3C7), text: const Color(0xFFB45309), icon: Icons.trending_up_rounded);
  }
  if (topic.contains('آموزش')) {
    return (bg: const Color(0xFFF3E8FF), text: const Color(0xFF7E22CE), icon: Icons.school_rounded);
  }
  if (topic.contains('سلامت') || topic.contains('بهداشت')) {
    return (bg: const Color(0xFFFEE2E2), text: const Color(0xFFBE123C), icon: Icons.health_and_safety_rounded);
  }
  if (topic.contains('زیست') || topic.contains('محیط')) {
    return (bg: const Color(0xFFDCFCE7), text: const Color(0xFF15803D), icon: Icons.eco_rounded);
  }
  if (topic.contains('فرهنگ') || topic.contains('هنر')) {
    return (bg: const Color(0xFFFFEDD5), text: const Color(0xFFC2410C), icon: Icons.palette_rounded);
  }
  if (topic.contains('عمران') || topic.contains('شهرساز') || topic.contains('حمل')) {
    return (bg: const Color(0xFFE2E8F0), text: const Color(0xFF334155), icon: Icons.location_city_rounded);
  }
  return (bg: const Color(0xFFE6F4F1), text: const Color(0xFF055B53), icon: Icons.tag_rounded);
}

// باتم‌شیت فیلتر پیشرفته
class _FilterBottomSheet extends StatefulWidget {
  const _FilterBottomSheet({
    required this.provinces,
    required this.selectedProvince,
    required this.selectedTopics,
    required this.availableTopics,
    required this.sortOption,
    required this.mode,
    required this.onApply,
    required this.onClear,
  });

  final List<String> provinces;
  final String? selectedProvince;
  final Set<String> selectedTopics;
  final List<String> availableTopics;
  final String sortOption;
  final SwitcherMode mode;
  final void Function(String? prov, Set<String> topics, String sort) onApply;
  final VoidCallback onClear;

  @override
  State<_FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<_FilterBottomSheet> {
  String? _prov;
  late Set<String> _topics;
  late String _sort;

  @override
  void initState() {
    super.initState();
    _prov = widget.selectedProvince;
    _topics = Set<String>.from(widget.selectedTopics);
    _sort = widget.sortOption;
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        margin: EdgeInsets.only(bottom: bottomInset),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // هندل بستن
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    widget.mode == SwitcherMode.parliament ? 'فیلتر نمایندگان' : 'فیلتر اعضای شورا',
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F2925),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 22, color: Color(0xFF64748B)),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // انتخاب استان
              const Text(
                'استان',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F2925),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String?>(
                    value: _prov,
                    isExpanded: true,
                    hint: const Text('همۀ استان‌ها'),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('همۀ استان‌ها'),
                      ),
                      ...widget.provinces.map(
                        (p) => DropdownMenuItem<String?>(
                          value: p,
                          child: Text(p),
                        ),
                      ),
                    ],
                    onChanged: (v) => setState(() => _prov = v),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // موضوع فعالیت
              const Text(
                'موضوع فعالیت',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F2925),
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'می‌توانید چند مورد را انتخاب کنید.',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 11.5,
                  color: Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.availableTopics.map((topic) {
                  final isSelected = _topics.contains(topic);
                  return FilterChip(
                    label: Text(topic),
                    selected: isSelected,
                    onSelected: (val) {
                      setState(() {
                        if (val) {
                          _topics.add(topic);
                        } else {
                          _topics.remove(topic);
                        }
                      });
                    },
                    backgroundColor: Colors.white,
                    selectedColor: const Color(0xFFDCF5ED),
                    checkmarkColor: const Color(0xFF055B53),
                    labelStyle: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                      color: isSelected ? const Color(0xFF055B53) : const Color(0xFF0F2925),
                    ),
                    side: BorderSide(
                      color: isSelected ? const Color(0xFF055B53) : const Color(0xFFE2E8F0),
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // مرتب‌سازی
              const Text(
                'مرتب‌سازی',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F2925),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _sort,
                    isExpanded: true,
                    items: const [
                      DropdownMenuItem(value: 'نام خانوادگی', child: Text('نام خانوادگی')),
                      DropdownMenuItem(value: 'حوزه انتخابیه', child: Text('حوزه انتخابیه')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _sort = v);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // دکمه اعمال فیلتر داینامیک
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: () {
                    widget.onApply(_prov, _topics, _sort);
                    Navigator.of(context).pop();
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF055B53),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                  child: const Text(
                    'اعمال فیلترها',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // دکمه پاک‌کردن فیلترها
              TextButton(
                onPressed: () {
                  widget.onClear();
                  Navigator.of(context).pop();
                },
                child: const Text(
                  'پاک‌کردن فیلترها',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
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
