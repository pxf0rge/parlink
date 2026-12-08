import 'package:flutter/material.dart';
import 'package:parlink/core/constants/app_assets.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/features/city_council/presentation/pages/city_council_page.dart';
import 'package:parlink/features/city_council/presentation/pages/city_resolutions_page.dart';
import 'package:parlink/features/city_council/presentation/pages/council_members_page.dart';
import 'package:parlink/features/city_council/presentation/pages/council_suggestions_page.dart';
import 'package:parlink/features/city_council/presentation/pages/create_council_suggestion_page.dart';
import 'package:parlink/features/city_council/presentation/pages/my_council_member_page.dart';
import 'package:parlink/features/community/presentation/pages/community_suggestions_page.dart';
import 'package:parlink/features/home/data/home_cache.dart';
import 'package:parlink/features/home/data/home_repository.dart';
import 'package:parlink/features/home/presentation/models/home_models.dart';
import 'package:parlink/features/home/presentation/widgets/home_profile_summary.dart';
import 'package:parlink/features/home/presentation/widgets/home_sections.dart';
import 'package:parlink/features/law_game/presentation/shell/law_game_entry_route.dart';
import 'package:parlink/features/laws/presentation/pages/law_ai_page.dart';
import 'package:parlink/features/laws/presentation/pages/laws_page.dart';
import 'package:parlink/features/media/presentation/pages/media_hub_page.dart';
import 'package:parlink/features/notifications/data/notifications_store.dart';
import 'package:parlink/features/notifications/presentation/pages/notifications_page.dart';
import 'package:parlink/features/parliament/presentation/pages/parliament_page.dart';
import 'package:parlink/features/people_network/presentation/pages/people_dialogue_page.dart';
import 'package:parlink/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:parlink/features/representatives/presentation/pages/representatives_page.dart';
import 'package:parlink/features/rewards/data/points_store.dart';
import 'package:parlink/features/suggestions/presentation/pages/create_suggestion_page.dart';
import 'package:parlink/features/support/presentation/pages/support_hub_page.dart';
import 'package:parlink/features/tracking/presentation/pages/tracking_hub_page.dart';
import 'package:parlink/features/meetings/presentation/pages/my_meetings_page.dart';
import 'package:parlink/features/profile/presentation/pages/interests_page.dart';
import 'package:parlink/features/home/presentation/widgets/home_interest_section.dart';
import 'package:parlink/features/sharaf/sharaf_routes.dart';
import 'package:parlink/features/virtual_session/presentation/pages/virtual_sessions_feed_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _repository = HomeRepository();
  HomePayload? _home;
  bool _loading = true;
  String? _error;
  HomeCivicScope _scope = HomeCivicScope.majlis;

  @override
  void initState() {
    super.initState();
    final cached = HomeCache.take();
    if (cached != null) {
      _home = cached;
      _loading = false;
    }
    _loadHome(showLoading: cached == null);
    NotificationsStore.instance.ensureLoaded();
  }

  List<QuickAccessItem> _featureGrid() {
    final isCouncil = _scope == HomeCivicScope.cityCouncil;
    return [
      QuickAccessItem(
        id: 'my_representative',
        title: isCouncil ? 'عضو شورای من' : 'نماینده من',
        subtitle: '',
        icon: ParlinkIcons.people,
        accent: AppColors.moduleTeal,
        route: 'my_representative',
      ),
      QuickAccessItem(
        id: 'tracking',
        title: 'پیگیری‌های من',
        subtitle: '',
        icon: ParlinkIcons.followUp,
        accent: AppColors.moduleAmber,
        route: 'tracking',
      ),
      QuickAccessItem(
        id: 'laws',
        title: isCouncil ? 'مصوبات شهر' : 'قوانین مصوب',
        subtitle: '',
        icon: ParlinkIcons.book,
        accent: AppColors.moduleIndigo,
        route: 'laws',
      ),
      QuickAccessItem(
        id: 'reps',
        title: isCouncil ? 'اعضای شورا' : 'نماینده‌ها',
        subtitle: '',
        icon: ParlinkIcons.people,
        accent: AppColors.moduleViolet,
        route: 'representatives',
      ),
      QuickAccessItem(
        id: 'law_game',
        title: 'بازی قوانین',
        subtitle: '',
        icon: ParlinkIcons.book,
        accent: AppColors.moduleIndigo,
        route: 'law_game',
      ),
      QuickAccessItem(
        id: 'people_network',
        title: isCouncil ? 'گفتگوی محله' : 'شبکه افراد',
        subtitle: '',
        icon: ParlinkIcons.participate,
        accent: AppColors.moduleGreen,
        route: 'people_network',
      ),
      QuickAccessItem(
        id: 'community_suggestions',
        title: isCouncil ? 'پیشنهادهای شهر' : 'پیشنهادهای مردمی',
        subtitle: '',
        icon: ParlinkIcons.lamp,
        accent: AppColors.moduleOrange,
        route: isCouncil ? 'council_suggestions' : 'community_suggestions',
      ),
      QuickAccessItem(
        id: 'virtual_session',
        title: isCouncil ? 'جلسه‌های مجازی شورا' : 'جلسه‌های مجازی',
        subtitle: '',
        icon: ParlinkIcons.video,
        accent: AppColors.moduleSky,
        route: 'virtual_session',
      ),
      QuickAccessItem(
        id: 'sharaf_hub',
        title: 'پارلینک شرف',
        subtitle: '',
        icon: ParlinkIcons.award,
        accent: AppColors.primaryDark,
        route: 'sharaf',
      ),
    ];
  }

  Future<void> _loadHome({bool showLoading = true}) async {
    if (showLoading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    } else {
      setState(() => _error = null);
    }
    try {
      final home = await _repository.fetchHome();
      if (!mounted) return;
      PointsStore.instance.applyFromHome(
        balance: home.pointsBalance,
        badgeCount: home.badgeCount,
        lifetimeEarned: home.lifetimeEarned,
      );
      setState(() {
        _home = home;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (error.code == 'UNAUTHORIZED') {
        return;
      }
      if (!mounted) return;
      if (_home == null) {
        setState(() {
          _error = error.message;
          _loading = false;
        });
      }
    } on Object catch (_) {
      if (!mounted) return;
      if (_home == null) {
        setState(() {
          _error = 'بارگذاری خانه ناموفق بود.';
          _loading = false;
        });
      }
    }
  }

  int? get _currentCityId => _home?.profile.cityId;

  void _openRoute(String route) {
    final isCouncil = _scope == HomeCivicScope.cityCouncil;
    switch (route) {
      case 'council_suggestions/create':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => CreateCouncilSuggestionPage(cityId: _currentCityId),
          ),
        );
      case 'council_suggestions':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => CouncilSuggestionsPage(cityId: _currentCityId),
          ),
        );
      case 'suggestions/create':
      case 'suggestion':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => isCouncil
                ? CreateCouncilSuggestionPage(cityId: _currentCityId)
                : const CreateSuggestionPage(),
          ),
        );
      case 'law_game':
        LawGameEntryRoute.open(context);
      case 'law_ai':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const LawAiPage()),
        );
      case 'law':
      case 'laws':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => isCouncil
                ? CityResolutionsPage(cityId: _currentCityId)
                : const LawsPage(),
          ),
        );
      case 'parliament':
      case 'majles':
      case 'city_council':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => isCouncil || route == 'city_council'
                ? CityCouncilPage(cityId: _currentCityId)
                : const ParliamentPage(),
          ),
        );
      case 'people_network':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PeopleDialoguePage(
              isCouncil: isCouncil,
              cityId: _currentCityId,
            ),
          ),
        );
      case 'community_suggestions':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => isCouncil
                ? CouncilSuggestionsPage(cityId: _currentCityId)
                : const CommunitySuggestionsPage(),
          ),
        );
      case 'media':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const MediaHubPage()),
        );
      case 'support':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const SupportHubPage()),
        );
      case 'tracking':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const TrackingHubPage()),
        );
      case 'representatives':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => isCouncil
                ? CouncilMembersPage(cityId: _currentCityId)
                : const RepresentativesPage(),
          ),
        );
      case 'my_representative':
      case 'my_rep':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => isCouncil
                ? MyCouncilMemberPage(cityId: _currentCityId)
                : const RepresentativesPage(),
          ),
        );
      case 'contact_requests':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const TrackingHubPage()),
        );
      case 'virtual_session':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => VirtualSessionsFeedPage(
              isCouncil: isCouncil,
              cityId: _currentCityId,
            ),
          ),
        );
      case 'meeting':
      case 'meetings':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const MyMeetingsPage()),
        );
      case 'sharaf':
      case 'sharaf_hub':
        Navigator.of(context).pushNamed(SharafRoutes.entry);
      case 'coming_soon':
        _showComingSoon();
      default:
        _showComingSoon();
    }
  }

  void _openQuickAccess(QuickAccessItem item) {
    if (item.route.isNotEmpty) {
      _openRoute(item.route);
      return;
    }
    _openRoute(item.id);
  }

  Future<void> _openEditProfile() async {
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const EditProfilePage()),
    );
    if (completed == true || mounted) {
      await _loadHome();
    }
  }

  Future<void> _openInterests() async {
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => const InterestsPage()),
    );
    if (completed == true || mounted) {
      await _loadHome();
    }
  }

  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const NotificationsPage()),
    ).then((_) {
      NotificationsStore.instance.refresh(quiet: true);
    });
  }

  void _showComingSoon() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('این بخش به‌زودی فعال می‌شود.'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  List<HomeHeroItem> _sliderItems() {
    final fromApi = _home?.banners ?? const <HomeHeroItem>[];
    // بنرهای API فعلاً تصویر ندارند؛ تصاویر محلی را به آن‌ها وصل می‌کنیم.
    if (fromApi.isNotEmpty) {
      return [
        for (var i = 0; i < fromApi.length; i++)
          fromApi[i].hasImage
              ? fromApi[i]
              : fromApi[i].copyWith(
                  imageAsset: _bannerArtFor(fromApi[i].route, i),
                ),
      ];
    }
    return _defaultIllustratedSlides();
  }

  String _bannerArtFor(String route, int index) {
    final r = route.trim().toLowerCase();
    if (r.contains('law_game') || r.contains('game')) {
      return AppAssets.sliderLawGame;
    }
    if (r.contains('law') || r.contains('قانون')) {
      return AppAssets.sliderLaws;
    }
    if (r.contains('rep') || r.contains('council') || r.contains('parliament')) {
      return AppAssets.sliderParliament;
    }
    const arts = [
      AppAssets.sliderLawGame,
      AppAssets.sliderLaws,
      AppAssets.sliderParliament,
    ];
    return arts[index % arts.length];
  }

  List<HomeHeroItem> _defaultIllustratedSlides() {
    final isCouncil = _scope == HomeCivicScope.cityCouncil;
    return [
      HomeHeroItem(
        title: isCouncil ? 'شورای شهر را بشناس' : 'بازی کن، مجلس را بشناس',
        description: isCouncil
            ? 'مصوبات و اعضای شورا را دنبال کن'
            : 'دانش حقوقی با تجربه بازی',
        cta: isCouncil ? 'مشاهده شورا' : 'شروع بازی',
        icon: ParlinkIcons.book,
        accent: AppColors.primary,
        route: isCouncil ? 'city_council' : 'law_game',
        imageAsset:
            isCouncil ? AppAssets.knowCouncil : AppAssets.sliderLawGame,
      ),
      HomeHeroItem(
        title: 'قوانین مصوب',
        description: 'بانک قوانین و پرسش هوشمند',
        cta: 'مشاهده قوانین',
        icon: ParlinkIcons.lamp,
        accent: AppColors.moduleIndigo,
        route: 'laws',
        imageAsset: AppAssets.sliderLaws,
      ),
      HomeHeroItem(
        title: 'نماینده من',
        description: 'ارتباط با نمایندگان حاضر در پارلینک',
        cta: 'ورود',
        icon: ParlinkIcons.people,
        accent: AppColors.moduleTeal,
        route: 'my_representative',
        imageAsset: AppAssets.sliderParliament,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final isCouncil = _scope == HomeCivicScope.cityCouncil;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        bottom: false,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? _ErrorState(message: _error!, onRetry: _loadHome)
                : RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () => _loadHome(showLoading: false),
                    child: CustomScrollView(
                      clipBehavior: Clip.hardEdge,
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: ClampingScrollPhysics(),
                      ),
                      slivers: [
                        SliverToBoxAdapter(
                          child: ListenableBuilder(
                            listenable: NotificationsStore.instance,
                            builder: (context, _) {
                              return HomeHeader(
                                profile: _home!.profile,
                                scope: _scope,
                                onScopeChanged: (value) =>
                                    setState(() => _scope = value),
                                onProfileTap: _openEditProfile,
                                onNotificationsTap: _openNotifications,
                                points: _home!.pointsBalance,
                                badgeCount: _home!.badgeCount,
                                lifetimeEarned: _home!.lifetimeEarned,
                                unreadNotifications:
                                    NotificationsStore.instance.unreadCount,
                              );
                            },
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: HomeProfileCompletionBanner(
                            profile: _home!.profile,
                            onTap: _openEditProfile,
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: HomeFeaturedSlider(
                              items: _sliderItems(),
                              onItemTap: (item) => _openRoute(item.route),
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: QuickAccessSection(
                            items: _featureGrid(),
                            onItemTap: _openQuickAccess,
                            districtLabel: isCouncil ? 'شهر من' : 'حوزه من',
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: HomeInterestSection(
                            selectedTopics: _home!.selectedTopics,
                            updates: _home!.civicUpdates,
                            onEditInterests: _openInterests,
                            onUpdateTap: (item) {
                              if (item.type == 'law') {
                                _openRoute('laws');
                              } else if (item.type == 'rep_activity') {
                                _openRoute('representatives');
                              } else if (item.type == 'hot_suggestion') {
                                _openRoute('community_suggestions');
                              } else if (item.type == 'session') {
                                _openRoute('virtual_session');
                              } else {
                                _openRoute('laws');
                              }
                            },
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: _KnowBanner(
                            isCouncil: isCouncil,
                            onGame: () => _openRoute(
                              isCouncil ? 'city_council' : 'law_game',
                            ),
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 28)),
                      ],
                    ),
                  ),
      ),
    );
  }
}

class _KnowBanner extends StatelessWidget {
  const _KnowBanner({
    required this.isCouncil,
    required this.onGame,
  });

  final bool isCouncil;
  final VoidCallback onGame;

  @override
  Widget build(BuildContext context) {
    final art = isCouncil ? AppAssets.knowCouncil : AppAssets.knowMajlis;
    final title = isCouncil
        ? 'شورای شهر را بشناس و مصوبات را ببین!'
        : 'بازی کن، مجلس و قوانین رو بشناس!';
    final cta = isCouncil ? 'مشاهده شورا' : 'شروع بازی';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDark,
                          fontSize: 15,
                          height: 1.45,
                        ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: onGame,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryDark,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        cta,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 4,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Image.asset(
                    art,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => ColoredBox(
                      color: AppColors.backgroundAccent,
                      child: Icon(
                        isCouncil
                            ? Icons.location_city_rounded
                            : Icons.account_balance_rounded,
                        size: 40,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 48, color: AppColors.textMuted),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('تلاش مجدد')),
          ],
        ),
      ),
    );
  }
}

