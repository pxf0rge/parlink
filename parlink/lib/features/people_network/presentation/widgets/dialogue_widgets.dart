import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/app_cached_image.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/people_network/domain/people_dialogue_models.dart';

class DialogueAssets {
  static const bannerFeed = 'assets/images/people_dialogue/banner_feed.png';
  static const bannerReview = 'assets/images/people_dialogue/banner_review.png';
  static const bannerActivity =
      'assets/images/people_dialogue/banner_activity.png';
  static const bannerToSuggestion =
      'assets/images/people_dialogue/banner_to_suggestion.png';
  static const bannerAttach = 'assets/images/people_dialogue/banner_attach.png';
  static const iconPhoto = 'assets/images/people_dialogue/icon_photo.png';
  static const iconDoc = 'assets/images/people_dialogue/icon_doc.png';
  static const iconPoll = 'assets/images/people_dialogue/icon_poll.png';
  static const iconDraft = 'assets/images/people_dialogue/icon_draft.png';
  static const iconNeedsEdit =
      'assets/images/people_dialogue/icon_needs_edit.png';
  static const iconReport = 'assets/images/people_dialogue/icon_report.png';
  static const iconActivity = 'assets/images/people_dialogue/icon_activity.png';
}

class DialogueHeroBanner extends StatelessWidget {
  const DialogueHeroBanner({
    super.key,
    required this.asset,
    required this.title,
    this.subtitle,
    this.height = 150,
  });

  final String asset;
  final String title;
  final String? subtitle;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.18),
        ),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color(0xFFE3F7F4),
            Color(0xFFD9F0ED),
            Color(0xFFDCEEFB),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            left: -6,
            bottom: -10,
            child: Image.asset(
              asset,
              height: height * 0.92,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(18, 16, 120, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      subtitle!,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.45,
                          ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DialogueAuthorAvatar extends StatelessWidget {
  const DialogueAuthorAvatar({
    super.key,
    required this.author,
    this.size = 40,
  });

  final PeopleAuthor author;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = author.avatarUrl;
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: AppColors.backgroundAccent,
      backgroundImage: appCachedImageProvider(url),
      child: url == null || url.isEmpty
          ? Text(
              author.initials,
              style: TextStyle(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w700,
                fontSize: size * 0.32,
              ),
            )
          : null,
    );
  }
}

class DialoguePostCard extends StatelessWidget {
  const DialoguePostCard({
    super.key,
    required this.post,
    required this.onTap,
    this.onSave,
    this.onVote,
  });

  final PeoplePost post;
  final VoidCallback onTap;
  final VoidCallback? onSave;
  final ValueChanged<int>? onVote;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  DialogueAuthorAvatar(author: post.author, size: 38),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          post.author.fullName,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          [
                            if (post.districtLabel.isNotEmpty)
                              post.districtLabel,
                            if (post.timeLabel.isNotEmpty) post.timeLabel,
                          ].join(' · '),
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (post.status != PeoplePostStatus.published)
                    _StatusChip(status: post.status),
                ],
              ),
              if (post.topic != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundAccent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    post.topic!.title,
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                post.title,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                post.preview,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              if (post.linkedResolutionTitle != null ||
                  post.linkedCouncilSuggestionTitle != null ||
                  post.linkedLawId != null ||
                  post.linkedSuggestionId != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.backgroundAccent.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.link_rounded, size: 14, color: AppColors.primaryDark),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          post.linkedResolutionTitle != null
                              ? 'مصوبه: ${post.linkedResolutionTitle}'
                              : post.linkedCouncilSuggestionTitle != null
                                  ? 'پیشنهاد شورا: ${post.linkedCouncilSuggestionTitle}'
                                  : post.linkedLawId != null
                                      ? 'قانون شماره ${post.linkedLawId}'
                                      : 'پیشنهاد شماره ${post.linkedSuggestionId}',
                          style: textTheme.labelSmall?.copyWith(
                            color: AppColors.primaryDark,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (post.imageUrl != null && post.imageUrl!.isNotEmpty) ...[
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: AppCachedNetworkImage(
                      imageUrl: post.imageUrl!,
                      fit: BoxFit.cover,
                      errorWidget: Container(
                        color: AppColors.divider,
                        alignment: Alignment.center,
                        child: const Icon(Icons.broken_image_outlined),
                      ),
                    ),
                  ),
                ),
              ],
              if (post.poll != null) ...[
                const SizedBox(height: 12),
                DialoguePollBlock(
                  poll: post.poll!,
                  onVote: onVote,
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    Icons.chat_bubble_outline_rounded,
                    size: 18,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    toPersianDigits('${post.replyCount}'),
                    style: textTheme.labelMedium?.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(width: 16),
                  InkWell(
                    onTap: onSave,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            post.savedByMe
                                ? Icons.bookmark_rounded
                                : Icons.bookmark_border_rounded,
                            size: 18,
                            color: post.savedByMe
                                ? AppColors.primaryDark
                                : AppColors.textMuted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            toPersianDigits('${post.saveCount}'),
                            style: textTheme.labelMedium?.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.backgroundAccent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'مشاهده گفتگو',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DialoguePollBlock extends StatelessWidget {
  const DialoguePollBlock({
    super.key,
    required this.poll,
    this.onVote,
  });

  final PeoplePoll poll;
  final ValueChanged<int>? onVote;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final voted = poll.myOptionId != null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF3FAF8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset(DialogueAssets.iconPoll, width: 28, height: 28),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  poll.question,
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...poll.options.map((opt) {
            final ratio =
                poll.totalVotes == 0 ? 0.0 : opt.votes / poll.totalVotes;
            final selected = poll.myOptionId == opt.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                onTap: voted || onVote == null ? null : () => onVote!(opt.id),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected
                          ? AppColors.primary
                          : AppColors.border,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      if (voted)
                        FractionallySizedBox(
                          widthFactor: ratio.clamp(0.0, 1.0),
                          child: Container(
                            height: 42,
                            color: AppColors.primary.withValues(alpha: 0.16),
                          ),
                        ),
                      SizedBox(
                        height: 42,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  opt.label,
                                  style: textTheme.bodyMedium?.copyWith(
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                              if (voted)
                                Text(
                                  '${toPersianDigits('${(ratio * 100).round()}')}٪',
                                  style: textTheme.labelMedium?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          Text(
            '${toPersianDigits('${poll.totalVotes}')} رأی',
            style: textTheme.labelSmall?.copyWith(color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final PeoplePostStatus status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      PeoplePostStatus.draft => AppColors.textMuted,
      PeoplePostStatus.needsEdit => AppColors.moduleOrange,
      PeoplePostStatus.pendingReview => AppColors.moduleAmber,
      PeoplePostStatus.hidden => AppColors.moduleRose,
      PeoplePostStatus.published => AppColors.primaryDark,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        status.label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

Future<String?> showDialogueReportSheet(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) {
      String selectedReason = 'personal_info';
      final explanationController = TextEditingController();

      final reasons = [
        ('personal_info', 'اطلاعات شخصی'),
        ('harassment', 'توهین یا آزار'),
        ('irrelevant_ad', 'تبلیغ یا محتوای نامرتبط'),
        ('other', 'دلیل دیگر'),
      ];

      return StatefulBuilder(
        builder: (context, setSheetState) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  12,
                  20,
                  MediaQuery.of(context).viewInsets.bottom + 20,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.divider,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Image.asset(
                            DialogueAssets.iconReport,
                            width: 38,
                            height: 38,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.flag_rounded,
                              color: Color(0xFFD9383A),
                              size: 32,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            'گزارش پست',
                            style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'علت گزارش را انتخاب کنید.',
                        style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                      ),
                      const SizedBox(height: 8),
                      ...reasons.map(
                        (r) => RadioListTile<String>(
                          value: r.$1,
                          groupValue: selectedReason,
                          onChanged: (val) {
                            if (val != null) {
                              setSheetState(() => selectedReason = val);
                            }
                          },
                          title: Text(
                            r.$2,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          activeColor: const Color(0xFF005944),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'توضیح کوتاه (اختیاری)',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1A332B),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: explanationController,
                        maxLines: 2,
                        style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13),
                        decoration: InputDecoration(
                          hintText: 'چه چیزی نیاز به بررسی دارد؟',
                          hintStyle: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 12.5,
                            color: Color(0xFF9EB3AA),
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF9FBFA),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFFD6E4DE)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: Color(0xFFD6E4DE)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              onPressed: () => Navigator.pop(ctx, selectedReason),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF005944),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'ارسال گزارش',
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(ctx),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF6E857C),
                                side: const BorderSide(color: Color(0xFFD6E4DE)),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text(
                                'انصراف',
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontWeight: FontWeight.w700,
                                ),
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
        },
      );
    },
  );
}
