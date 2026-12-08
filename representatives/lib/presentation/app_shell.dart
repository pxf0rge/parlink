import 'package:flutter/material.dart';
import 'package:parlink_representatives/core/semantics/rep_semantics.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/widgets/feature_image.dart';
import 'package:parlink_representatives/presentation/activities/activities_page.dart';
import 'package:parlink_representatives/presentation/home/home_page.dart';
import 'package:parlink_representatives/presentation/people/people_page.dart';
import 'package:parlink_representatives/presentation/profile/profile_page.dart';
import 'package:parlink_representatives/presentation/profile/settings_page.dart';

/// دسترسی به تعویض تب از صفحات داخلی شل (مثلاً هدر خانه → پروفایل).
class AppShellNav extends InheritedWidget {
  const AppShellNav({
    super.key,
    required this.selectTab,
    required super.child,
  });

  final ValueChanged<int> selectTab;

  /// ترتیب تب‌ها (RTL راست→چپ): مردم · فعالیت‌ها · **خانه** · تنظیمات · پروفایل
  static const int people = 0;
  static const int activities = 1;
  static const int home = 2;
  static const int settings = 3;
  static const int profile = 4;

  static AppShellNav? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AppShellNav>();
  }

  static void goToProfile(BuildContext context) {
    maybeOf(context)?.selectTab(profile);
  }

  static void goToHome(BuildContext context) {
    maybeOf(context)?.selectTab(home);
  }

  @override
  bool updateShouldNotify(AppShellNav oldWidget) =>
      selectTab != oldWidget.selectTab;
}

/// بدنه اصلی اپ نمایندگان با ناوبری پایین — هم‌سبک ناوبری اپ شهروندان.
///
/// در RTL مقصدها راست→چپ چیده می‌شوند:
/// مردم | فعالیت‌ها | **خانه** | تنظیمات | پروفایل
class AppShellPage extends StatefulWidget {
  const AppShellPage({super.key});

  @override
  State<AppShellPage> createState() => _AppShellPageState();
}

class _AppShellPageState extends State<AppShellPage> {
  /// خانه در وسط (ایندکس ۲).
  int _index = AppShellNav.home;

  final _tabs = const [
    PeoplePage(),
    ActivitiesPage(),
    HomePage(),
    SettingsPage(),
    ProfilePage(),
  ];

  void _selectTab(int value) {
    if (_index == value) return;
    setState(() => _index = value);
  }

  @override
  Widget build(BuildContext context) {
    return AppShellNav(
      selectTab: _selectTab,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: IndexedStack(
          index: _index,
          children: _tabs,
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: _RepresentativeNavigation(
            currentIndex: _index,
            onTap: _selectTab,
          ),
        ),
      ),
    );
  }
}

class _RepresentativeNavigation extends StatelessWidget {
  const _RepresentativeNavigation({
    required this.currentIndex,
    required this.onTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTap;

  /// ترتیب با خانه در وسط — هم‌تراز IndexedStack شِل.
  static const _items = <({String asset, String label, bool center, String semanticsId})>[
    (
      asset: ParlinkGlyphs.people,
      label: 'مردم',
      center: false,
      semanticsId: RepSemanticsIds.shellNavPeople,
    ),
    (
      asset: ParlinkGlyphs.followUp,
      label: 'فعالیت‌ها',
      center: false,
      semanticsId: RepSemanticsIds.shellNavActivities,
    ),
    (
      asset: ParlinkGlyphs.home,
      label: 'خانه',
      center: true,
      semanticsId: RepSemanticsIds.shellNavHome,
    ),
    (
      asset: ParlinkGlyphs.settings,
      label: 'تنظیمات',
      center: false,
      semanticsId: RepSemanticsIds.shellNavSettings,
    ),
    (
      asset: ParlinkGlyphs.account,
      label: 'پروفایل',
      center: false,
      semanticsId: RepSemanticsIds.shellNavProfile,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
        child: Row(
          children: [
            for (var i = 0; i < _items.length; i++)
              Expanded(
                child: _NavItem(
                  asset: _items[i].asset,
                  label: _items[i].label,
                  semanticsIdentifier: _items[i].semanticsId,
                  selected: currentIndex == i,
                  emphasize: _items[i].center,
                  onTap: () => onTap(i),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.asset,
    required this.label,
    required this.selected,
    required this.onTap,
    this.semanticsIdentifier,
    this.emphasize = false,
  });

  final String asset;
  final String label;
  final bool selected;
  final bool emphasize;
  final String? semanticsIdentifier;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primaryDark : AppColors.textMuted;

    final Widget navWidget;
    if (emphasize) {
      navWidget = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: selected
                        ? const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.primaryLight,
                              AppColors.primary,
                              AppColors.primaryDark,
                            ],
                          )
                        : null,
                    color: selected ? null : AppColors.primary.withValues(alpha: 0.08),
                    border: Border.all(
                      color: selected
                          ? Colors.white.withValues(alpha: 0.45)
                          : AppColors.border,
                      width: 1.2,
                    ),
                    boxShadow: selected
                        ? [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.28),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ]
                        : null,
                  ),
                  alignment: Alignment.center,
                  child: FeatureImage(
                    asset: asset,
                    size: 26,
                    opacity: selected ? 1 : 0.75,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: color,
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w600,
                        fontSize: 11,
                      ),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      navWidget = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FeatureImage(
                  asset: asset,
                  size: 26,
                  opacity: selected ? 1 : 0.55,
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: color,
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                        fontSize: 11,
                      ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (semanticsIdentifier != null) {
      return Semantics(
        identifier: semanticsIdentifier,
        label: label,
        button: true,
        selected: selected,
        child: navWidget,
      );
    }

    return navWidget;
  }
}
