import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/features/community/presentation/widgets/community_widgets.dart';
import 'package:parlink/features/suggestions/data/suggestions_repository.dart';
import 'package:parlink/features/suggestions/domain/models/suggestion_models.dart';
import 'package:parlink/features/suggestions/presentation/pages/complete_explanation_page.dart';
import 'package:parlink/features/suggestions/presentation/pages/suggestion_timeline_page.dart';
import 'package:parlink/features/suggestions/presentation/utils/persian_number.dart';

class SuggestionDetailsPage extends StatefulWidget {
  const SuggestionDetailsPage({required this.suggestion, super.key});

  final Suggestion suggestion;

  @override
  State<SuggestionDetailsPage> createState() => _SuggestionDetailsPageState();
}

class _SuggestionDetailsPageState extends State<SuggestionDetailsPage> {
  late Suggestion _suggestion;
  final SuggestionsRepository _repo = SuggestionsRepository();
  bool _supportBusy = false;

  @override
  void initState() {
    super.initState();
    _suggestion = widget.suggestion;
  }

  bool get _canVote =>
      _suggestion.status == SuggestionStatus.approved ||
      _suggestion.status == SuggestionStatus.published;

  bool get _hasVoted => _suggestion.userFeedback != SuggestionFeedback.none;

  Future<void> _toggleSupport() async {
    if (_supportBusy || !_canVote || _hasVoted) return;
    if (_suggestion.id.isEmpty) return;

    final previous = _suggestion;
    final support = previous.supportCount + 1;

    setState(() {
      _supportBusy = true;
      _suggestion = previous.copyWith(
        supportCount: support,
        userFeedback: SuggestionFeedback.support,
      );
    });

    try {
      final result = await _repo.support(_suggestion.id);
      if (!mounted) return;
      setState(() {
        _suggestion = _suggestion.copyWith(
          supportCount: result.supportCount,
          userFeedback: result.supportedByMe
              ? SuggestionFeedback.support
              : SuggestionFeedback.support,
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _suggestion = previous);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ذخیره حمایت ناموفق بود. دوباره تلاش کنید.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _supportBusy = false);
    }
  }

  Future<void> _toggleNotUseful() async {
    if (!_canVote || _hasVoted) return;

    setState(() {
      _suggestion = _suggestion.copyWith(
        notUsefulCount: _suggestion.notUsefulCount + 1,
        userFeedback: SuggestionFeedback.notUseful,
      );
    });
  }

  String _typeLabel(SuggestionType type) {
    return switch (type) {
      SuggestionType.newLaw => 'suggestions.type_new_law',
      SuggestionType.amendLaw => 'suggestions.type_amend_law',
      SuggestionType.repealLaw => 'suggestions.type_repeal_law',
      SuggestionType.publicServiceImprovement =>
        'suggestions.type_public_service_improvement',
      SuggestionType.problemAndSolution =>
        'suggestions.type_problem_and_solution',
    };
  }

  String _statusLabel(SuggestionStatus status) {
    return switch (status) {
      SuggestionStatus.pending => 'suggestions.status_pending',
      SuggestionStatus.underReview => 'suggestions.status_under_review',
      SuggestionStatus.approved => 'suggestions.status_approved',
      SuggestionStatus.rejected => 'suggestions.status_rejected',
      SuggestionStatus.published => 'suggestions.status_published',
      SuggestionStatus.archived => 'suggestions.status_archived',
    };
  }

  Color _statusColor(SuggestionStatus status) => switch (status) {
        SuggestionStatus.pending => AppColors.moduleAmber,
        SuggestionStatus.underReview => AppColors.moduleSky,
        SuggestionStatus.approved || SuggestionStatus.published =>
          AppColors.moduleGreen,
        SuggestionStatus.rejected => const Color(0xFFDC2626),
        SuggestionStatus.archived => AppColors.textMuted,
      };

  String _timeLabel(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inDays <= 0) return 'suggestions.time_today'.tr();
    if (diff.inDays == 1) return 'suggestions.time_yesterday'.tr();
    return 'suggestions.time_days_ago'
        .tr(args: [toPersianNumber(diff.inDays)]);
  }

  Future<void> _share() async {
    await Clipboard.setData(
      ClipboardData(text: 'پیشنهاد «${_suggestion.title}» در پارلینک'),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('متن پیشنهاد کپی شد'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final statusColor = _statusColor(_suggestion.status);
    final supportPct = _suggestion.supportPercentage;
    final top = MediaQuery.paddingOf(context).top;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(8, top + 4, 8, 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    Color(0xFFF97316),
                    AppColors.moduleOrange,
                    Color(0xFFC2410C),
                  ],
                ),
                borderRadius:
                    BorderRadius.vertical(bottom: Radius.circular(28)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'suggestions.details_title'.tr(),
                          textAlign: TextAlign.center,
                          style: textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _share,
                        icon: const Icon(
                          Icons.ios_share_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor:
                              Colors.white.withValues(alpha: 0.22),
                          child: const Icon(
                            Icons.person_outline_rounded,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _suggestion.authorName.isEmpty
                                    ? 'شما'
                                    : _suggestion.authorName,
                                style: textTheme.titleSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _timeLabel(_suggestion.createdAt),
                                style: textTheme.labelMedium?.copyWith(
                                  color: Colors.white.withValues(alpha: 0.88),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _Pill(
                              icon: ParlinkIcons.lamp,
                              label: _typeLabel(_suggestion.suggestionType).tr(),
                              color: AppColors.moduleOrange,
                            ),
                            _Pill(
                              label: _statusLabel(_suggestion.status).tr(),
                              color: statusColor,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Text(
                          _suggestion.title,
                          style: textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w900,
                            height: 1.45,
                            fontSize: 22,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _suggestion.description,
                          style: textTheme.bodyLarge?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.85,
                            fontSize: 15.5,
                          ),
                        ),
                        if (_suggestion.location.toDisplayText().isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              const Icon(
                                Icons.place_outlined,
                                size: 16,
                                color: AppColors.textMuted,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  _suggestion.location.toDisplayText(),
                                  style: textTheme.labelMedium?.copyWith(
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [
                          AppColors.moduleOrange.withValues(alpha: 0.08),
                          AppColors.surface,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.moduleOrange.withValues(alpha: 0.18),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'suggestions.support_score_title'.tr(),
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            SupportPriorityBadge(
                              supportCount: _suggestion.supportCount,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (supportPct == null)
                          Text(
                            'suggestions.feedback_empty'.tr(),
                            style: textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          )
                        else
                          Text(
                            'suggestions.support_percentage_value'.tr(
                              args: [toPersianNumber(supportPct)],
                            ),
                            style: textTheme.headlineSmall?.copyWith(
                              color: AppColors.moduleOrange,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        const SizedBox(height: 8),
                        Text(
                          'suggestions.support_count_value'.tr(
                            args: [toPersianNumber(_suggestion.supportCount)],
                          ),
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          'suggestions.not_useful_count_value'.tr(
                            args: [
                              toPersianNumber(_suggestion.notUsefulCount),
                            ],
                          ),
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        SupportMeter(supportCount: _suggestion.supportCount),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (!_canVote)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        'امکان حمایت و ثبت نظر پس از تأیید پیشنهاد فعال می‌شود.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: _ActionButton(
                            label: 'suggestions.feedback_support'.tr(),
                            icon: Icons.favorite_rounded,
                            isActive: _suggestion.userFeedback ==
                                SuggestionFeedback.support,
                            activeColor: AppColors.moduleOrange,
                            onTap: _hasVoted ? () {} : _toggleSupport,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                        child: _ActionButton(
                          label: 'suggestions.feedback_not_useful'.tr(),
                          icon: Icons.thumb_down_alt_outlined,
                          isActive: _suggestion.userFeedback ==
                              SuggestionFeedback.notUseful,
                          activeColor: AppColors.textMuted,
                          onTap: _hasVoted ? () {} : _toggleNotUseful,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.timeline_rounded, color: AppColors.primary, size: 20),
                      label: const Text(
                        'مسیر و زمان‌بندی بررسی پیشنهاد',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                        ),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SuggestionTimelinePage(suggestion: _suggestion),
                          ),
                        );
                      },
                    ),
                  ),
                  if (_suggestion.needsClarification) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: TextButton.icon(
                        icon: const Icon(Icons.edit_note_rounded, size: 20, color: Color(0xFFD97706)),
                        label: const Text(
                          'تکمیل و رفع نقص طرح',
                          style: TextStyle(
                            color: Color(0xFFD97706),
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CompleteExplanationPage(suggestion: _suggestion),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                  SizedBox(height: MediaQuery.paddingOf(context).bottom + 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.isActive,
    required this.activeColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isActive;
  final Color activeColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isActive
          ? activeColor.withValues(alpha: 0.12)
          : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isActive
              ? activeColor.withValues(alpha: 0.45)
              : AppColors.border,
          width: isActive ? 1.4 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isActive ? activeColor : AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: isActive
                            ? activeColor
                            : AppColors.textSecondary,
                        fontWeight: FontWeight.w700,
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
