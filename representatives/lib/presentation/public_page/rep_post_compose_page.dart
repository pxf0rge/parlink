import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:parlink_representatives/core/api/rep_posts_api.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/utils/persian_digits.dart';
import 'package:parlink_representatives/core/widgets/app_cached_image.dart';
import 'package:parlink_representatives/core/widgets/common.dart';
import 'package:parlink_representatives/core/widgets/rich_body_view.dart';
import 'package:parlink_representatives/domain/models/rich_body.dart';

/// صفحهٔ بازطراحی‌شدهٔ انتشار مطلب عمومی نماینده با امکانات ویراستاری و پیش‌نمایش زنده.
class RepPostComposePage extends StatefulWidget {
  const RepPostComposePage({
    this.repName,
    super.key,
  });

  final String? repName;

  @override
  State<RepPostComposePage> createState() => _RepPostComposePageState();
}

class _RepPostComposePageState extends State<RepPostComposePage> {
  static const List<String> _suggestedTopics = [
    'اقتصادی و معیشت',
    'عمرانی و زیرساخت',
    'قانون‌گذاری و مجلس',
    'سلامت و درمان',
    'آموزش و فرهنگ',
    'مناطق و حوزه‌های انتخابیه',
  ];

  final _titleCtrl = TextEditingController();
  final _topicCtrl = TextEditingController();
  final List<_PostEditorBlock> _blocks = [];
  int _activeTextIndex = 0;

  bool _previewMode = false;
  bool _publishing = false;
  bool _uploadingImage = false;

  @override
  void initState() {
    super.initState();
    _blocks.add(_PostEditorBlock.text());
    _titleCtrl.addListener(_onContentChanged);
  }

  void _onContentChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _titleCtrl.removeListener(_onContentChanged);
    _titleCtrl.dispose();
    _topicCtrl.dispose();
    for (final b in _blocks) {
      b.dispose();
    }
    super.dispose();
  }

  TextEditingController? get _activeTextController {
    if (_activeTextIndex >= 0 &&
        _activeTextIndex < _blocks.length &&
        !_blocks[_activeTextIndex].isImage) {
      return _blocks[_activeTextIndex].textController;
    }
    for (var i = _blocks.length - 1; i >= 0; i--) {
      if (!_blocks[i].isImage) {
        _activeTextIndex = i;
        return _blocks[i].textController;
      }
    }
    return null;
  }

  String _composeEncodedBody() {
    final richBlocks = <RichBodyBlock>[];
    for (final b in _blocks) {
      if (b.isImage) {
        richBlocks.add(RichImageBlock(url: b.url!, caption: b.caption));
      } else {
        final t = b.textController?.text.trim() ?? '';
        if (t.isNotEmpty) {
          richBlocks.add(RichTextBlock(t));
        }
      }
    }
    return RichBodyCodec.encode(richBlocks);
  }

  ({int words, int chars, int images}) _stats() {
    var textAll = _titleCtrl.text.trim();
    var images = 0;
    for (final b in _blocks) {
      if (b.isImage) {
        images++;
      } else {
        final t = b.textController?.text.trim() ?? '';
        if (t.isNotEmpty) {
          textAll = textAll.isEmpty ? t : '$textAll $t';
        }
      }
    }
    final chars = textAll.length;
    final words = textAll.isEmpty
        ? 0
        : textAll.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    return (words: words, chars: chars, images: images);
  }

  void _wrapSelection(String prefix, String suffix, String placeholder) {
    final ctrl = _activeTextController;
    if (ctrl == null) return;
    final text = ctrl.text;
    final sel = ctrl.selection;
    final start = sel.isValid ? sel.start : text.length;
    final end = sel.isValid ? sel.end : text.length;
    final selected = start < end ? text.substring(start, end) : placeholder;
    final replacement = '$prefix$selected$suffix';
    final nextText = text.replaceRange(start, end, replacement);
    ctrl.value = TextEditingValue(
      text: nextText,
      selection: TextSelection(
        baseOffset: start + prefix.length,
        extentOffset: start + prefix.length + selected.length,
      ),
    );
    setState(() {});
  }

  void _prefixCurrentLine(String linePrefix) {
    final ctrl = _activeTextController;
    if (ctrl == null) return;
    final text = ctrl.text;
    final cursor = ctrl.selection.isValid ? ctrl.selection.start : text.length;
    final lineStart = cursor == 0 ? 0 : text.lastIndexOf('\n', cursor - 1) + 1;
    final lineEndRaw = text.indexOf('\n', cursor);
    final lineEnd = lineEndRaw == -1 ? text.length : lineEndRaw;
    final currentLine = text.substring(lineStart, lineEnd);

    String nextLine;
    if (currentLine.startsWith(linePrefix)) {
      nextLine = currentLine.substring(linePrefix.length);
    } else {
      nextLine = '$linePrefix$currentLine';
    }
    final nextText = text.replaceRange(lineStart, lineEnd, nextLine);
    ctrl.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(
        offset: lineStart + nextLine.length,
      ),
    );
    setState(() {});
  }

  void _insertDivider() {
    final ctrl = _activeTextController;
    if (ctrl == null) return;
    final text = ctrl.text;
    final cursor = ctrl.selection.isValid ? ctrl.selection.start : text.length;
    final before = text.substring(0, cursor);
    final after = text.substring(cursor);
    final needsLeading = before.isNotEmpty && !before.endsWith('\n');
    final ins = '${needsLeading ? '\n' : ''}---\n';
    final nextText = '$before$ins$after';
    ctrl.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: before.length + ins.length),
    );
    setState(() {});
  }

  Future<void> _pickAndInsertImage() async {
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
        final insertAt =
            (_activeTextIndex + 1).clamp(0, _blocks.length);
        _blocks.insert(insertAt, _PostEditorBlock.image(url: uploaded.url));
        if (insertAt + 1 >= _blocks.length || _blocks[insertAt + 1].isImage) {
          _blocks.insert(insertAt + 1, _PostEditorBlock.text());
        }
        _activeTextIndex = insertAt + 1;
      });
      showToast(context, 'تصویر به مطلب اضافه شد.');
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

  void _addTextParagraph() {
    setState(() {
      _blocks.add(_PostEditorBlock.text());
      _activeTextIndex = _blocks.length - 1;
    });
  }

  void _moveBlock(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _blocks.length) return;
    setState(() {
      final item = _blocks.removeAt(index);
      _blocks.insert(target, item);
      _activeTextIndex = target;
    });
  }

  void _removeBlock(int index) {
    if (_blocks.length <= 1) return;
    final removed = _blocks[index];
    setState(() {
      _blocks.removeAt(index);
      removed.dispose();
      if (_blocks.isEmpty || _blocks.every((b) => b.isImage)) {
        _blocks.add(_PostEditorBlock.text());
      }
      _activeTextIndex = (_blocks.length - 1).clamp(0, _blocks.length - 1);
    });
  }

  Future<void> _publish() async {
    final body = _composeEncodedBody();
    if (body.isEmpty) {
      showToast(context, 'لطفاً متن مطلب یا تصویر اضافه کنید.');
      return;
    }

    setState(() => _publishing = true);
    try {
      final topic = _topicCtrl.text.trim();
      final title = _titleCtrl.text.trim();
      final post = await RepPostsApi.createPost(
        title: title.isEmpty ? null : title,
        body: body,
        topic: topic.isEmpty ? null : topic,
      );
      if (!mounted) return;
      if (post == null) {
        showToast(context, 'انتشار مطلب ناموفق بود.');
        return;
      }
      showToast(context, 'مطلب با موفقیت در صفحه عمومی منتشر شد.');
      Navigator.of(context).pop(true);
    } on RepPostsApiException catch (e) {
      if (!mounted) return;
      showToast(context, e.message);
    } catch (_) {
      if (!mounted) return;
      showToast(context, 'خطا در برقراری ارتباط با سرور.');
    } finally {
      if (mounted) setState(() => _publishing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final stats = _stats();
    final canPublish =
        !_publishing && !_uploadingImage && _composeEncodedBody().isNotEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 0,
        title: const Text(
          'ویرایشگر مطلب عمومی',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => setState(() => _previewMode = !_previewMode),
            icon: Icon(
              _previewMode
                  ? Icons.edit_note_rounded
                  : Icons.visibility_outlined,
              size: 19,
            ),
            label: Text(_previewMode ? 'ویرایش' : 'پیش‌نمایش'),
          ),
          const SizedBox(width: 4),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: FilledButton(
              onPressed: canPublish ? _publish : null,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _publishing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'انتشار',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (!_previewMode) _buildToolbar(),
          Expanded(
            child: _previewMode
                ? _buildPreviewBody()
                : _buildEditorBody(stats),
          ),
        ],
      ),
    );
  }

  Widget _buildToolbar() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.divider),
          bottom: BorderSide(color: AppColors.divider),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          children: [
            _ToolbarAction(
              icon: Icons.title_rounded,
              label: 'تیتر',
              onTap: () => _prefixCurrentLine('## '),
            ),
            _ToolbarAction(
              icon: Icons.format_bold_rounded,
              label: 'بولد',
              onTap: () => _wrapSelection('**', '**', 'متن مهم'),
            ),
            _ToolbarAction(
              icon: Icons.format_quote_rounded,
              label: 'نقل‌قول',
              onTap: () => _prefixCurrentLine('> '),
            ),
            _ToolbarAction(
              icon: Icons.format_list_bulleted_rounded,
              label: 'لیست',
              onTap: () => _prefixCurrentLine('- '),
            ),
            _ToolbarAction(
              icon: Icons.horizontal_rule_rounded,
              label: 'جداکننده',
              onTap: _insertDivider,
            ),
            Container(
              height: 22,
              width: 1,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              color: AppColors.divider,
            ),
            _ToolbarAction(
              icon: Icons.add_photo_alternate_outlined,
              label: _uploadingImage ? 'در حال آپلود…' : 'تصویر',
              highlight: true,
              onTap: _uploadingImage ? null : _pickAndInsertImage,
            ),
            _ToolbarAction(
              icon: Icons.notes_rounded,
              label: 'پاراگراف جدید',
              onTap: _addTextParagraph,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEditorBody(({int words, int chars, int images}) stats) {
    final repLabel = (widget.repName ?? '').trim().isNotEmpty
        ? widget.repName!.trim()
        : 'صفحه عمومی نماینده';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 36),
      children: [
        // هدر هویت و موضوع
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppColors.backgroundAccent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.campaign_rounded,
                      color: AppColors.primaryDark,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          repLabel,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const Text(
                          'انتشار در صفحه عمومی برای همه شهروندان',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'عمومی',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _topicCtrl,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                decoration: InputDecoration(
                  hintText: 'موضوع یا کلیدواژه مطلب (اختیاری)...',
                  hintStyle: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textMuted,
                  ),
                  prefixIcon: const Icon(
                    Icons.tag_rounded,
                    size: 18,
                    color: AppColors.primaryDark,
                  ),
                  isDense: true,
                  filled: true,
                  fillColor: AppColors.background,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppColors.divider),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: AppColors.divider),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _suggestedTopics.map((t) {
                    final selected = _topicCtrl.text.trim() == t;
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: ChoiceChip(
                        label: Text(
                          t,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? Colors.white
                                : AppColors.textSecondary,
                          ),
                        ),
                        selected: selected,
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.background,
                        side: BorderSide(
                          color: selected
                              ? AppColors.primary
                              : AppColors.divider,
                        ),
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) {
                          setState(() {
                            _topicCtrl.text = selected ? '' : t;
                          });
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // بوم ویراستاری عنوان و بلوک‌های متن/تصویر
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _titleCtrl,
                maxLines: 2,
                minLines: 1,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  height: 1.4,
                ),
                decoration: const InputDecoration(
                  hintText: 'عنوان جذاب مطلب را بنویسید (اختیاری)...',
                  hintStyle: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                  border: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              Divider(color: AppColors.divider, height: 22),
              for (var i = 0; i < _blocks.length; i++) ...[
                if (_blocks[i].isImage)
                  _EditorImageBlock(
                    key: ValueKey(_blocks[i].id),
                    url: _blocks[i].url!,
                    captionController: _blocks[i].captionController!,
                    canMoveUp: i > 0,
                    canMoveDown: i < _blocks.length - 1,
                    onMoveUp: () => _moveBlock(i, -1),
                    onMoveDown: () => _moveBlock(i, 1),
                    onRemove: () => _removeBlock(i),
                  )
                else
                  _EditorTextBlock(
                    key: ValueKey(_blocks[i].id),
                    controller: _blocks[i].textController!,
                    isActive: _activeTextIndex == i,
                    showHeader: _blocks.length > 1,
                    indexLabel: 'پاراگراف ${PersianDigits.toPersian(i + 1)}',
                    canMoveUp: i > 0,
                    canMoveDown: i < _blocks.length - 1,
                    onFocus: () {
                      if (_activeTextIndex != i) {
                        setState(() => _activeTextIndex = i);
                      }
                    },
                    onChanged: (_) => setState(() {}),
                    onMoveUp: () => _moveBlock(i, -1),
                    onMoveDown: () => _moveBlock(i, 1),
                    onRemove:
                        _blocks.length > 1 ? () => _removeBlock(i) : null,
                  ),
                if (i < _blocks.length - 1) const SizedBox(height: 10),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // نوار آمار پایین ویرایشگر
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.auto_awesome_outlined,
                size: 16,
                color: AppColors.primaryDark,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${PersianDigits.toPersian(stats.words)} کلمه · ${PersianDigits.toPersian(stats.chars)} نویسه · ${PersianDigits.toPersian(stats.images)} تصویر',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => setState(() => _previewMode = true),
                icon: const Icon(Icons.visibility_outlined, size: 16),
                label: const Text(
                  'پیش‌نمایش کارت',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPreviewBody() {
    final title = _titleCtrl.text.trim();
    final topic = _topicCtrl.text.trim();
    final body = _composeEncodedBody();
    final repLabel = (widget.repName ?? '').trim().isNotEmpty
        ? widget.repName!.trim()
        : 'دفتر نماینده';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: AppColors.backgroundAccent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Row(
            children: [
              Icon(Icons.info_outline_rounded,
                  size: 18, color: AppColors.primaryDark),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'این پیش‌نمایش دقیق نحوه نمایش مطلب شما در صفحه عمومی است.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.backgroundAccent,
                    child: const Icon(
                      Icons.person_rounded,
                      color: AppColors.primaryDark,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          repLabel,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Text(
                          'هم‌اکنون · عمومی',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (topic.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundAccent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        topic,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ),
                ],
              ),
              if (title.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    height: 1.45,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              RichBodyView(body: body),
            ],
          ),
        ),
      ],
    );
  }
}

class _PostEditorBlock {
  _PostEditorBlock._({
    required this.id,
    this.textController,
    this.captionController,
    this.url,
  });

  factory _PostEditorBlock.text([String initial = '']) => _PostEditorBlock._(
        id: UniqueKey().toString(),
        textController: TextEditingController(text: initial),
      );

  factory _PostEditorBlock.image({required String url, String caption = ''}) =>
      _PostEditorBlock._(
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

class _ToolbarAction extends StatelessWidget {
  const _ToolbarAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final fg = highlight ? AppColors.primaryDark : AppColors.textSecondary;
    final bg = highlight ? AppColors.backgroundAccent : AppColors.background;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: highlight
                  ? AppColors.primary.withValues(alpha: 0.25)
                  : AppColors.divider,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: fg),
              const SizedBox(width: 5),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditorTextBlock extends StatelessWidget {
  const _EditorTextBlock({
    super.key,
    required this.controller,
    required this.isActive,
    required this.showHeader,
    required this.indexLabel,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onFocus,
    required this.onChanged,
    required this.onMoveUp,
    required this.onMoveDown,
    this.onRemove,
  });

  final TextEditingController controller;
  final bool isActive;
  final bool showHeader;
  final String indexLabel;
  final bool canMoveUp;
  final bool canMoveDown;
  final VoidCallback onFocus;
  final ValueChanged<String> onChanged;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: isActive ? AppColors.background.withValues(alpha: 0.55) : null,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isActive
              ? AppColors.primary.withValues(alpha: 0.35)
              : Colors.transparent,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showHeader)
            Row(
              children: [
                Text(
                  indexLabel,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textMuted,
                  ),
                ),
                const Spacer(),
                if (canMoveUp)
                  IconButton(
                    icon: const Icon(Icons.arrow_upward_rounded, size: 16),
                    visualDensity: VisualDensity.compact,
                    onPressed: onMoveUp,
                  ),
                if (canMoveDown)
                  IconButton(
                    icon: const Icon(Icons.arrow_downward_rounded, size: 16),
                    visualDensity: VisualDensity.compact,
                    onPressed: onMoveDown,
                  ),
                if (onRemove != null)
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 17),
                    visualDensity: VisualDensity.compact,
                    onPressed: onRemove,
                  ),
              ],
            ),
          TextField(
            controller: controller,
            onTap: onFocus,
            onChanged: onChanged,
            maxLines: null,
            minLines: 5,
            style: const TextStyle(
              fontSize: 14.5,
              height: 1.75,
              color: AppColors.textPrimary,
            ),
            decoration: const InputDecoration(
              hintText:
                  'متن مطلب خود را بنویسید… می‌توانید از نوار ابزار بالا برای تیتر، بولد، نقل‌قول، لیست و افزودن تصویر بین متن استفاده کنید.',
              hintStyle: TextStyle(
                fontSize: 13.5,
                color: AppColors.textMuted,
                height: 1.6,
              ),
              border: InputBorder.none,
              filled: false,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }
}

class _EditorImageBlock extends StatelessWidget {
  const _EditorImageBlock({
    super.key,
    required this.url,
    required this.captionController,
    required this.canMoveUp,
    required this.canMoveDown,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onRemove,
  });

  final String url;
  final TextEditingController captionController;
  final bool canMoveUp;
  final bool canMoveDown;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.image_rounded,
                  size: 17, color: AppColors.primaryDark),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'تصویر داخل مطلب',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
              if (canMoveUp)
                IconButton(
                  icon: const Icon(Icons.arrow_upward_rounded, size: 17),
                  visualDensity: VisualDensity.compact,
                  onPressed: onMoveUp,
                ),
              if (canMoveDown)
                IconButton(
                  icon: const Icon(Icons.arrow_downward_rounded, size: 17),
                  visualDensity: VisualDensity.compact,
                  onPressed: onMoveDown,
                ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded,
                    size: 19, color: AppColors.error),
                visualDensity: VisualDensity.compact,
                onPressed: onRemove,
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: AppCachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
              ),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: captionController,
            style: const TextStyle(fontSize: 12.5),
            decoration: InputDecoration(
              hintText: 'توضیح زیر تصویر (اختیاری)...',
              isDense: true,
              filled: true,
              fillColor: AppColors.surface,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: AppColors.divider),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(color: AppColors.divider),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
