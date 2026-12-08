import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/people_network/data/people_dialogue_repository.dart';
import 'package:parlink/features/people_network/domain/people_dialogue_models.dart';
import 'package:parlink/features/people_network/presentation/pages/attach_to_post_page.dart';
import 'package:parlink/features/people_network/presentation/pages/post_review_page.dart';
import 'package:parlink/features/people_network/presentation/widgets/dialogue_widgets.dart';

class WritePostPage extends StatefulWidget {
  const WritePostPage({
    super.key,
    this.editPostId,
    this.isCouncil = false,
    this.cityId,
  });

  final int? editPostId;
  final bool isCouncil;
  final int? cityId;

  @override
  State<WritePostPage> createState() => _WritePostPageState();
}

class _WritePostPageState extends State<WritePostPage> {
  final _repo = PeopleDialogueRepository();
  final _titleCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();
  final _picker = ImagePicker();

  List<PeopleTopic> _topics = const [];
  int? _topicId;
  int? _linkedSuggestionId;
  int? _linkedLawId;
  int? _linkedResolutionId;
  int? _linkedCouncilSuggestionId;
  String? _linkedLabel;
  Uint8List? _imageBytes;
  String? _imageName;
  String? _pollQuestion;
  List<String> _pollOptions = [];
  bool _loading = false;
  bool _saving = false;
  int? _draftId;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    try {
      final topics = await _repo.fetchTopics(
        scope: widget.isCouncil ? 'council' : 'parliament',
      );
      if (widget.editPostId != null) {
        final bundle = await _repo.fetchPost(widget.editPostId!);
        final post = bundle.post;
        _draftId = post.id;
        _titleCtrl.text = post.title;
        _bodyCtrl.text = post.body;
        _topicId = post.topic?.id;
        _linkedSuggestionId = post.linkedSuggestionId;
        _linkedLawId = post.linkedLawId;
        if (post.poll != null) {
          _pollQuestion = post.poll!.question;
          _pollOptions = post.poll!.options.map((e) => e.label).toList();
        }
      }
      if (!mounted) return;
      setState(() {
        _topics = topics;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'خطا در بارگذاری')),
      );
    }
  }

  Future<void> _pickImage() async {
    final file = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 1600,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() {
      _imageBytes = bytes;
      _imageName = file.name;
    });
  }

  Future<void> _attach() async {
    final result = await Navigator.of(context).push<AttachResult>(
      MaterialPageRoute(
        builder: (_) => AttachToPostPage(
          isCouncil: widget.isCouncil,
          cityId: widget.cityId,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _linkedSuggestionId = result.suggestionId;
      _linkedLawId = result.lawId;
      _linkedResolutionId = result.resolutionId;
      _linkedCouncilSuggestionId = result.councilSuggestionId;
      _linkedLabel = result.label;
      if (result.pollQuestion != null) {
        _pollQuestion = result.pollQuestion;
        _pollOptions = result.pollOptions ?? [];
      }
    });
  }

  Future<void> _addPollDialog() async {
    final qCtrl = TextEditingController(text: _pollQuestion ?? '');
    final o1 = TextEditingController(
      text: _pollOptions.isNotEmpty ? _pollOptions[0] : '',
    );
    final o2 = TextEditingController(
      text: _pollOptions.length > 1 ? _pollOptions[1] : '',
    );
    final o3 = TextEditingController(
      text: _pollOptions.length > 2 ? _pollOptions[2] : '',
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('نظرسنجی'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: qCtrl,
                decoration: const InputDecoration(labelText: 'سؤال'),
              ),
              TextField(
                controller: o1,
                decoration: const InputDecoration(labelText: 'گزینه ۱'),
              ),
              TextField(
                controller: o2,
                decoration: const InputDecoration(labelText: 'گزینه ۲'),
              ),
              TextField(
                controller: o3,
                decoration: const InputDecoration(labelText: 'گزینه ۳ (اختیاری)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('انصراف')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ثبت')),
        ],
      ),
    );
    if (ok != true) return;
    final opts = [o1.text, o2.text, o3.text]
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    if (qCtrl.text.trim().isEmpty || opts.length < 2) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('سؤال و حداقل دو گزینه لازم است.')),
      );
      return;
    }
    setState(() {
      _pollQuestion = qCtrl.text.trim();
      _pollOptions = opts;
    });
  }

  Future<int?> _persistDraft({required bool forReview}) async {
    final title = _titleCtrl.text.trim();
    final body = _bodyCtrl.text.trim();
    if (title.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('عنوان را کامل‌تر بنویسید.')),
      );
      return null;
    }
    if (body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('متن پست را بنویسید.')),
      );
      return null;
    }
    setState(() => _saving = true);
    try {
      final poll = _pollQuestion != null && _pollOptions.length >= 2
          ? {'question': _pollQuestion, 'options': _pollOptions}
          : null;
      late PeoplePost post;
      if (_draftId != null) {
        final bundle = await _repo.updatePost(
          _draftId!,
          title: title,
          body: body,
          topicId: _topicId,
          linkedSuggestionId: _linkedSuggestionId,
          linkedLawId: _linkedLawId,
          poll: poll,
        );
        post = bundle.post;
      } else {
        final bundle = await _repo.createPost(
          title: title,
          body: body,
          topicId: _topicId,
          status: 'draft',
          scope: widget.isCouncil ? 'council' : 'parliament',
          cityId: widget.cityId,
          linkedSuggestionId: _linkedSuggestionId,
          linkedLawId: _linkedLawId,
          linkedResolutionId: _linkedResolutionId,
          linkedCouncilSuggestionId: _linkedCouncilSuggestionId,
          poll: poll,
        );
        post = bundle.post;
        _draftId = post.id;
      }
      if (_imageBytes != null && _imageName != null) {
        final uploaded = await _repo.uploadImage(
          postId: post.id,
          bytes: _imageBytes!,
          filename: _imageName!,
        );
        post = uploaded.post;
        _imageBytes = null;
      }
      if (!mounted) return post.id;
      setState(() => _saving = false);
      if (!forReview) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('پیش‌نویس ذخیره شد.')),
        );
        Navigator.pop(context, true);
      }
      return post.id;
    } catch (e) {
      if (!mounted) return null;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e is ApiException ? e.message : 'ذخیره ناموفق بود.')),
      );
      return null;
    }
  }

  Future<void> _goReview() async {
    final id = await _persistDraft(forReview: true);
    if (id == null || !mounted) return;
    final published = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => PostReviewPage(postId: id)),
    );
    if (published == true && mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: parlinkAppBar(
        context,
        title: widget.isCouncil ? 'نوشتن گفتگوی محله' : 'نوشتن پست',
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.moduleGreen),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DropdownButtonFormField<int?>(
                        value: _topicId,
                        decoration: const InputDecoration(
                          labelText: 'موضوع / حوزه',
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          const DropdownMenuItem<int?>(
                            value: null,
                            child: Text('انتخاب موضوع'),
                          ),
                          ..._topics.map(
                            (t) => DropdownMenuItem(
                              value: t.id,
                              child: Text(t.title),
                            ),
                          ),
                        ],
                        onChanged: (v) => setState(() => _topicId = v),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _titleCtrl,
                        maxLength: 120,
                        decoration: const InputDecoration(
                          labelText: 'عنوان',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _bodyCtrl,
                        minLines: 5,
                        maxLines: 10,
                        decoration: const InputDecoration(
                          labelText: 'متن گفتگو',
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'افزودن به پست',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _AttachTile(
                        asset: DialogueAssets.iconPhoto,
                        label: 'عکس',
                        onTap: _pickImage,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _AttachTile(
                        asset: DialogueAssets.iconDoc,
                        label: widget.isCouncil ? 'مصوبه/پیشنهاد' : 'پیشنهاد/قانون',
                        onTap: _attach,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _AttachTile(
                        asset: DialogueAssets.iconPoll,
                        label: 'نظرسنجی',
                        onTap: _addPollDialog,
                      ),
                    ),
                  ],
                ),
                if (_imageBytes != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.memory(_imageBytes!, height: 160, fit: BoxFit.cover),
                  ),
                ],
                if (_linkedLabel != null) ...[
                  const SizedBox(height: 10),
                  SurfaceCard(
                    child: Row(
                      children: [
                        const Icon(Icons.link_rounded, color: AppColors.moduleGreen),
                        const SizedBox(width: 8),
                        Expanded(child: Text(_linkedLabel!)),
                        IconButton(
                          onPressed: () => setState(() {
                            _linkedLabel = null;
                            _linkedLawId = null;
                            _linkedSuggestionId = null;
                            _linkedResolutionId = null;
                            _linkedCouncilSuggestionId = null;
                          }),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_pollQuestion != null) ...[
                  const SizedBox(height: 10),
                  SurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _pollQuestion!,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        ..._pollOptions.map((o) => Text('• $o')),
                        TextButton(
                          onPressed: () => setState(() {
                            _pollQuestion = null;
                            _pollOptions = [];
                          }),
                          child: const Text('حذف نظرسنجی'),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _saving ? null : () => _persistDraft(forReview: false),
                        icon: Image.asset(DialogueAssets.iconDraft, width: 22, height: 22),
                        label: const Text('پیش‌نویس'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton(
                        onPressed: _saving ? null : _goReview,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.moduleGreen,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('بازبینی و انتشار'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
    );
  }
}

class _AttachTile extends StatelessWidget {
  const _AttachTile({
    required this.asset,
    required this.label,
    required this.onTap,
  });

  final String asset;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            children: [
              Image.asset(asset, width: 44, height: 44),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
