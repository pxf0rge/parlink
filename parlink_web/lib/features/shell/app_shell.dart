import 'package:flutter/material.dart';
import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/features/community/community_page.dart';
import 'package:parlink_web/features/home/home_page.dart';
import 'package:parlink_web/features/laws/laws_page.dart';
import 'package:parlink_web/features/profile/profile_page.dart';
import 'package:parlink_web/features/representatives/representatives_web_page.dart';
import 'package:parlink_web/features/support/support_hub_page.dart';
import 'package:parlink_web/features/tracking/presentation/tracking_hub_web_page.dart';

/// چیدمان واکنش‌گرا:
///  - دسکتاپ (≥1080): نوار کناری با برچسب در سمت راست + محتوای وسط‌چین
///  - تبلت (700–1080): نوار کناری فشرده (فقط آیکون)
///  - گوشی (<700): نوار پایین + نوار بالا
class AppShellPage extends StatefulWidget {
  const AppShellPage({super.key});

  @override
  State<AppShellPage> createState() => _AppShellPageState();
}

enum ShellSection {
  home('خانه', Icons.home_rounded),
  representatives('نمایندگان', Icons.how_to_reg_outlined),
  tracking('پیگیری', Icons.track_changes_outlined),
  support('مسکن و حمایت', Icons.night_shelter_rounded),
  laws('قوانین', Icons.menu_book_rounded),
  community('پیشنهادها', Icons.lightbulb_outline_rounded),
  profile('پروفایل', Icons.person_outline_rounded);

  const ShellSection(this.label, this.icon);
  final String label;
  final IconData icon;
}

class _AppShellPageState extends State<AppShellPage> {
  ShellSection _section = ShellSection.home;
  Map<String, dynamic>? _user;
  bool _loadingUser = true;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final cached = await SessionStorage().readUser();
    Map<String, dynamic>? fresh;
    try {
      final data = await ApiClient().get('/api/auth/me');
      fresh = data['user'] as Map<String, dynamic>?;
      if (fresh != null) await SessionStorage().saveUser(fresh);
    } on Object {
      // آفلاین — از کش استفاده می‌کنیم.
    }
    if (!mounted) return;
    setState(() {
      _user = fresh ?? cached;
      _loadingUser = false;
    });
  }

  Future<void> _logout() async {
    try {
      await ApiClient().post('/api/auth/logout', skipAuth: true);
    } on Object {
      // حتی اگر سرور در دسترس نبود، نشست محلی پاک می‌شود.
    }
    await SessionStorage().clear();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/login', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _TopBar(
        section: _section,
        user: _user,
        loadingUser: _loadingUser,
        onLogout: _logout,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          if (width >= 1080) {
            return Row(
              children: [
                Expanded(child: _content()),
                _SideNav(
                  items: ShellSection.values,
                  selected: _section,
                  expanded: true,
                  onSelect: (s) => setState(() => _section = s),
                ),
              ],
            );
          }
          if (width >= 700) {
            return Row(
              children: [
                Expanded(child: _content()),
                _SideNav(
                  items: ShellSection.values,
                  selected: _section,
                  expanded: false,
                  onSelect: (s) => setState(() => _section = s),
                ),
              ],
            );
          }
          return _content();
        },
      ),
      bottomNavigationBar: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 700) return const SizedBox.shrink();
          return NavigationBar(
            selectedIndex: _section.index,
            onDestinationSelected: (i) =>
                setState(() => _section = ShellSection.values[i]),
            destinations: [
              for (final s in ShellSection.values)
                NavigationDestination(
                  icon: Icon(s.icon),
                  label: s.label,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _content() {
    void navigate(ShellSection section) => setState(() => _section = section);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1080),
        child: switch (_section) {
          ShellSection.home => HomePage(onNavigate: navigate),
          ShellSection.representatives => const RepresentativesWebPage(),
          ShellSection.tracking => const TrackingHubWebPage(),
          ShellSection.support => const SupportHubPage(),
          ShellSection.laws => const LawsPage(),
          ShellSection.community => const CommunityPage(),
          ShellSection.profile => const ProfilePage(),
        },
      ),
    );
  }
}

class _TopBar extends StatelessWidget implements PreferredSizeWidget {
  const _TopBar({
    required this.section,
    required this.user,
    required this.loadingUser,
    required this.onLogout,
  });

  final ShellSection section;
  final Map<String, dynamic>? user;
  final bool loadingUser;
  final VoidCallback onLogout;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      titleSpacing: 16,
      title: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: AppColors.brandGradient),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.hub_rounded, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 10),
          Text(
            'پارلینک',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.backgroundAccent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              section.label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
      actions: [
        if (!loadingUser && user != null)
          _UserChip(user: user!),
        IconButton(
          tooltip: 'خروج',
          onPressed: onLogout,
          icon: const Icon(Icons.logout_rounded, size: 21),
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}

class _UserChip extends StatelessWidget {
  const _UserChip({required this.user});

  final Map<String, dynamic> user;

  @override
  Widget build(BuildContext context) {
    final fullName = user['fullName']?.toString() ?? user['firstName']?.toString() ?? '';
    final city = user['cityName']?.toString() ?? '';
    return Container(
      margin: const EdgeInsets.only(left: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 13,
            backgroundColor: AppColors.primary.withValues(alpha: 0.14),
            child: const Icon(Icons.person_rounded, size: 15, color: AppColors.primaryDark),
          ),
          const SizedBox(width: 7),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 160),
            child: Text(
              city.isEmpty ? fullName : '$fullName · $city',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SideNav extends StatelessWidget {
  const _SideNav({
    required this.items,
    required this.selected,
    required this.expanded,
    required this.onSelect,
  });

  final List<ShellSection> items;
  final ShellSection selected;
  final bool expanded;
  final ValueChanged<ShellSection> onSelect;

  @override
  Widget build(BuildContext context) {
    final width = expanded ? 230.0 : 76.0;
    return Container(
      width: width,
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final item in items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: _NavTile(
                item: item,
                selected: item == selected,
                expanded: expanded,
                onTap: () => onSelect(item),
              ),
            ),
        ],
      ),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.item,
    required this.selected,
    required this.expanded,
    required this.onTap,
  });

  final ShellSection item;
  final bool selected;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primaryDark : AppColors.textMuted;
    return Material(
      color: selected ? AppColors.primary.withValues(alpha: 0.12) : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: expanded ? 14 : 0,
            vertical: 11,
          ),
          child: expanded
              ? Row(
                  children: [
                    Icon(item.icon, size: 21, color: color),
                    const SizedBox(width: 12),
                    Text(
                      item.label,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: color,
                            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                          ),
                    ),
                  ],
                )
              : Center(
                  child: Tooltip(
                    message: item.label,
                    child: Icon(item.icon, size: 21, color: color),
                  ),
                ),
        ),
      ),
    );
  }
}
