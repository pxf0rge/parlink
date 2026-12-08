import 'package:flutter/material.dart';
import 'package:parlink/core/datetime/jalali_dates.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/suggestions/data/suggestions_repository.dart';
import 'package:parlink/features/suggestions/domain/models/suggestion_models.dart';
import 'package:parlink/features/suggestions/presentation/pages/create_suggestion_page.dart';
import 'package:parlink/features/suggestions/presentation/pages/suggestion_details_page.dart';

/// «پیگیری پیشنهاد» — پیشنهادهای ثبت‌شدهٔ خود کاربر.
class MySuggestionsTrackingPage extends StatefulWidget {
  const MySuggestionsTrackingPage({super.key});

  @override
  State<MySuggestionsTrackingPage> createState() =>
      _MySuggestionsTrackingPageState();
}

class _MySuggestionsTrackingPageState extends State<MySuggestionsTrackingPage> {
  final _repo = SuggestionsRepository();
  bool _loading = true;
  String? _error;
  List<Suggestion> _items = const [];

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
      final items = await _repo.fetchMine();
      if (!mounted) return;
      setState(() {
        _items = items;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } on Object catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'بارگذاری پیشنهادها ناموفق بود.';
        _loading = false;
      });
    }
  }

  String _statusLabel(SuggestionStatus status) => switch (status) {
        SuggestionStatus.pending => 'در انتظار بررسی',
        SuggestionStatus.underReview => 'در حال بررسی',
        SuggestionStatus.approved => 'تأیید شده',
        SuggestionStatus.rejected => 'رد شده',
        SuggestionStatus.published => 'منتشر شده',
        SuggestionStatus.archived => 'بایگانی',
      };

  Color _statusColor(SuggestionStatus status) => switch (status) {
        SuggestionStatus.pending => AppColors.moduleAmber,
        SuggestionStatus.underReview => AppColors.moduleSky,
        SuggestionStatus.approved ||
        SuggestionStatus.published =>
          AppColors.moduleGreen,
        SuggestionStatus.rejected => const Color(0xFFDC2626),
        SuggestionStatus.archived => AppColors.textMuted,
      };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(
        context,
        title: 'پیگیری پیشنهاد',
        actions: [
          IconButton(
            tooltip: 'تازه‌سازی',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CreateSuggestionPage()),
          );
          if (mounted) _load();
        },
        icon: const Icon(ParlinkIcons.lamp),
        label: const Text('پیشنهاد جدید'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: _load,
                          child: const Text('تلاش مجدد'),
                        ),
                      ],
                    ),
                  ),
                )
              : _items.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const AccentIconBox(
                              icon: ParlinkIcons.lamp,
                              color: AppColors.moduleOrange,
                              size: 64,
                              iconSize: 30,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'هنوز پیشنهادی ثبت نکرده‌اید',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'پس از ثبت پیشنهاد، وضعیت آن را از همین‌جا پیگیری کنید.',
                              textAlign: TextAlign.center,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.textSecondary,
                                height: 1.6,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                      itemCount: _items.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final s = _items[index];
                        final color = _statusColor(s.status);
                        return SurfaceCard(
                          padding: const EdgeInsets.all(14),
                          radius: 18,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    SuggestionDetailsPage(suggestion: s),
                              ),
                            );
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const AccentIconBox(
                                    icon: ParlinkIcons.lamp,
                                    color: AppColors.moduleOrange,
                                    size: 40,
                                    iconSize: 20,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      s.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: color.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      _statusLabel(s.status),
                                      style: textTheme.labelSmall?.copyWith(
                                        color: color,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                s.description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                  height: 1.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                JalaliDates.format(s.createdAt),
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
    );
  }
}
