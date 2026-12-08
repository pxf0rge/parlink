import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:parlink_representatives/core/api/rep_posts_api.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/utils/persian_digits.dart';
import 'package:parlink_representatives/core/widgets/common.dart';
import 'package:parlink_representatives/domain/models/rich_body.dart';

/// کلاس مدل مراحل روند پیگیری با امکان افزودن و ویرایش داینامیک
class _TimelineStep {
  _TimelineStep({
    required this.id,
    required String title,
    this.status = 'done',
  }) : controller = TextEditingController(text: title);

  final String id;
  final TextEditingController controller;
  String status; // 'done', 'in_progress', 'waiting'

  String get title => controller.text.trim();

  void dispose() => controller.dispose();
}

/// ثبت فعالیت، گزارش یا مطلب با امکان قرار دادن تصویر وسط متن و روند پیگیری واقعی.
class RepActivityReportComposePage extends StatefulWidget {
  const RepActivityReportComposePage({
    this.initialChannel = 'activity',
    super.key,
  });

  /// `activity` یا `report` یا `post`
  final String initialChannel;

  @override
  State<RepActivityReportComposePage> createState() =>
      _RepActivityReportComposePageState();
}

class _RepActivityReportComposePageState
    extends State<RepActivityReportComposePage> {
  late String _channel;
  final _titleCtrl = TextEditingController();
  final _topicCtrl = TextEditingController();
  final List<_ComposeBlock> _blocks = [_ComposeBlock.text()];
  final List<_TimelineStep> _timelineSteps = [];
  bool _showTimeline = false;
  bool _saving = false;
  bool _uploadingImage = false;
  String _category = 'meeting';
  String _status = 'held';

  @override
  void initState() {
    super.initState();
    _channel = widget.initialChannel;
    if (_channel != 'report' && _channel != 'post') {
      _channel = 'activity';
    }
    if (_channel == 'report') {
      _status = 'published';
    }
    // اگر در ابتدا دسته پیگیری بود یا کاربر نیاز داشت
    if (_category == 'followup') {
      _showTimeline = true;
      _initDefaultTimeline();
    }
  }

  void _initDefaultTimeline() {
    if (_timelineSteps.isEmpty) {
      _timelineSteps.addAll([
        _TimelineStep(
          id: UniqueKey().toString(),
          title: 'بررسی اولیه و ثبت موضوع',
          status: 'done',
        ),
        _TimelineStep(
          id: UniqueKey().toString(),
          title: 'مکاتبه و جلسه با دستگاه اجرایی',
          status: 'in_progress',
        ),
      ]);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _topicCtrl.dispose();
    for (final b in _blocks) {
      b.dispose();
    }
    for (final s in _timelineSteps) {
      s.dispose();
    }
    super.dispose();
  }

  Future<void> _addImage() async {
    if (_uploadingImage) return;
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1920,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    setState(() => _uploadingImage = true);
    try {
      final uploaded = await RepPostsApi.uploadInlineImage(File(picked.path));
      if (!mounted) return;
      if (uploaded == null) {
        showToast(context, 'آپلود تصویر ناموفق بود.');
        return;
      }
      setState(() {
        _blocks.add(_ComposeBlock.image(url: uploaded.url));
        _blocks.add(_ComposeBlock.text());
      });
      showToast(context, 'تصویر اضافه شد.');
    } on RepPostsApiException catch (e) {
      if (!mounted) return;
      showToast(context, e.message);
    } catch (_) {
      if (!mounted) return;
      showToast(context, 'آپلود تصویر ناموفق بود.');
    } finally {
      if (mounted) setState(() => _uploadingImage = false);
    }
  }

  void _removeBlock(int index) {
    if (_blocks.length <= 1) return;
    final block = _blocks[index];
    setState(() {
      _blocks.removeAt(index);
      block.dispose();
      if (_blocks.isEmpty || _blocks.every((b) => b.isImage)) {
        _blocks.add(_ComposeBlock.text());
      }
    });
  }

  void _addTimelineStep() {
    setState(() {
      _timelineSteps.add(
        _TimelineStep(
          id: UniqueKey().toString(),
          title: '',
          status: 'waiting',
        ),
      );
    });
  }

  void _removeTimelineStep(int index) {
    final step = _timelineSteps[index];
    setState(() {
      _timelineSteps.removeAt(index);
      step.dispose();
    });
  }

  Future<void> _publish() async {
    final title = _titleCtrl.text.trim();
    final richBlocks = <RichBodyBlock>[];
    for (final b in _blocks) {
      if (b.isImage) {
        richBlocks.add(RichImageBlock(url: b.url!, caption: b.caption));
      } else {
        final t = b.textController?.text.trim() ?? '';
        if (t.isNotEmpty) richBlocks.add(RichTextBlock(t));
      }
    }
    final body = RichBodyCodec.encode(richBlocks);
    if (title.isEmpty && body.isEmpty) {
      showToast(context, 'عنوان یا متن را وارد کنید.');
      return;
    }

    final validTimeline = _showTimeline && _timelineSteps.isNotEmpty
        ? _timelineSteps
            .where((s) => s.title.isNotEmpty)
            .map((s) => {'title': s.title, 'status': s.status})
            .toList()
        : null;

    setState(() => _saving = true);
    try {
      final post = await RepPostsApi.createPost(
        title: title.isEmpty ? null : title,
        topic: _topicCtrl.text.trim().isEmpty ? null : _topicCtrl.text.trim(),
        body: body.isEmpty ? title : body,
        channel: _channel == 'post' ? 'feed' : _channel,
        activityCategory: _channel == 'post' ? null : _category,
        activityStatus: _channel == 'post' ? null : _status,
        timeline: validTimeline,
      );
      if (!mounted) return;
      if (post == null) {
        showToast(context, 'انتشار ناموفق بود.');
        return;
      }
      final msg = switch (_channel) {
        'post' => 'مطلب با موفقیت منتشر شد.',
        'report' => 'گزارش با موفقیت منتشر شد.',
        _ => 'فعالیت با موفقیت منتشر شد.',
      };
      showToast(context, msg);
      Navigator.of(context).pop(true);
    } on RepPostsApiException catch (e) {
      if (!mounted) return;
      showToast(context, e.message);
    } catch (_) {
      if (!mounted) return;
      showToast(context, 'انتشار ناموفق بود.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isReport = _channel == 'report';
    final isPost = _channel == 'post';
    final accent = switch (_channel) {
      'report' => AppColors.primaryDark,
      'post' => const Color(0xFF0284C7),
      _ => AppColors.primary,
    };

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          switch (_channel) {
            'post' => 'انتشار مطلب عمومی',
            'report' => 'ثبت گزارش عملکرد',
            _ => 'ثبت فعالیت نماینده',
          },
        ),
        actions: [
          if (_saving || _uploadingImage)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            TextButton(
              onPressed: _publish,
              child: const Text(
                'انتشار',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'activity',
                label: Text('فعالیت'),
                icon: Icon(Icons.event_note_rounded, size: 18),
              ),
              ButtonSegment(
                value: 'report',
                label: Text('گزارش'),
                icon: Icon(Icons.description_rounded, size: 18),
              ),
              ButtonSegment(
                value: 'post',
                label: Text('مطلب'),
                icon: Icon(Icons.article_rounded, size: 18),
              ),
            ],
            selected: {_channel},
            onSelectionChanged: (v) => setState(() {
              _channel = v.first;
              if (_channel == 'report') _status = 'published';
            }),
          ),
          const SizedBox(height: 12),
          if (!isPost) ...[
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _category,
                    decoration: const InputDecoration(
                      labelText: 'دسته',
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    items: const [
                      DropdownMenuItem(value: 'meeting', child: Text('نشست')),
                      DropdownMenuItem(value: 'followup', child: Text('پیگیری')),
                      DropdownMenuItem(value: 'visit', child: Text('بازدید')),
                      DropdownMenuItem(value: 'other', child: Text('سایر')),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _category = v ?? 'meeting';
                        if (_category == 'followup') {
                          _showTimeline = true;
                          _initDefaultTimeline();
                        }
                      });
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _status,
                    decoration: const InputDecoration(
                      labelText: 'وضعیت',
                      filled: true,
                      fillColor: Colors.white,
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'in_progress',
                        child: Text('در حال پیگیری'),
                      ),
                      DropdownMenuItem(value: 'held', child: Text('برگزار شد')),
                      DropdownMenuItem(
                        value: 'published',
                        child: Text('گزارش منتشر شد'),
                      ),
                      DropdownMenuItem(value: 'done', child: Text('انجام شد')),
                    ],
                    onChanged: (v) => setState(() => _status = v ?? 'held'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          TextField(
            controller: _titleCtrl,
            decoration: InputDecoration(
              labelText: isReport
                  ? 'عنوان گزارش'
                  : (isPost ? 'عنوان مطلب' : 'عنوان فعالیت'),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _topicCtrl,
            decoration: const InputDecoration(
              labelText: 'موضوع / حوزه (اختیاری)',
              filled: true,
              fillColor: Colors.white,
            ),
          ),
          const SizedBox(height: 18),

          // بخش مراحل روند پیگیری (تایم‌لاین)
          if (!isPost) ...[
            GroupCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.timeline_rounded,
                          color: AppColors.primary, size: 20),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'روند و مراحل پیگیری',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      Switch.adaptive(
                        value: _showTimeline,
                        activeColor: AppColors.primary,
                        onChanged: (val) {
                          setState(() {
                            _showTimeline = val;
                            if (val && _timelineSteps.isEmpty) {
                              _initDefaultTimeline();
                            }
                          });
                        },
                      ),
                    ],
                  ),
                  if (_showTimeline) ...[
                    const Divider(height: 16),
                    Text(
                      'مراحل پیگیری را اضافه کرده و وضعیت هر مرحله را مشخص کنید:',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < _timelineSteps.length; i++) ...[
                      _TimelineStepCard(
                        key: ValueKey(_timelineSteps[i].id),
                        index: i + 1,
                        step: _timelineSteps[i],
                        onDelete: () => _removeTimelineStep(i),
                        onStatusChanged: (newStatus) {
                          setState(() {
                            _timelineSteps[i].status = newStatus;
                          });
                        },
                      ),
                      const SizedBox(height: 8),
                    ],
                    OutlinedButton.icon(
                      onPressed: _addTimelineStep,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('افزودن مرحله پیگیری'),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],

          Text(
            'متن و تصاویر',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            'می‌توانید پاراگراف‌ها را بنویسید و بین آن‌ها تصویر درج نمایید.',
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _blocks.length; i++) ...[
            if (_blocks[i].isImage)
              _ImageBlockCard(
                key: ValueKey(_blocks[i].id),
                url: _blocks[i].url!,
                captionController: _blocks[i].captionController!,
                accent: accent,
                onRemove: () => _removeBlock(i),
              )
            else
              _TextBlockCard(
                key: ValueKey(_blocks[i].id),
                controller: _blocks[i].textController!,
                hint: i == 0
                    ? (isReport
                        ? 'شرح گزارش را بنویسید…'
                        : (isPost ? 'متن مطلب را بنویسید…' : 'شرح فعالیت را بنویسید…'))
                    : 'ادامهٔ متن…',
                onRemove: _blocks.length > 1 ? () => _removeBlock(i) : null,
              ),
            const SizedBox(height: 10),
          ],
          OutlinedButton.icon(
            onPressed: _uploadingImage || _saving ? null : _addImage,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: Text(
              _uploadingImage ? 'در حال آپلود تصویر…' : 'افزودن تصویر بین متن',
            ),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _saving || _uploadingImage ? null : _publish,
            style: FilledButton.styleFrom(
              backgroundColor: accent,
              minimumSize: const Size.fromHeight(48),
            ),
            child: Text(
              _saving
                  ? 'در حال انتشار…'
                  : (isReport
                      ? 'انتشار گزارش'
                      : (isPost ? 'انتشار مطلب' : 'انتشار فعالیت')),
            ),
          ),
        ],
      ),
    );
  }
}

class _ComposeBlock {
  _ComposeBlock._({
    required this.id,
    this.textController,
    this.captionController,
    this.url,
  });

  factory _ComposeBlock.text([String initial = '']) => _ComposeBlock._(
        id: UniqueKey().toString(),
        textController: TextEditingController(text: initial),
      );

  factory _ComposeBlock.image({required String url, String caption = ''}) =>
      _ComposeBlock._(
        id: UniqueKey().toString(),
        url: url,
        captionController: TextEditingController(text: caption),
      );

  final String id;
  final TextEditingController? textController;
  final TextEditingController? captionController;
  final String? url;

  bool get isImage => url != null && url!.isNotEmpty;
  String get caption => captionController?.text.trim() ?? '';

  void dispose() {
    textController?.dispose();
    captionController?.dispose();
  }
}

class _TextBlockCard extends StatelessWidget {
  const _TextBlockCard({
    super.key,
    required this.controller,
    required this.hint,
    this.onRemove,
  });

  final TextEditingController controller;
  final String hint;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return GroupCard(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (onRemove != null)
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                tooltip: 'حذف این بلوک متن',
                onPressed: onRemove,
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
            ),
          TextField(
            controller: controller,
            maxLines: 5,
            minLines: 3,
            decoration: InputDecoration(
              hintText: hint,
              border: InputBorder.none,
              filled: false,
            ),
          ),
        ],
      ),
    );
  }
}

class _ImageBlockCard extends StatelessWidget {
  const _ImageBlockCard({
    super.key,
    required this.url,
    required this.captionController,
    required this.accent,
    required this.onRemove,
  });

  final String url;
  final TextEditingController captionController;
  final Color accent;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return GroupCard(
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.image_rounded, color: accent, size: 18),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'تصویر ضمیمه',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                tooltip: 'حذف تصویر',
                onPressed: onRemove,
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
              ),
            ],
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: Image.network(
                url,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Container(
                    color: AppColors.surface,
                    alignment: Alignment.center,
                    child: const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) => Container(
                  color: AppColors.background,
                  alignment: Alignment.center,
                  child: const Icon(Icons.broken_image_outlined),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: captionController,
            decoration: const InputDecoration(
              hintText: 'توضیح یا کپشن تصویر (اختیاری)…',
              isDense: true,
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineStepCard extends StatelessWidget {
  const _TimelineStepCard({
    super.key,
    required this.index,
    required this.step,
    required this.onDelete,
    required this.onStatusChanged,
  });

  final int index;
  final _TimelineStep step;
  final VoidCallback onDelete;
  final ValueChanged<String> onStatusChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  toPersianNumber(index),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: step.controller,
                  decoration: const InputDecoration(
                    hintText: 'عنوان مرحله (مثال: ارسال نامه به وزیر)',
                    isDense: true,
                    border: InputBorder.none,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'حذف این مرحله',
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded,
                    size: 18, color: Colors.red),
              ),
            ],
          ),
          const Divider(height: 12),
          Row(
            children: [
              const Text('وضعیت مرحله: ', style: TextStyle(fontSize: 12)),
              const SizedBox(width: 8),
              Wrap(
                spacing: 6,
                children: [
                  _statusChip('done', 'انجام شد', Colors.green, step.status),
                  _statusChip('in_progress', 'در حال انجام', Colors.blue, step.status),
                  _statusChip('waiting', 'در انتظار', Colors.grey, step.status),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusChip(
      String value, String label, MaterialColor color, String current) {
    final selected = current == value;
    return InkWell(
      onTap: () => onStatusChanged(value),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? color : Colors.grey.shade300,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: selected ? color.shade800 : Colors.grey.shade600,
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
