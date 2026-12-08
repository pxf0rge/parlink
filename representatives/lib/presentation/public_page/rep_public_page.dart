import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:parlink_representatives/core/api/rep_posts_api.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/utils/persian_digits.dart';
import 'package:parlink_representatives/core/widgets/common.dart';
import 'package:parlink_representatives/core/widgets/parl_avatar.dart';
import 'package:parlink_representatives/core/widgets/rich_body_view.dart';
import 'package:parlink_representatives/core/widgets/rep_video_player_page.dart';
import 'package:parlink_representatives/domain/store/mock_store.dart';
import 'package:parlink_representatives/presentation/activities/rep_activity_report_compose_page.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';

/// «صفحه عمومی من» — انتشار/حذف/پین مطالب روی API واقعی.
/// مسئول دفتر روی صفحهٔ نمایندهٔ پیوندشده (`supervisor`) کار می‌کند.
class RepPublicPage extends StatefulWidget {
  const RepPublicPage({super.key});

  @override
  State<RepPublicPage> createState() => _RepPublicPageState();
}

class _RepPublicPageState extends State<RepPublicPage> {
  bool _loading = true;
  String? _error;
  int _followerCount = 0;
  List<RepApiPost> _posts = const [];
  List<RepApiPost> _videos = const [];
  List<RepApiPost> _activityReports = const [];
  int _activeTab = 0; // 0: مطالب, 1: ویدیوها, 2: گزارش‌ها و فعالیت‌ها
  bool _uploadingVideo = false;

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
      final results = await Future.wait([
        RepPostsApi.fetchMyPage(),
        RepPostsApi.fetchMyActivityReports(),
      ]);
      if (!mounted) return;
      final data = results[0] as RepSpacePageData?;
      final reports = results[1] as List<RepApiPost>;
      if (data == null) {
        setState(() {
          _error = 'بارگذاری صفحه عمومی ناموفق بود.';
          _loading = false;
        });
        return;
      }
      setState(() {
        _followerCount = data.followerCount;
        _posts = data.posts;
        _videos = data.videos;
        _activityReports = reports;
        _loading = false;
      });
    } on RepPostsApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'بارگذاری صفحه عمومی ناموفق بود.';
        _loading = false;
      });
    }
  }

  Future<void> _openDedicatedPostCompose() async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => const RepActivityReportComposePage(initialChannel: 'post'),
      ),
    );
    if (ok == true && mounted) await _load();
  }

  Future<void> _editTimeline(RepApiPost post) async {
    final statusCtrl = TextEditingController(text: post.activityStatus ?? '');
    final steps = post.timeline
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final stepTitleCtrl = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('ویرایش روند پیگیری'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: statusCtrl,
                  decoration: const InputDecoration(
                    labelText: 'وضعیت فعلی پیگیری',
                    hintText: 'مثلاً: در حال بررسی کمیسیون',
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'مراحل پیگیری:',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
                const SizedBox(height: 6),
                for (var i = 0; i < steps.length; i++)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: Checkbox(
                      value: steps[i]['done'] == true,
                      onChanged: (v) {
                        setDialogState(() {
                          steps[i]['done'] = v == true;
                        });
                      },
                    ),
                    title: Text((steps[i]['title'] ?? steps[i]['label'] ?? '').toString()),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, size: 18, color: AppColors.error),
                      onPressed: () => setDialogState(() => steps.removeAt(i)),
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: stepTitleCtrl,
                        decoration: const InputDecoration(
                          hintText: 'افزودن مرحله جدید...',
                          isDense: true,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_rounded, color: AppColors.primary),
                      onPressed: () {
                        final t = stepTitleCtrl.text.trim();
                        if (t.isEmpty) return;
                        setDialogState(() {
                          steps.add({'title': t, 'done': false});
                          stepTitleCtrl.clear();
                        });
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('ذخیره و اطلاع‌رسانی'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || saved != true) return;
    try {
      final updated = await RepPostsApi.updatePost(
        post.id,
        body: post.body,
        activityStatus: statusCtrl.text.trim(),
        timeline: steps,
      );
      if (!mounted) return;
      if (updated == null) {
        showToast(context, 'به‌روزرسانی روند پیگیری ناموفق بود.');
        return;
      }
      showToast(context, 'روند پیگیری به‌روزرسانی شد و به مشترکین اطلاع داده شد.');
      await _load();
    } on RepPostsApiException catch (e) {
      if (mounted) showToast(context, e.message);
    }
  }

  Future<void> _composeActivityReport() async {
    final channel = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.event_note_rounded),
              title: const Text('ثبت فعالیت'),
              subtitle: const Text('بازدید، جلسه، نشست — با تصویر بین متن'),
              onTap: () => Navigator.pop(context, 'activity'),
            ),
            ListTile(
              leading: const Icon(Icons.description_rounded),
              title: const Text('ثبت گزارش'),
              subtitle: const Text('صورتجلسه و گزارش عملکرد'),
              onTap: () => Navigator.pop(context, 'report'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (channel == null || !mounted) return;
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RepActivityReportComposePage(initialChannel: channel),
      ),
    );
    if (ok == true && mounted) await _load();
  }

  Future<void> _compose() async {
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

    if (choice == null || !mounted) return;

    if (choice == 'rich') {
      final ok = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => const RepActivityReportComposePage(initialChannel: 'post'),
        ),
      );
      if (ok == true && mounted) await _load();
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
              decoration: const InputDecoration(
                labelText: 'متن مطلب (عام و مردمی)',
              ),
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

    if (!mounted || confirmed != true) return;
    final body = bodyController.text.trim();
    if (body.isEmpty) {
      showToast(context, 'متن مطلب نمی‌تواند خالی باشد.');
      return;
    }

    try {
      final post = await RepPostsApi.createPost(
        title: titleController.text.trim().isEmpty
            ? null
            : titleController.text.trim(),
        body: body,
      );
      if (!mounted) return;
      if (post == null) {
        showToast(context, 'انتشار مطلب ناموفق بود.');
        return;
      }
      showToast(context, 'مطلب در صفحه عمومی منتشر شد.');
      await _load();
    } on RepPostsApiException catch (e) {
      if (!mounted) return;
      showToast(context, e.message);
    }
  }

  Future<void> _composeVideo() async {
    final picker = ImagePicker();
    final picked = await picker.pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(minutes: 10),
    );
    if (picked == null || !mounted) return;

    final titleController = TextEditingController();
    final captionController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('انتشار ویدیو'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'فایل: ${picked.name}',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: 'عنوان (اختیاری)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: captionController,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'کپشن ویدیو'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('انتشار'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    setState(() => _uploadingVideo = true);
    try {
      final post = await RepPostsApi.createVideoPost(
        videoFile: File(picked.path),
        caption: captionController.text.trim(),
        title: titleController.text.trim().isEmpty
            ? null
            : titleController.text.trim(),
      );
      if (!mounted) return;
      if (post == null) {
        showToast(context, 'انتشار ویدیو ناموفق بود.');
        return;
      }
      showToast(context, 'ویدیو منتشر شد.');
      await _load();
    } on RepPostsApiException catch (e) {
      if (!mounted) return;
      showToast(context, e.message);
    } catch (_) {
      if (!mounted) return;
      showToast(context, 'انتشار ویدیو ناموفق بود.');
    } finally {
      if (mounted) setState(() => _uploadingVideo = false);
    }
  }

  Future<void> _togglePin(RepApiPost post) async {
    try {
      final updated = await RepPostsApi.pinPost(
        post.id,
        pinned: !post.isPinned,
      );
      if (!mounted) return;
      if (updated == null) {
        showToast(context, 'عملیات پین ناموفق بود.');
        return;
      }
      showToast(
        context,
        updated.isPinned ? 'به‌عنوان گفتگوی هفته پین شد.' : 'پین برداشته شد.',
      );
      await _load();
    } on RepPostsApiException catch (e) {
      if (!mounted) return;
      showToast(context, e.message);
    }
  }

  Future<void> _delete(RepApiPost post) async {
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
    final deleted = await RepPostsApi.deletePost(post.id);
    if (!mounted) return;
    if (!deleted) {
      showToast(context, 'حذف ناموفق بود.');
      return;
    }
    showToast(context, 'مطلب حذف شد.');
    await _load();
  }

  Future<void> _editPost(RepApiPost post) async {
    final titleController = TextEditingController(text: post.title ?? '');
    final topicController = TextEditingController(text: post.topic ?? '');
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

    if (!mounted || confirmed != true) return;
    final newBody = bodyController.text.trim();
    if (newBody.isEmpty) {
      showToast(context, 'متن مطلب نمی‌تواند خالی باشد.');
      return;
    }

    try {
      final updated = await RepPostsApi.updatePost(
        post.id,
        title: titleController.text.trim().isEmpty ? null : titleController.text.trim(),
        topic: topicController.text.trim().isEmpty ? null : topicController.text.trim(),
        body: newBody,
      );
      if (!mounted) return;
      if (updated == null) {
        showToast(context, 'ویرایش مطلب با خطا مواجه شد.');
        return;
      }
      showToast(context, 'مطلب با موفقیت ویرایش شد.');
      await _load();
    } on RepPostsApiException catch (e) {
      if (!mounted) return;
      showToast(context, e.message);
    } catch (_) {
      if (!mounted) return;
      showToast(context, 'خطا در ذخیره تغییرات مطلب.');
    }
  }

  void _showComments(RepApiPost post) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => _CommentsSheet(
        post: post,
        onCommentsUpdated: _load,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = MockStore.instance;
    final rep = store.representative;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: AppColors.textPrimary,
        title: Text(
          store.isOfficeChief ? 'مطالب صفحه نماینده' : 'صفحه عمومی من',
        ),
        actions: [
          if (_uploadingVideo)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          IconButton(
            tooltip: 'بازخوانی',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _load,
          ),
          const SizedBox(width: 6),
        ],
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
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  GroupCard(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        ParlAvatar(
                          initials: rep.initials,
                          size: 56,
                          tintIndex: 0,
                          ring: true,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                rep.greetingName.isEmpty
                                    ? rep.fullName
                                    : rep.greetingName,
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                store.isOfficeChief
                                    ? 'مدیریت صفحه نماینده'
                                    : 'نماینده مردم ${rep.district}',
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _StatPill(
                        icon: Icons.people_outline_rounded,
                        value: _followerCount,
                        label: 'دنبال‌کننده',
                      ),
                      const SizedBox(width: 8),
                      _StatPill(
                        icon: Icons.article_outlined,
                        value: _posts.length,
                        label: 'مطلب',
                      ),
                      const SizedBox(width: 8),
                      _StatPill(
                        icon: Icons.videocam_outlined,
                        value: _videos.length,
                        label: 'ویدیو',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _SquareActionTile(
                        icon: Icons.article_outlined,
                        label: 'انتشار مطلب',
                        color: AppColors.primary,
                        onTap: _openDedicatedPostCompose,
                      ),
                      const SizedBox(width: 8),
                      _SquareActionTile(
                        icon: Icons.videocam_rounded,
                        label: 'انتشار ویدیو',
                        color: AppColors.accent,
                        onTap: _uploadingVideo ? null : _composeVideo,
                      ),
                      const SizedBox(width: 8),
                      _SquareActionTile(
                        icon: Icons.event_note_rounded,
                        label: 'ثبت فعالیت و گزارش',
                        color: AppColors.primaryDark,
                        onTap: _composeActivityReport,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _PublicTabSwitcher(
                    activeIndex: _activeTab,
                    onChanged: (idx) => setState(() => _activeTab = idx),
                  ),
                  const SizedBox(height: 14),
                  if (_activeTab == 0) ...[
                    if (_posts.isEmpty)
                      const InfoCard(child: Text('هنوز مطلبی منتشر نشده است.'))
                    else
                      for (final post in _posts) ...[
                        _ApiPostCard(
                          post: post,
                          onPin: () => _togglePin(post),
                          onDelete: () => _delete(post),
                          onEdit: () => _editPost(post),
                          onComments: () => _showComments(post),
                        ),
                        const SizedBox(height: 10),
                      ],
                  ] else if (_activeTab == 1) ...[
                    if (_videos.isEmpty)
                      const InfoCard(child: Text('هنوز ویدیویی منتشر نشده است.'))
                    else
                      for (final post in _videos) ...[
                        _ApiPostCard(
                          post: post,
                          onPin: () => _togglePin(post),
                          onDelete: () => _delete(post),
                          onEdit: () => _editPost(post),
                          onComments: () => _showComments(post),
                        ),
                        const SizedBox(height: 10),
                      ],
                  ] else ...[
                    if (_activityReports.isEmpty)
                      const InfoCard(child: Text('هنوز گزارش یا فعالیتی ثبت نشده است.'))
                    else
                      for (final post in _activityReports) ...[
                        _ApiPostCard(
                          post: post,
                          onPin: () => _togglePin(post),
                          onDelete: () => _delete(post),
                          onEdit: () => _editPost(post),
                          onEditTimeline: () => _editTimeline(post),
                          onComments: () => _showComments(post),
                        ),
                        const SizedBox(height: 10),
                      ],
                  ],
                ],
              ),
            ),
    );
  }
}

class _SquareActionTile extends StatelessWidget {
  const _SquareActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            height: 92,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withValues(alpha: 0.22)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, size: 20, color: color),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PublicTabSwitcher extends StatelessWidget {
  const _PublicTabSwitcher({
    required this.activeIndex,
    required this.onChanged,
  });

  final int activeIndex;
  final ValueChanged<int> onChanged;

  static const _tabs = [
    'مطالب منتشر شده',
    'ویدیوها',
    'گزارش‌ها و فعالیت‌ها',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          for (var i = 0; i < _tabs.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                  decoration: BoxDecoration(
                    color: activeIndex == i ? AppColors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _tabs[i],
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: activeIndex == i ? FontWeight.w800 : FontWeight.w600,
                      color: activeIndex == i ? Colors.white : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
        ],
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
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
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

class _ApiPostCard extends StatelessWidget {
  const _ApiPostCard({
    required this.post,
    required this.onPin,
    required this.onDelete,
    required this.onEdit,
    required this.onComments,
    this.onEditTimeline,
  });

  final RepApiPost post;
  final VoidCallback onPin;
  final VoidCallback onDelete;
  final VoidCallback onEdit;
  final VoidCallback onComments;
  final VoidCallback? onEditTimeline;

  @override
  Widget build(BuildContext context) {
    return GroupCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (post.isVideo)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.videocam_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'ویدیو',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if ((post.mediaLabel ?? '').isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        post.mediaLabel!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          if (post.isPinned)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8E7C2),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.push_pin_rounded,
                      size: 13,
                      color: Color(0xFF9A6A00),
                    ),
                    SizedBox(width: 4),
                    Text(
                      'گفتگوی هفته',
                      style: TextStyle(
                        color: Color(0xFF9A6A00),
                        fontWeight: FontWeight.w800,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if ((post.topic ?? '').isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  post.topic!,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          if ((post.title ?? '').isNotEmpty)
            Text(
              post.title!,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
          if ((post.title ?? '').isNotEmpty) const SizedBox(height: 6),
          if (post.isVideo && (post.mediaUrl ?? '').trim().isNotEmpty) ...[
            _VideoPreviewCard(
              videoUrl: _resolveVideoUrl(post.mediaUrl!.trim()),
              title: (post.title ?? '').trim().isNotEmpty
                  ? post.title!
                  : (post.mediaLabel ?? 'ویدیو'),
              caption: post.body,
            ),
            const SizedBox(height: 10),
          ],
          RichBodyView(body: post.body),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 4,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.favorite_outline_rounded,
                      size: 16,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      toPersianNumber(post.likeCount),
                      style: Theme.of(
                        context,
                      ).textTheme.labelSmall?.copyWith(color: AppColors.textMuted),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: onComments,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 4,
                        ),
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
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (onEditTimeline != null)
                      IconButton(
                        tooltip: 'ویرایش روند پیگیری',
                        onPressed: onEditTimeline,
                        icon: const Icon(Icons.timeline_rounded, size: 20, color: AppColors.primary),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                        visualDensity: VisualDensity.compact,
                      ),
                    IconButton(
                      tooltip: 'ویرایش مطلب',
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                      visualDensity: VisualDensity.compact,
                    ),
                    TextButton(
                      onPressed: onPin,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                      child: Text(
                        post.isPinned ? 'برداشتن پین' : 'پین به گفتگوی هفته',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    IconButton(
                      tooltip: 'حذف',
                      onPressed: onDelete,
                      icon: const Icon(Icons.delete_outline_rounded, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentsSheet extends StatefulWidget {
  const _CommentsSheet({
    required this.post,
    required this.onCommentsUpdated,
  });

  final RepApiPost post;
  final VoidCallback onCommentsUpdated;

  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  bool _loading = true;
  String? _error;
  List<RepPostComment> _comments = const [];
  final TextEditingController _commentCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await RepPostsApi.fetchComments(widget.post.id);
      if (!mounted) return;
      setState(() {
        _comments = list;
        _loading = false;
      });
    } on RepPostsApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'خطا در بارگذاری دیدگاه‌ها';
        _loading = false;
      });
    }
  }

  Future<void> _submit() async {
    final text = _commentCtrl.text.trim();
    if (text.isEmpty) return;

    setState(() => _submitting = true);
    try {
      final comment = await RepPostsApi.addComment(widget.post.id, text);
      if (!mounted) return;
      if (comment == null) {
        showToast(context, 'ثبت دیدگاه ناموفق بود.');
        return;
      }
      _commentCtrl.clear();
      FocusScope.of(context).unfocus();
      showToast(context, 'دیدگاه شما با موفقیت ثبت شد.');
      widget.onCommentsUpdated();
      await _fetch();
    } on RepPostsApiException catch (e) {
      if (!mounted) return;
      showToast(context, e.message);
    } catch (_) {
      if (!mounted) return;
      showToast(context, 'ثبت دیدگاه ناموفق بود.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _delete(RepPostComment comment) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف دیدگاه'),
        content: const Text('آیا از حذف این دیدگاه اطمینان دارید؟'),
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

    try {
      final success = await RepPostsApi.deleteComment(comment.id);
      if (!mounted) return;
      if (!success) {
        showToast(context, 'حذف دیدگاه با خطا مواجه شد.');
        return;
      }
      showToast(context, 'دیدگاه حذف شد.');
      widget.onCommentsUpdated();
      await _fetch();
    } on RepPostsApiException catch (e) {
      if (!mounted) return;
      showToast(context, e.message);
    } catch (_) {
      if (!mounted) return;
      showToast(context, 'حذف دیدگاه با خطا مواجه شد.');
    }
  }

  @override
  Widget build(BuildContext context) {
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
                  'دیدگاه‌ها (${toPersianNumber(_comments.length)})',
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
          if ((widget.post.title ?? '').isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerRight,
                child: Text(
                  widget.post.title!,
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
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_error!),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _fetch,
                          child: const Text('تلاش مجدد'),
                        ),
                      ],
                    ),
                  )
                : _comments.isEmpty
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
                    itemCount: _comments.length,
                    separatorBuilder: (context, index) => const Divider(height: 16),
                    itemBuilder: (context, index) {
                      final comment = _comments[index];
                      return _CommentTile(
                        comment: comment,
                        onDelete: () => _delete(comment),
                        onReply: () {
                          _commentCtrl.text = '@${comment.authorName} ';
                          _commentCtrl.selection = TextSelection.fromPosition(
                            TextPosition(offset: _commentCtrl.text.length),
                          );
                        },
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
                  icon: _submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 18),
                  onPressed: _submitting ? null : _submit,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({
    required this.comment,
    required this.onDelete,
    this.onReply,
  });

  final RepPostComment comment;
  final VoidCallback onDelete;
  final VoidCallback? onReply;

  @override
  Widget build(BuildContext context) {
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
                  if (comment.createdAt != null)
                    Text(
                      _formatDateTime(comment.createdAt),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 10.5,
                      ),
                    ),
                  const SizedBox(width: 4),
                  if (onReply != null) ...[
                    InkWell(
                      onTap: onReply,
                      child: Text(
                        'پاسخ',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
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
                    onPressed: onDelete,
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
  }
}

String _formatDateTime(String? raw) {
  if (raw == null || raw.isEmpty) return '';
  final dt = DateTime.tryParse(raw)?.toLocal();
  if (dt == null) return raw;
  final j = Jalali.fromDateTime(dt);
  final h = dt.hour.toString().padLeft(2, '0');
  final m = dt.minute.toString().padLeft(2, '0');
  final day = j.day.toString().padLeft(2, '0');
  final month = j.month.toString().padLeft(2, '0');
  return toPersianDigits('${j.year}/$month/$day $h:$m');
}

String _resolveVideoUrl(String raw) {
  final trimmed = raw.trim();
  if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
    return trimmed;
  }
  if (trimmed.startsWith('/parlink_backend/')) {
    return 'https://parlinkapp.ir$trimmed';
  }
  final normalized = trimmed.startsWith('/') ? trimmed.substring(1) : trimmed;
  return 'https://parlinkapp.ir/parlink_backend/$normalized';
}

class _VideoPreviewCard extends StatelessWidget {
  const _VideoPreviewCard({
    required this.videoUrl,
    required this.title,
    required this.caption,
  });

  final String videoUrl;
  final String title;
  final String caption;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => RepVideoPlayerPage(
                videoUrl: videoUrl,
                title: title,
                caption: caption,
              ),
            ),
          );
        },
        borderRadius: BorderRadius.circular(14),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0F3D3E), Color(0xFF1E293B)],
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        size: 38,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'پخش ویدیو',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                Positioned(
                  bottom: 8,
                  left: 10,
                  right: 10,
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 11.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

