import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/utils/persian_digits.dart';
import 'package:parlink_representatives_web/core/widgets/common.dart';
import 'package:parlink_representatives_web/core/widgets/parl_avatar.dart';
import 'package:parlink_representatives_web/core/widgets/status_chip.dart';
import 'package:parlink_representatives_web/domain/enums.dart';
import 'package:parlink_representatives_web/domain/models/citizens.dart';
import 'package:parlink_representatives_web/domain/models/suggestion.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';
import 'package:parlink_representatives_web/presentation/people/support_level_widgets.dart';

class SuggestionDetailPage extends StatelessWidget {
  const SuggestionDetailPage({super.key, required this.suggestionId});

  final String suggestionId;

  Future<void> _changeStatus(BuildContext context, Suggestion suggestion) async {
    final selected = await showOptionSheet<SuggestionStatus>(
      context,
      title: 'تغییر وضعیت پیشنهاد',
      options: [
        for (final status in SuggestionStatus.values)
          SheetOption(
            label: status.label,
            selected: status == suggestion.status,
            value: status,
          ),
      ],
    );
    if (selected == null || selected == suggestion.status || !context.mounted) {
      return;
    }
    final ok = await MockStore.instance.updateSuggestionStatus(
      suggestion.id,
      selected,
    );
    if (!context.mounted) return;
    if (ok) {
      showToast(context, 'وضعیت به «${selected.label}» تغییر کرد.');
    } else {
      showToast(context, 'ذخیره روی سرور ناموفق بود؛ وضعیت محلی اعمال شد.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: MockStore.instance,
      builder: (context, _) {
        final store = MockStore.instance;
        final suggestion = store.suggestionById(suggestionId);
        if (suggestion == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('پیشنهاد')),
            body: const EmptyState(
              icon: Icons.lightbulb_outline_rounded,
              title: 'پیشنهاد یافت نشد',
              subtitle: 'این پیشنهاد در داده‌های نمایشی وجود ندارد.',
            ),
          );
        }

        final colors = suggestionStatusColors(suggestion.status);

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Text('پیشنهاد ${toPersianDigits(suggestion.id)}'),
          ),
          bottomNavigationBar: SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: SizedBox(
                height: 48,
                child: FilledButton.icon(
                  onPressed: () => _changeStatus(context, suggestion),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.loop_rounded, size: 18),
                  label: const Text(
                    'تغییر وضعیت',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              GroupCard(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      ParlAvatar(
                        initials: suggestion.citizen.initials,
                        size: 48,
                        tintIndex: 3,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              suggestion.citizen.fullName,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'ساکن ${suggestion.citizen.city} · ${suggestion.dateLabel}',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      StatusChip(label: suggestion.status.label, colors: colors),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            suggestion.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800, height: 1.5),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      suggestion.description,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.8,
                          ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        CategoryChip(label: suggestion.category),
                        _VoteBadge(votes: suggestion.votes),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              InfoCard(
                padding: const EdgeInsets.all(16),
                child: SupportLevelMeter(supportCount: suggestion.votes),
              ),
              const SizedBox(height: 14),
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'پشتیبانان شهروند',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 12),
                    if (suggestion.supporters.isNotEmpty)
                      _SupportersRow(supporters: suggestion.supporters),
                    const SizedBox(height: 8),
                    Text(
                      '${toPersianNumber(suggestion.votes)} نفر از شهروندان از این پیشنهاد حمایت کرده‌اند.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.6,
                          ),
                    ),
                  ],
                ),
              ),
              if (suggestion.comments.isNotEmpty) ...[
                const SizedBox(height: 14),
                InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'دیدگاه‌ها (${toPersianNumber(suggestion.comments.length)})',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                      const SizedBox(height: 6),
                      for (final comment in suggestion.comments)
                        _CommentRow(comment: comment),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _VoteBadge extends StatelessWidget {
  const _VoteBadge({required this.votes});

  final int votes;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.thumb_up_alt_rounded,
            size: 14,
            color: AppColors.primaryDark,
          ),
          const SizedBox(width: 5),
          Text(
            toPersianNumber(votes),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.primaryDark,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}

class _SupportersRow extends StatelessWidget {
  const _SupportersRow({required this.supporters});

  final List<Citizen> supporters;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          for (var i = 0; i < supporters.length && i < 5; i++)
            Align(
              widthFactor: 0.72,
              child: ParlAvatar(
                initials: supporters[i].initials,
                size: 40,
                tintIndex: (i + 1) * 2,
              ),
            ),
        ],
      ),
    );
  }
}

class _CommentRow extends StatelessWidget {
  const _CommentRow({required this.comment});

  final SuggestionComment comment;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ParlAvatar(initials: _initials(comment.author), size: 34, tintIndex: 2),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          comment.author,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        comment.dateLabel,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.textMuted,
                              fontSize: 10.5,
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    comment.text,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.6,
                        ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '؟';
    String first(String s) => String.fromCharCode(s.runes.first);
    if (parts.length == 1) return first(parts.first);
    return '${first(parts.first)}${first(parts.last)}';
  }
}
