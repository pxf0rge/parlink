import 'package:flutter/material.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/laws/data/law_chat_api.dart';
import 'package:parlink/features/laws/data/laws_repository.dart';
import 'package:parlink/features/laws/domain/models/law.dart';
import 'package:parlink/features/laws/domain/models/law_chat.dart';

class LawDetailsPage extends StatefulWidget {
  const LawDetailsPage({required this.lawId, super.key});

  final int lawId;

  @override
  State<LawDetailsPage> createState() => _LawDetailsPageState();
}

class _LawDetailsPageState extends State<LawDetailsPage> {
  final _repo = LawsRepository();
  LawDetail? _law;
  bool _loading = true;
  bool _showOfficial = false;
  bool _historyLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final law = await _repo.fetchLaw(widget.lawId);
      if (!mounted) return;
      setState(() {
        _law = law;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (error.code == 'UNAUTHORIZED') return;
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } on Object catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'بارگذاری قانون ناموفق بود.';
        _loading = false;
      });
    }
  }

  Future<void> _openHistory() async {
    setState(() => _historyLoading = true);
    final history = await LawChatApi.lawHistory(widget.lawId);
    if (!mounted) return;
    setState(() => _historyLoading = false);
    if (history == null || history.timeline.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('سرگذشت قانون در دسترس نیست؛ بعداً تلاش کنید.')),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _LawHistorySheet(history: history),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(context, title: 'مشخصات قانون'),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () {
                            setState(() {
                              _loading = true;
                              _error = null;
                            });
                            _load();
                          },
                          child: const Text('تلاش دوباره'),
                        ),
                      ],
                    ),
                  ),
                )
              : _content(context, _law!),
    );
  }

  Widget _content(BuildContext context, LawDetail law) {
    final textTheme = Theme.of(context).textTheme;
    final sections = law.rewrittenSections;
    final hasSimplified = law.isRewritten && sections.hasContent;
    final official = law.bodyTextRaw?.trim() ?? '';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text(
          law.title,
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            height: 1.5,
          ),
        ),
        if (law.titleRaw != null &&
            law.titleRaw!.trim().isNotEmpty &&
            law.titleRaw != law.title) ...[
          const SizedBox(height: 8),
          Text(
            'عنوان رسمی: ${law.titleRaw}',
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.textMuted,
              height: 1.5,
            ),
          ),
        ],
        const SizedBox(height: 16),
        _InfoCard(
          rows: [
            if (law.subject != null) ('موضوع', law.subject!),
            if (law.approvalDateJalali != null)
              ('تاریخ تصویب', toPersianDigits(law.approvalDateJalali!)),
            if (law.announcementDateJalali != null)
              ('تاریخ ابلاغ', toPersianDigits(law.announcementDateJalali!)),
            if (law.announcementNumber != null)
              ('شماره ابلاغ', toPersianDigits(law.announcementNumber!)),
            if (law.gazetteNumber != null)
              ('روزنامه رسمی', toPersianDigits(law.gazetteNumber!)),
            if (law.approvingAuthority != null)
              ('مرجع تصویب', law.approvingAuthority!),
            if (law.status != null) ('وضعیت', law.status!),
            ('شماره منبع', toPersianDigits(law.sourceId)),
          ],
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: _historyLoading ? null : _openHistory,
          icon: _historyLoading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.auto_awesome_rounded, size: 20),
          label: Text(
            _historyLoading ? 'هوش مصنوعی در حال تحلیل…' : 'سرگذشت این قانون با هوش مصنوعی',
          ),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.moduleIndigo,
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        const SizedBox(height: 18),
        if (hasSimplified) ...[
          _SectionLabel(
            icon: Icons.auto_awesome_rounded,
            label: 'نسخه روان‌شده',
            accent: AppColors.moduleIndigo,
          ),
          const SizedBox(height: 10),
          if (sections.summary != null && sections.summary!.isNotEmpty) ...[
            _SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'خلاصه',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.moduleIndigo,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    sections.summary!,
                    style: textTheme.bodyLarge?.copyWith(height: 1.85),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (sections.simplifiedBody != null &&
              sections.simplifiedBody!.isNotEmpty) ...[
            _SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'متن به زبان ساده',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.moduleIndigo,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    sections.simplifiedBody!,
                    style: textTheme.bodyLarge?.copyWith(height: 1.9),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (sections.keyPoints.isNotEmpty)
            _SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'نکات مهم',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.moduleIndigo,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final tip in sections.keyPoints) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 7),
                          child: Icon(
                            Icons.circle,
                            size: 7,
                            color: AppColors.moduleIndigo,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            tip,
                            style: textTheme.bodyLarge?.copyWith(height: 1.7),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
        ] else ...[
          _SoftCard(
            tint: AppColors.accent.withValues(alpha: 0.1),
            borderColor: AppColors.accent.withValues(alpha: 0.3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.info_outline_rounded, color: AppColors.accent),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'نسخه روان‌شده این قانون هنوز آماده نیست. به‌محض بازنویسی، همین‌جا نمایش داده می‌شود.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.65,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        if (official.isNotEmpty) ...[
          const SizedBox(height: 18),
          TextButton.icon(
            onPressed: () => setState(() => _showOfficial = !_showOfficial),
            icon: Icon(
              _showOfficial
                  ? Icons.expand_less_rounded
                  : Icons.expand_more_rounded,
            ),
            label: Text(
              _showOfficial ? 'بستن متن رسمی' : 'مشاهده متن رسمی قانون',
            ),
          ),
          if (_showOfficial) ...[
            const SizedBox(height: 8),
            _SectionLabel(
              icon: Icons.description_outlined,
              label: 'متن رسمی',
              accent: AppColors.textSecondary,
            ),
            const SizedBox(height: 10),
            _SoftCard(
              child: Text(
                official,
                style: textTheme.bodyMedium?.copyWith(
                  height: 1.85,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.icon,
    required this.label,
    required this.accent,
  });

  final IconData icon;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: accent),
        const SizedBox(width: 8),
        Text(
          label,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: accent,
              ),
        ),
      ],
    );
  }
}

class _SoftCard extends StatelessWidget {
  const _SoftCard({
    required this.child,
    this.tint,
    this.borderColor,
  });

  final Widget child;
  final Color? tint;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tint ?? AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor ?? AppColors.divider),
      ),
      child: child,
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.rows});

  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 110,
                    child: Text(
                      rows[i].$1,
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      rows[i].$2,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            height: 1.5,
                          ),
                    ),
                  ),
                ],
              ),
            ),
            if (i < rows.length - 1) const Divider(height: 1),
          ],
        ],
      ),
    );
  }
}

class _LawHistorySheet extends StatelessWidget {
  const _LawHistorySheet({required this.history});

  final LawHistory history;

  IconData _kindIcon(LawTimelineKind kind) => switch (kind) {
        LawTimelineKind.approval => Icons.how_to_vote_rounded,
        LawTimelineKind.announcement => Icons.campaign_rounded,
        LawTimelineKind.amendment => Icons.edit_note_rounded,
        LawTimelineKind.executive => Icons.play_circle_rounded,
        LawTimelineKind.note => Icons.info_rounded,
      };

  Color _kindColor(LawTimelineKind kind) => switch (kind) {
        LawTimelineKind.approval => AppColors.primary,
        LawTimelineKind.announcement => AppColors.secondary,
        LawTimelineKind.amendment => const Color(0xFF9A6A00),
        LawTimelineKind.executive => const Color(0xFF2E7D4F),
        LawTimelineKind.note => AppColors.textMuted,
      };

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'سرگذشت قانون — تحلیل هوش مصنوعی',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 10),
            Text(
              history.summary,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.8,
                  ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: ListView.builder(
                itemCount: history.timeline.length,
                itemBuilder: (context, index) {
                  final event = history.timeline[index];
                  final color = _kindColor(event.kind);
                  final isLast = index == history.timeline.length - 1;
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Column(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(_kindIcon(event.kind), color: color, size: 17),
                            ),
                            if (!isLast)
                              Expanded(
                                child: Container(width: 2, color: AppColors.divider),
                              ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  event.title,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                if (event.dateLabel.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    event.dateLabel,
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(color: AppColors.textMuted),
                                  ),
                                ],
                                const SizedBox(height: 4),
                                Text(
                                  event.description,
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: AppColors.textSecondary,
                                        height: 1.7,
                                      ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
