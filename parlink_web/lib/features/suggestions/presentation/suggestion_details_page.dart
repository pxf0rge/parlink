import 'package:flutter/material.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/features/suggestions/data/suggestions_repository.dart';
import 'package:parlink_web/features/suggestions/domain/suggestion_models.dart';
import 'package:parlink_web/features/suggestions/presentation/complete_explanation_page.dart';
import 'package:parlink_web/features/suggestions/presentation/suggestion_timeline_page.dart';

class SuggestionDetailsWebPage extends StatefulWidget {
  const SuggestionDetailsWebPage({required this.suggestion, super.key});

  final Suggestion suggestion;

  @override
  State<SuggestionDetailsWebPage> createState() => _SuggestionDetailsWebPageState();
}

class _SuggestionDetailsWebPageState extends State<SuggestionDetailsWebPage> {
  late Suggestion _suggestion;
  final _repo = SuggestionsRepository();
  bool _supportBusy = false;

  @override
  void initState() {
    super.initState();
    _suggestion = widget.suggestion;
  }

  Future<void> _toggleSupport() async {
    if (_supportBusy || _suggestion.id.isEmpty) return;
    final isSupported = _suggestion.userFeedback == SuggestionFeedback.support;

    setState(() {
      _supportBusy = true;
      _suggestion = _suggestion.copyWith(
        supportCount: _suggestion.supportCount + (isSupported ? -1 : 1),
        userFeedback: isSupported ? SuggestionFeedback.none : SuggestionFeedback.support,
      );
    });

    try {
      final res = isSupported
          ? await _repo.unsupport(_suggestion.id)
          : await _repo.support(_suggestion.id);
      if (!mounted) return;
      setState(() {
        _suggestion = _suggestion.copyWith(
          supportCount: res.supportCount,
          userFeedback: res.supportedByMe ? SuggestionFeedback.support : SuggestionFeedback.none,
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _suggestion = widget.suggestion);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('خطا در ثبت حمایت. دوباره تلاش کنید.')),
      );
    } finally {
      if (mounted) setState(() => _supportBusy = false);
    }
  }

  String _typeLabel(SuggestionType type) => switch (type) {
        SuggestionType.newLaw => 'قانون جدید',
        SuggestionType.amendLaw => 'اصلاح قانون',
        SuggestionType.repealLaw => 'لغو قانون',
        SuggestionType.publicServiceImprovement => 'بهبود خدمات عمومی',
        SuggestionType.problemAndSolution => 'طرح مسئله و راهکار',
      };

  String _statusLabel(SuggestionStatus status) => switch (status) {
        SuggestionStatus.pending => 'در انتظار بررسی',
        SuggestionStatus.underReview => 'در حال بررسی در کارگروه',
        SuggestionStatus.approved => 'تأیید شده برای طرح',
        SuggestionStatus.rejected => 'رد شده',
        SuggestionStatus.published => 'منتشر شده در صحن',
        SuggestionStatus.archived => 'بایگانی شده',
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
    final statusColor = _statusColor(_suggestion.status);
    final statusText = _statusLabel(_suggestion.status);
    final isSupported = _suggestion.userFeedback == SuggestionFeedback.support;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('جزئیات پیشنهاد'),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 1,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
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
                                style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.backgroundAccent,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _typeLabel(_suggestion.suggestionType),
                                style: const TextStyle(color: AppColors.primaryDark, fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _suggestion.title,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E293B)),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            const Icon(Icons.person_outline_rounded, size: 16, color: Color(0xFF64748B)),
                            const SizedBox(width: 4),
                            Text(
                              _suggestion.authorName.isNotEmpty ? _suggestion.authorName : 'شهروند ناشناس',
                              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                            ),
                            if (_suggestion.location.cityName != null && _suggestion.location.cityName!.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              const Text('·', style: TextStyle(color: Color(0xFF94A3B8))),
                              const SizedBox(width: 8),
                              const Icon(Icons.location_on_outlined, size: 16, color: Color(0xFF64748B)),
                              const SizedBox(width: 4),
                              Text(_suggestion.location.cityName!, style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
                            ],
                            const Spacer(),
                            Text('کد: ${_suggestion.id}', style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8), fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const Divider(height: 32),
                        const Text('شرح کامل پیشنهاد:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        const SizedBox(height: 8),
                        Text(
                          _suggestion.description,
                          style: const TextStyle(fontSize: 14, height: 1.7, color: Color(0xFF334155)),
                        ),
                        if (_suggestion.relatedDomains.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: _suggestion.relatedDomains
                                .map((d) => Chip(
                                      label: Text(d, style: const TextStyle(fontSize: 11)),
                                      backgroundColor: const Color(0xFFF1F5F9),
                                    ))
                                .toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _supportBusy ? null : _toggleSupport,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isSupported ? const Color(0xFFE2E8F0) : AppColors.primary,
                          foregroundColor: isSupported ? const Color(0xFF334155) : Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        icon: Icon(isSupported ? Icons.thumb_up_alt_rounded : Icons.thumb_up_alt_outlined),
                        label: Text(isSupported ? 'حمایت شده (${_suggestion.supportCount})' : 'حمایت از این پیشنهاد (${_suggestion.supportCount})'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => SuggestionTimelineWebPage(suggestion: _suggestion),
                            ),
                          );
                        },
                        icon: const Icon(Icons.timeline_rounded),
                        label: const Text('مسیر بررسی و پیگیری'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => CompleteExplanationWebPage(suggestion: _suggestion),
                            ),
                          );
                        },
                        icon: const Icon(Icons.edit_note_rounded),
                        label: const Text('تکمیل و رفع نقص'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
