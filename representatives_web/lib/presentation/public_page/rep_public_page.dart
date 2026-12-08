import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/api/rep_posts_api.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/utils/persian_digits.dart';
import 'package:parlink_representatives_web/core/widgets/common.dart';
import 'package:parlink_representatives_web/core/widgets/parl_avatar.dart';
import 'package:parlink_representatives_web/domain/models/rep_public_page.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';
import 'package:parlink_representatives_web/presentation/activities/rep_activity_report_compose_page.dart';
import 'package:parlink_representatives_web/presentation/public_page/rep_votes_manage_page.dart';

/// «صفحه عمومی من» — شبکه اجتماعی‌طور: پست‌های عام، لایوهای ذخیره‌شده،
/// دنبال‌کننده‌ها و آمار تعامل. همین صفحه بعداً به کاندیدها هم فروخته می‌شود.
class RepPublicPage extends StatelessWidget {
  const RepPublicPage({super.key});

  Future<void> _compose(BuildContext context, {required bool asLive}) async {
    if (asLive) {
      final titleController = TextEditingController();
      final bodyController = TextEditingController();

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('ذخیره لایو جدید'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'عنوان لایو'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: bodyController,
                maxLines: 4,
                decoration: const InputDecoration(labelText: 'توضیح لایو'),
              ),
              const SizedBox(height: 10),
              const Align(
                alignment: Alignment.centerRight,
                child: Text('مدت: ۶۰ دقیقه (نمونه دمو)'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('ذخیره لایو'),
            ),
          ],
        ),
      );

      if (confirmed != true || bodyController.text.trim().isEmpty) return;
      MockStore.instance.saveLive(
        title: titleController.text,
        body: bodyController.text,
        durationMin: 60,
      );
      if (context.mounted) showToast(context, 'لایو در صفحه عمومی ذخیره شد.');
      return;
    }

    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.short_text_rounded),
              title: const Text('یادداشت یا مطلب سریع'),
              subtitle: const Text('انتشار سریع متن و عنوان بدون تصویر'),
              onTap: () => Navigator.pop(context, 'quick'),
            ),
            ListTile(
              leading: const Icon(Icons.article_outlined),
              title: const Text('مطلب کامل (با عکس بین متن و روند پیگیری)'),
              subtitle: const Text('پاراگراف‌بندی، تصاویر اختصاصی بین متن و مراحل پیگیری'),
              onTap: () => Navigator.pop(context, 'rich'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (choice == null || !context.mounted) return;

    if (choice == 'rich') {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const RepActivityReportComposePage(initialChannel: 'post'),
        ),
      );
      return;
    }

    final titleController = TextEditingController();
    final bodyController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('انتشار مطلب سریع'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: 'عنوان مطلب (اختیاری)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: bodyController,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'متن مطلب (عام و مردمی)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('انتشار'),
          ),
        ],
      ),
    );

    if (confirmed != true || bodyController.text.trim().isEmpty) return;
    MockStore.instance.publishPublicPost(
      title: titleController.text,
      body: bodyController.text,
    );
    if (context.mounted) showToast(context, 'مطلب در صفحه عمومی منتشر شد.');
  }

  Future<void> _editPost(BuildContext context, RepPagePost post) async {
    final titleController = TextEditingController(text: post.title);
    final topicController = TextEditingController(text: post.topic);
    final bodyController = TextEditingController(text: post.body);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('ویرایش مطلب'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'عنوان مطلب (اختیاری)',
                  prefixIcon: Icon(Icons.title_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: topicController,
                decoration: const InputDecoration(
                  labelText: 'موضوع یا دسته‌بندی (اختیاری)',
                  prefixIcon: Icon(Icons.label_outline_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: bodyController,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'متن مطلب *',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ذخیره تغییرات'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    final newBody = bodyController.text.trim();
    if (newBody.isEmpty) {
      if (context.mounted) showToast(context, 'متن مطلب نمی‌تواند خالی باشد.');
      return;
    }

    MockStore.instance.updatePublicPost(
      id: post.id,
      title: titleController.text.trim().isEmpty ? null : titleController.text.trim(),
      topic: topicController.text.trim().isEmpty ? null : topicController.text.trim(),
      body: newBody,
    );
    if (context.mounted) showToast(context, 'مطلب با موفقیت ویرایش شد.');
  }

  Future<void> _deletePost(BuildContext context, RepPagePost post) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف مطلب'),
        content: const Text('این مطلب حذف شود؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    MockStore.instance.deletePublicPost(post.id);
    if (context.mounted) showToast(context, 'مطلب حذف شد.');
  }

  void _showComments(BuildContext context, RepPagePost post) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _WebCommentsSheet(post: post),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = MockStore.instance;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        title: const Text('صفحه عمومی من'),
        actions: [
          IconButton(
            tooltip: 'آرا و مواضع / پروفایل',
            icon: const Icon(Icons.how_to_vote_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const RepVotesManagePage()),
              );
            },
          ),
          IconButton(
            tooltip: 'ثبت فعالیت / گزارش',
            icon: const Icon(Icons.note_add_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const RepActivityReportComposePage(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'ذخیره لایو',
            icon: const Icon(Icons.videocam_rounded),
            onPressed: () => _compose(context, asLive: true),
          ),
          IconButton(
            tooltip: 'انتشار مطلب',
            icon: const Icon(Icons.edit_rounded),
            onPressed: () => _compose(context, asLive: false),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final rep = store.representative;
          final stats = store.publicPageStats;
          final posts = store.publicPosts;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              // سربرگ شبکه اجتماعی
              GroupCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    ParlAvatar(initials: rep.initials, size: 56, tintIndex: 0, ring: true),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            rep.greetingName.isEmpty ? rep.fullName : rep.greetingName,
                            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'نماینده مردم ${rep.district}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              // آمار اجتماعی
              Row(
                children: [
                  _StatPill(
                    icon: Icons.people_outline_rounded,
                    value: stats.followerCount,
                    label: 'دنبال‌کننده',
                  ),
                  const SizedBox(width: 8),
                  _StatPill(
                    icon: Icons.article_outlined,
                    value: stats.postCount,
                    label: 'مطلب',
                  ),
                  const SizedBox(width: 8),
                  _StatPill(
                    icon: Icons.videocam_outlined,
                    value: stats.savedLiveCount,
                    label: 'لایو ذخیره‌شده',
                  ),
                  const SizedBox(width: 8),
                  _StatPill(
                    icon: Icons.favorite_outline_rounded,
                    value: stats.totalLikes,
                    label: 'پسند',
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SectionHeader(title: 'لایوهای ذخیره‌شده', actionLabel: ''),
              const SizedBox(height: 10),
              if (store.savedLives.isEmpty)
                const InfoCard(
                  child: Text('هنوز لایوی ذخیره نکرده‌اید.'),
                )
              else
                for (final live in store.savedLives) ...[
                  _LiveCard(live: live),
                  const SizedBox(height: 10),
                ],
              const SizedBox(height: 16),
              SectionHeader(title: 'مطالب صفحه عمومی', actionLabel: ''),
              const SizedBox(height: 10),
              for (final post in posts.where((p) => !p.isLive)) ...[
                _PostCard(
                  post: post,
                  onEdit: () => _editPost(context, post),
                  onDelete: () => _deletePost(context, post),
                  onComments: () => _showComments(context, post),
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'صفحه شما شبکه اجتماعی‌طور است — همین صفحه بعداً برای کاندیدها هم فعال می‌شود.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          children: [
            Icon(icon, size: 18, color: AppColors.primary),
            const SizedBox(height: 4),
            Text(
              toPersianNumber(value),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.textMuted,
                    fontSize: 10,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LiveCard extends StatelessWidget {
  const _LiveCard({required this.live});

  final RepPagePost live;

  @override
  Widget build(BuildContext context) {
    return GroupCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: const Color(0xFFC24E44).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.play_circle_fill_rounded,
              color: Color(0xFFC24E44),
              size: 26,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  live.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${live.mediaLabel} · ${live.liveDurationLabel} · ${toPersianNumber(live.views)} بازدید',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PostCard extends StatelessWidget {
  const _PostCard({
    required this.post,
    required this.onEdit,
    required this.onDelete,
    required this.onComments,
  });

  final RepPagePost post;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onComments;

  @override
  Widget build(BuildContext context) {
    return GroupCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (post.topic.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  post.topic,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          if (post.title.isNotEmpty)
            Text(
              post.title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
          if (post.title.isNotEmpty) const SizedBox(height: 6),
          Text(
            post.body,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.7,
                ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.favorite_outline_rounded, size: 16, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Text(
                toPersianNumber(post.likes),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
              ),
              const SizedBox(width: 10),
              InkWell(
                onTap: onComments,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        toPersianNumber(post.commentCount),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'دیدگاه‌ها',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.primary,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'ویرایش مطلب',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 20),
                visualDensity: VisualDensity.compact,
              ),
              IconButton(
                tooltip: 'حذف مطلب',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WebCommentsSheet extends StatefulWidget {
  const _WebCommentsSheet({required this.post});

  final RepPagePost post;

  @override
  State<_WebCommentsSheet> createState() => _WebCommentsSheetState();
}

class _WebCommentsSheetState extends State<_WebCommentsSheet> {
  final TextEditingController _commentCtrl = TextEditingController();

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;
    MockStore.instance.addCommentToPost(widget.post.id, text);
    _commentCtrl.clear();
    FocusScope.of(context).unfocus();
    showToast(context, 'دیدگاه شما ثبت شد.');
    setState(() {});
  }

  void _delete(RepPostComment comment) {
    MockStore.instance.deleteCommentFromPost(widget.post.id, comment.id);
    showToast(context, 'دیدگاه حذف شد.');
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final comments = MockStore.instance.getCommentsForPost(widget.post.id);

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                const Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'دیدگاه‌ها (${toPersianNumber(comments.length)})',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
          ),
          if (widget.post.title.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerRight,
                child: Text(
                  widget.post.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ),
          const Divider(height: 16),
          Expanded(
            child: comments.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 48,
                          color: AppColors.textMuted.withValues(alpha: 0.4),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'هنوز دیدگاهی برای این مطلب ثبت نشده است.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    itemCount: comments.length,
                    separatorBuilder: (context, index) => const Divider(height: 16),
                    itemBuilder: (context, index) {
                      final comment = comments[index];
                      final initials = comment.authorName.isNotEmpty
                          ? comment.authorName.characters.take(2).toString()
                          : 'کاربر';
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ParlAvatar(
                            initials: initials,
                            size: 36,
                            tintIndex: comment.userId % 6,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        comment.authorName,
                                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 17,
                                        color: AppColors.error,
                                      ),
                                      tooltip: 'حذف دیدگاه',
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      onPressed: () => _delete(comment),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  comment.body,
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.textPrimary,
                                    height: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  offset: const Offset(0, -2),
                  blurRadius: 6,
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentCtrl,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _submit(),
                    decoration: InputDecoration(
                      hintText: 'دیدگاه یا پاسخ شما...',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(color: AppColors.border),
                      ),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  icon: const Icon(Icons.send_rounded, size: 18),
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
