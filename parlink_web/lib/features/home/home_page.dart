import 'package:parlink_web/features/contact_requests/presentation/my_contact_requests_web_page.dart';
import 'package:flutter/material.dart';
import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/core/utils.dart';
import 'package:parlink_web/features/laws/law_ai_page.dart';
import 'package:parlink_web/features/shell/app_shell.dart';
import 'package:parlink_web/features/virtual_session/virtual_sessions_page.dart';
import 'package:parlink_web/features/city_council/city_council_web_page.dart';
import 'package:parlink_web/features/meetings/presentation/my_meetings_page.dart';
import 'package:parlink_web/features/rewards/presentation/rewards_page.dart';
import 'package:parlink_web/features/suggestions/presentation/create_suggestion_page.dart';
import 'package:parlink_web/features/suggestions/presentation/my_suggestions_tracking_page.dart';
import 'package:parlink_web/features/notifications/presentation/notifications_page.dart';
import 'package:parlink_web/features/law_game/presentation/law_game_page.dart';
import 'package:parlink_web/features/media/presentation/media_page.dart';
import 'package:parlink_web/features/parliament/presentation/parliament_page.dart';
import 'package:parlink_web/features/people_network/presentation/people_network_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.onNavigate});

  final ValueChanged<ShellSection>? onNavigate;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Map<String, dynamic>? _home;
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
      final data = await ApiClient().get('/api/home');
      if (!mounted) return;
      setState(() {
        _home = data;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _error = 'بارگذاری خانه ناموفق بود.';
        _loading = false;
      });
    }
  }

  void _openRoute(String route, String title) {
    final onNavigate = widget.onNavigate;
    final r = route.toLowerCase().trim();
    switch (r) {
      case 'notifications':
      case 'notification':
      case 'alerts':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const NotificationsWebPage()),
        );
      case 'support':
      case 'support_hub':
      case 'housing':
        onNavigate?.call(ShellSection.support);
      case 'law':
      case 'laws':
      case 'law_explorer':
        onNavigate?.call(ShellSection.laws);
      case 'law_ai':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const LawAiPage()),
        );
      case 'game':
      case 'law_game':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const LawGameWebPage()),
        );
      case 'media':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const MediaWebPage()),
        );
      case 'parliament':
      case 'majles':
      case 'majlis':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ParliamentWebPage()),
        );
      case 'network':
      case 'people_network':
      case 'people':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PeopleNetworkWebPage()),
        );
      case 'community_suggestions':
      case 'suggestions':
      case 'suggestion':
      case 'community':
        onNavigate?.call(ShellSection.community);
      case 'reps':
      case 'representatives':
      case 'my_representative':
        onNavigate?.call(ShellSection.representatives);
      case 'tracking':
      case 'tracking_hub':
        onNavigate?.call(ShellSection.tracking);
      case 'contact_requests':
      case 'contact_request':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const MyContactRequestsWebPage()),
        );
      case 'suggestions/create':
      case 'create_suggestion':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CreateSuggestionWebPage()),
        );
      case 'my_suggestions':
      case 'suggestions/mine':
      case 'tracking_suggestions':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const MySuggestionsTrackingWebPage()),
        );
      case 'virtual_session':
      case 'virtual_sessions':
      case 'live':
      case 'lives':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const VirtualSessionsPage()),
        );
      case 'city_council':
      case 'council_members':
      case 'city_resolutions':
      case 'my_council_member':
      case 'council':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const CityCouncilWebPage()),
        );
      case 'meeting':
      case 'meetings':
      case 'request_meeting':
      case 'my_meetings':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const MyMeetingsPage()),
        );
      case 'rewards':
      case 'reward':
      case 'points':
      case 'club':
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const RewardsPage()),
        );
      default:
        // هدایت امن به بخش جامعه به جای نمایش اسنک‌بار بن‌بست
        onNavigate?.call(ShellSection.community);
    }
  }


  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return _ErrorRetry(message: _error!, onRetry: _load);
    }
    final home = _home!;
    final profile = home['profile'] as Map<String, dynamic>? ?? const {};
    final banners = (home['banners'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final quick = (home['quickAccess'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final updates = (home['civicUpdates'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _ProfileHeader(profile: profile),
          if (banners.isNotEmpty) ...[
            const SizedBox(height: 16),
            _BannerSlider(items: banners, onTap: (b) => _openRoute(b['linkRoute']?.toString() ?? '', b['title']?.toString() ?? '')),
          ],
          const SizedBox(height: 20),
          Text(
            'دسترسی سریع',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 10),
          _QuickAccessGrid(
            items: [
              {
                'id': 'law_ai',
                'title': 'قوانین و هوش مصنوعی',
                'subtitle': 'پرسش از بانک قوانین',
                'route': 'law_ai',
                'icon': 'auto_awesome',
              },
              ...quick,
            ],
            onTap: _openRoute,
          ),
          if (updates.isNotEmpty) ...[
            const SizedBox(height: 22),
            Text(
              'اخبار و رویدادها',
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 10),
            for (final u in updates)
              _UpdateCard(update: u, onTap: () => _openRoute(u['actionText']?.toString() ?? '', u['title']?.toString() ?? '')),
          ],
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile});

  final Map<String, dynamic> profile;

  @override
  Widget build(BuildContext context) {
    final name = profile['fullName']?.toString() ?? profile['firstName']?.toString() ?? '';
    final city = profile['cityName']?.toString() ?? '';
    final completion = (profile['profileCompletionPercentage'] as num?)?.toInt() ?? 0;
    final avatar = profile['avatarUrl']?.toString();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppColors.primary.withValues(alpha: 0.14),
              backgroundImage: (avatar != null && avatar.isNotEmpty)
                  ? NetworkImage(avatar)
                  : null,
              child: (avatar == null || avatar.isEmpty)
                  ? const Icon(Icons.person_rounded, size: 30, color: AppColors.primaryDark)
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'سلام $name',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    city.isEmpty ? 'شهروند پارلینک' : city,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                ],
              ),
            ),
            if (completion > 0 && completion < 100)
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${toPersianNumber(completion)}٪',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 4),
                  SizedBox(
                    width: 72,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: completion / 100,
                        minHeight: 6,
                        backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                      ),
                    ),
                  ),
                ],
              ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'اعلان‌ها',
              icon: const Icon(Icons.notifications_none_rounded, color: AppColors.primaryDark),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const NotificationsWebPage()),
                );
              },
            ),
          ],
        ),
      ),
    );

  }
}

class _BannerSlider extends StatelessWidget {
  const _BannerSlider({required this.items, required this.onTap});

  final List<Map<String, dynamic>> items;
  final ValueChanged<Map<String, dynamic>> onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 150,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final item = items[index];
          return SizedBox(
            width: 300,
            child: Material(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => onTap(item),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _iconFor(item['icon']?.toString()),
                        color: AppColors.primary,
                        size: 26,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        item['title']?.toString() ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item['description']?.toString() ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                              height: 1.5,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

IconData _iconFor(String? key) => switch (key) {
      'law' || 'laws' => Icons.menu_book_rounded,
      'law_ai' || 'auto_awesome' => Icons.auto_awesome_rounded,
      'parliament' || 'majles' || 'majlis' => Icons.account_balance_rounded,
      'support' => Icons.night_shelter_rounded,
      'suggestions' || 'community' => Icons.lightbulb_outline_rounded,
      'network' || 'people' || 'people_network' => Icons.people_outline_rounded,
      'media' => Icons.newspaper_rounded,
      'meeting' || 'meetings' || 'request_meeting' => Icons.calendar_month_rounded,
      'reward' || 'rewards' || 'points' || 'club' => Icons.stars_rounded,
      'game' || 'law_game' => Icons.sports_esports_outlined,
      _ => Icons.auto_awesome_rounded,
    };

class _QuickAccessGrid extends StatelessWidget {
  const _QuickAccessGrid({required this.items, required this.onTap});

  final List<Map<String, dynamic>> items;
  final void Function(String route, String title) onTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 900
            ? 6
            : width >= 600
                ? 4
                : width >= 400
                    ? 3
                    : 2;
        final cell = (width - 10 * (columns - 1)) / columns;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final item in items)
              SizedBox(
                width: cell,
                child: _QuickTile(
                  icon: _iconFor(item['icon']?.toString()),
                  title: item['title']?.toString() ?? '',
                  subtitle: item['subtitle']?.toString() ?? '',
                  onTap: () =>
                      onTap(item['route']?.toString() ?? item['itemKey']?.toString() ?? '', item['title']?.toString() ?? ''),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _QuickTile extends StatelessWidget {
  const _QuickTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: AppColors.primary, size: 26),
              const SizedBox(height: 8),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
              ),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 10.5,
                      ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _UpdateCard extends StatelessWidget {
  const _UpdateCard({required this.update, required this.onTap});

  final Map<String, dynamic> update;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.backgroundAccent,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  _iconFor(update['type']?.toString()),
                  color: AppColors.primaryDark,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      update['title']?.toString() ?? '',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      update['description']?.toString() ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.5,
                          ),
                    ),
                    if (update['timeLabel']?.toString().isNotEmpty == true) ...[
                      const SizedBox(height: 4),
                      Text(
                        update['timeLabel'].toString(),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.textMuted,
                            ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_left_rounded, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorRetry extends StatelessWidget {
  const _ErrorRetry({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_rounded, size: 46, color: AppColors.textMuted),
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