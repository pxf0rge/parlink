import 'package:flutter/material.dart';
import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/core/utils.dart';
import 'package:parlink_web/features/suggestions/data/suggestions_repository.dart';
import 'package:parlink_web/features/suggestions/domain/suggestion_models.dart';
import 'package:parlink_web/features/suggestions/presentation/create_suggestion_page.dart';
import 'package:parlink_web/features/suggestions/presentation/my_suggestions_tracking_page.dart';
import 'package:parlink_web/features/suggestions/presentation/suggestion_details_page.dart';
import 'package:parlink_web/features/media/presentation/media_page.dart';
import 'package:parlink_web/features/people_network/presentation/people_network_page.dart';

/// «پیشنهادهای مردمی» — فهرست پیشنهادها با حمایت/لغو حمایت.
class CommunityPage extends StatefulWidget {
  const CommunityPage({super.key});

  @override
  State<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends State<CommunityPage> {
  List<Map<String, dynamic>> _items = [];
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
      final data = await ApiClient().get('/api/suggestions');
      if (!mounted) return;
      setState(() {
        _items = (data['suggestions'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .toList();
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
        _error = 'بارگذاری پیشنهادها ناموفق بود.';
        _loading = false;
      });
    }
  }

  Future<void> _toggleSupport(Map<String, dynamic> item) async {
    final id = item['id'];
    final supported = item['supportedByMe'] == true;
    final index = _items.indexWhere((s) => s['id'] == id);
    if (index == -1) return;

    // به‌روزرسانی خوش‌بینانه.
    setState(() {
      _items[index] = Map<String, dynamic>.from(_items[index])
        ..['supportedByMe'] = !supported
        ..['supportCount'] =
            ((item['supportCount'] as num?)?.toInt() ?? 0) + (supported ? -1 : 1);
    });

    try {
      final data = supported
          ? await ApiClient().delete('/api/suggestions/$id/support')
          : await ApiClient().post('/api/suggestions/$id/support');
      if (!mounted || index >= _items.length) return;
      final s = data['suggestion'] as Map<String, dynamic>? ?? const {};
      setState(() {
        _items[index] = Map<String, dynamic>.from(_items[index])
          ..['supportCount'] = s['supportCount'] ?? _items[index]['supportCount']
          ..['supportedByMe'] = s['supportedByMe'] ?? !supported;
      });
    } on Object {
      // بازگرداندن حالت قبلی در خطا.
      if (!mounted || index >= _items.length) return;
      setState(() {
        _items[index] = Map<String, dynamic>.from(_items[index])
          ..['supportedByMe'] = supported
          ..['supportCount'] =
              ((item['supportCount'] as num?)?.toInt() ?? 0);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('عملیات ناموفق بود؛ دوباره تلاش کنید.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CreateSuggestionWebPage()),
          );
          _load();
        },
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('ثبت پیشنهاد جدید'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!),
                      const SizedBox(height: 12),
                      FilledButton(onPressed: _load, child: const Text('تلاش مجدد')),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                    itemCount: _items.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => Navigator.of(context).push(
                                        MaterialPageRoute(builder: (_) => const PeopleNetworkWebPage()),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                      icon: const Icon(Icons.people_outline_rounded, color: AppColors.primary),
                                      label: const Text('گفتگوی استانی شهروندان'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => Navigator.of(context).push(
                                        MaterialPageRoute(builder: (_) => const MediaWebPage()),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                      icon: const Icon(Icons.newspaper_rounded, color: AppColors.primary),
                                      label: const Text('رسانه‌های رسمی'),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => Navigator.of(context).push(
                                        MaterialPageRoute(builder: (_) => const MySuggestionsTrackingWebPage()),
                                      ),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                      icon: const Icon(Icons.track_changes_rounded),
                                      label: const Text('پیگیری پیشنهادهای من'),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed: () async {
                                        await Navigator.of(context).push(
                                          MaterialPageRoute(builder: (_) => const CreateSuggestionWebPage()),
                                        );
                                        _load();
                                      },
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.primary,
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(vertical: 12),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      ),
                                      icon: const Icon(Icons.add_rounded),
                                      label: const Text('ثبت پیشنهاد جدید'),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }
                      final item = _items[index - 1];
          final count = (item['supportCount'] as num?)?.toInt() ?? 0;
          final supported = item['supportedByMe'] == true;
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _showDetail(item),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.moduleOrange.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.lightbulb_outline_rounded,
                            color: AppColors.moduleOrange,
                            size: 21,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item['authorName']?.toString() ?? 'شهروند',
                                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                              Text(
                                [
                                  if (item['authorCity']?.toString().isNotEmpty == true)
                                    item['authorCity'].toString(),
                                  _timeAgoLabel(item['createdAt']),
                                ].join(' · '),
                                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                      color: AppColors.textMuted,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        if (item['suggestionType']?.toString().isNotEmpty == true)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.backgroundAccent,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              item['suggestionType'].toString(),
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: AppColors.primaryDark,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 10.5,
                                  ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      item['title']?.toString() ?? '',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    if (item['description']?.toString().isNotEmpty == true) ...[
                      const SizedBox(height: 5),
                      Text(
                        item['description'].toString(),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                              height: 1.6,
                            ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => _toggleSupport(item),
                          style: FilledButton.styleFrom(
                            backgroundColor: (supported
                                    ? AppColors.primary
                                    : AppColors.primary.withValues(alpha: 0.1))
                                .withValues(alpha: 0.9),
                            foregroundColor:
                                supported ? Colors.white : AppColors.primaryDark,
                            minimumSize: const Size(0, 38),
                          ),
                          icon: Icon(
                            supported
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 17,
                          ),
                          label: Text(supported ? 'حمایت کردید' : 'حمایت'),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '${toPersianNumber(count)} نفر حمایت کرده‌اند',
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: AppColors.textMuted,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    ),
    );
  }

  void _showDetail(Map<String, dynamic> item) async {
    final id = item['id']?.toString() ?? '';
    try {
      final s = await SuggestionsRepository().fetchById(id);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SuggestionDetailsWebPage(suggestion: s),
        ),
      );
      _load();
    } catch (_) {
      // Create fallback suggestion from item map
      final s = Suggestion(
        id: id,
        authorId: item['authorId']?.toString() ?? '',
        authorName: item['authorName']?.toString() ?? 'شهروند',
        authorAvatar: item['authorAvatar']?.toString(),
        suggestionType: SuggestionType.publicServiceImprovement,
        locationScope: LocationScope.city,
        location: SuggestionLocation(cityName: item['authorCity']?.toString()),
        title: item['title']?.toString() ?? '',
        description: item['description']?.toString() ?? '',
        publishToPeopleNetwork: true,
        createdAt: DateTime.now(),
        status: SuggestionStatus.pending,
        supportCount: (item['supportCount'] as num?)?.toInt() ?? 0,
        notUsefulCount: 0,
        relatedDomains: const [],
        userFeedback: item['supportedByMe'] == true ? SuggestionFeedback.support : SuggestionFeedback.none,
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SuggestionDetailsWebPage(suggestion: s),
        ),
      );
      _load();
    }
  }

  static String _timeAgoLabel(Object? raw) {
    final date = parseServerDate(raw);
    if (date == null) return '';
    return timeAgo(date);
  }
}