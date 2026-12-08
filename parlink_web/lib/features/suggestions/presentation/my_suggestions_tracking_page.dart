import 'package:flutter/material.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/features/suggestions/data/suggestions_repository.dart';
import 'package:parlink_web/features/suggestions/domain/suggestion_models.dart';
import 'package:parlink_web/features/suggestions/presentation/create_suggestion_page.dart';
import 'package:parlink_web/features/suggestions/presentation/suggestion_details_page.dart';

class MySuggestionsTrackingWebPage extends StatefulWidget {
  const MySuggestionsTrackingWebPage({super.key});

  @override
  State<MySuggestionsTrackingWebPage> createState() =>
      _MySuggestionsTrackingWebPageState();
}

class _MySuggestionsTrackingWebPageState
    extends State<MySuggestionsTrackingWebPage> {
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
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'بارگذاری پیشنهادهای من ناموفق بود: $e';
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
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('پیگیری پیشنهادهای من'),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 1,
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
            MaterialPageRoute(builder: (_) => const CreateSuggestionWebPage()),
          );
          _load();
        },
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('ثبت پیشنهاد جدید'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error!, style: const TextStyle(color: Color(0xFFDC2626))),
                          const SizedBox(height: 12),
                          ElevatedButton(onPressed: _load, child: const Text('تلاش مجدد')),
                        ],
                      ),
                    )
                  : _items.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 80,
                                height: 80,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFE2E8F0),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.lightbulb_outline_rounded, size: 40, color: Color(0xFF64748B)),
                              ),
                              const SizedBox(height: 16),
                              const Text('شما هنوز پیشنهادی ثبت نکرده‌اید.', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              const SizedBox(height: 8),
                              const Text('با ثبت ایده یا چالش محله خود، صدای خود را به گوش مسئولان برسانید.', style: TextStyle(color: Color(0xFF64748B))),
                              const SizedBox(height: 20),
                              ElevatedButton.icon(
                                onPressed: () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute(builder: (_) => const CreateSuggestionWebPage()),
                                  );
                                  _load();
                                },
                                style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
                                icon: const Icon(Icons.add_rounded),
                                label: const Text('ثبت اولین پیشنهاد'),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
                          itemCount: _items.length,
                          itemBuilder: (context, index) {
                            final s = _items[index];
                            final statusColor = _statusColor(s.status);
                            final statusText = _statusLabel(s.status);

                            return Card(
                              margin: const EdgeInsets.only(bottom: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => SuggestionDetailsWebPage(suggestion: s),
                                    ),
                                  );
                                  _load();
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: statusColor.withValues(alpha: 0.12),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              statusText,
                                              style: TextStyle(color: statusColor, fontSize: 11, fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                          Text(
                                            'کد: ${s.id}',
                                            style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8), fontWeight: FontWeight.bold),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        s.title,
                                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        s.description,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          const Icon(Icons.thumb_up_alt_rounded, size: 14, color: AppColors.primary),
                                          const SizedBox(width: 4),
                                          Text('${s.supportCount} حمایت', style: const TextStyle(fontSize: 11, color: AppColors.primary)),
                                          const Spacer(),
                                          const Text('مشاهده جزئیات و مسیر پیگیری', style: TextStyle(fontSize: 11, color: AppColors.secondary, fontWeight: FontWeight.bold)),
                                          const Icon(Icons.chevron_left_rounded, size: 16, color: AppColors.secondary),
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
      ),
    );
  }
}
