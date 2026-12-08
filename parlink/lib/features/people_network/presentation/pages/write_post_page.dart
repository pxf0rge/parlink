import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:parlink/core/auth/app_services.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/people_network/data/people_dialogue_repository.dart';
import 'package:parlink/features/people_network/domain/people_dialogue_models.dart';
import 'package:parlink/features/people_network/presentation/pages/attach_to_post_page.dart';
import 'package:parlink/features/people_network/presentation/widgets/dialogue_widgets.dart';

enum _PostLocationScope { country, region, city, neighborhood }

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
  final _topicCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();
  final _picker = ImagePicker();

  List<PeopleTopic> _topics = const [];
  _PostLocationScope _locationScope = _PostLocationScope.city;
  String? _selectedProvince;
  String? _selectedCity;
  String? _selectedNeighborhood;

  int? _linkedSuggestionId;
  int? _linkedLawId;
  int? _linkedResolutionId;
  int? _linkedCouncilSuggestionId;
  String? _linkedLabel;
  Uint8List? _imageBytes;
  String? _imageName;
  String? _pollQuestion;
  List<String> _pollOptions = [];
  bool _loading = true;
  bool _saving = false;
  int? _draftId;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _topicCtrl.dispose();
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    try {
      final user = await AppServices.sessionStorage.readCachedUser();
      if (user != null) {
        _selectedProvince = user.province;
        _selectedCity = user.cityName;
        if (user.cityName != null && user.cityName!.isNotEmpty) {
          _locationScope = _PostLocationScope.city;
        } else if (user.province != null && user.province!.isNotEmpty) {
          _locationScope = _PostLocationScope.region;
        } else {
          _locationScope = _PostLocationScope.country;
        }
      } else {
        _locationScope = widget.isCouncil
            ? _PostLocationScope.city
            : _PostLocationScope.country;
      }

      final topics = await _repo.fetchTopics(
        scope: widget.isCouncil ? 'council' : 'parliament',
      );
      if (widget.editPostId != null) {
        final bundle = await _repo.fetchPost(widget.editPostId!);
        final post = bundle.post;
        _draftId = post.id;
        _titleCtrl.text = post.title;
        _bodyCtrl.text = post.body;
        _topicCtrl.text = post.topic?.title ?? '';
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
        SnackBar(
          content: Text(e is ApiException ? e.message : 'خطا در بارگذاری'),
        ),
      );
    }
  }

  String _formatScopeLabel() {
    return switch (_locationScope) {
      _PostLocationScope.country => 'سراسر کشور (ملی)',
      _PostLocationScope.region => _selectedProvince != null &&
              _selectedProvince!.isNotEmpty
          ? 'استانی (${_selectedProvince!})'
          : 'استانی',
      _PostLocationScope.city => _selectedCity != null &&
              _selectedCity!.isNotEmpty
          ? 'شهری (${_selectedCity!})'
          : 'شهری / شهرستانی',
      _PostLocationScope.neighborhood => _selectedNeighborhood != null &&
              _selectedNeighborhood!.isNotEmpty
          ? 'محله‌ای (${_selectedNeighborhood!})'
          : 'محله‌ای / منطقه‌ای',
    };
  }

  void _showLocationScopeBottomSheet() {
    var tempScope = _locationScope;
    final provCtrl = TextEditingController(text: _selectedProvince ?? '');
    final cityCtrl = TextEditingController(text: _selectedCity ?? '');
    final neighCtrl = TextEditingController(text: _selectedNeighborhood ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Directionality(
              textDirection: TextDirection.rtl,
              child: Padding(
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 16,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 20,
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
                            color: AppColors.border,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'انتخاب سطح و حوزهٔ گفتگو',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'مشخص کنید این موضوع به چه سطحی از کشور یا محل زندگی شما مربوط می‌شود.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildScopeTile(
                        scope: _PostLocationScope.country,
                        title: 'کشور (ملی)',
                        subtitle: 'موضوع در سطح سراسری و قوانین کلی کشور است',
                        icon: Icons.public_rounded,
                        current: tempScope,
                        onTap: () => setModalState(
                          () => tempScope = _PostLocationScope.country,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _buildScopeTile(
                        scope: _PostLocationScope.region,
                        title: 'استان',
                        subtitle: 'مربوط به یک استان معین',
                        icon: Icons.map_rounded,
                        current: tempScope,
                        onTap: () => setModalState(
                          () => tempScope = _PostLocationScope.region,
                        ),
                      ),
                      if (tempScope == _PostLocationScope.region) ...[
                        const SizedBox(height: 6),
                        _buildSheetInput(
                          controller: provCtrl,
                          label: 'نام استان',
                          hint: 'مثلاً: تهران، اصفهان، خراسان رضوی',
                        ),
                      ],
                      const SizedBox(height: 8),
                      _buildScopeTile(
                        scope: _PostLocationScope.city,
                        title: 'شهر / شهرستان',
                        subtitle: 'مربوط به امور شهری و خدمات محلی یک شهر',
                        icon: Icons.location_city_rounded,
                        current: tempScope,
                        onTap: () => setModalState(
                          () => tempScope = _PostLocationScope.city,
                        ),
                      ),
                      if (tempScope == _PostLocationScope.city) ...[
                        const SizedBox(height: 6),
                        _buildSheetInput(
                          controller: provCtrl,
                          label: 'نام استان',
                          hint: 'مثلاً: فارس',
                        ),
                        const SizedBox(height: 6),
                        _buildSheetInput(
                          controller: cityCtrl,
                          label: 'نام شهر',
                          hint: 'مثلاً: شیراز',
                        ),
                      ],
                      const SizedBox(height: 8),
                      _buildScopeTile(
                        scope: _PostLocationScope.neighborhood,
                        title: 'محله / منطقه',
                        subtitle: 'مربوط به یک محله یا ناحیه خاص شهری',
                        icon: Icons.store_mall_directory_rounded,
                        current: tempScope,
                        onTap: () => setModalState(
                          () => tempScope = _PostLocationScope.neighborhood,
                        ),
                      ),
                      if (tempScope == _PostLocationScope.neighborhood) ...[
                        const SizedBox(height: 6),
                        _buildSheetInput(
                          controller: cityCtrl,
                          label: 'نام شهر',
                          hint: 'مثلاً: تهران',
                        ),
                        const SizedBox(height: 6),
                        _buildSheetInput(
                          controller: neighCtrl,
                          label: 'نام محله یا منطقه',
                          hint: 'مثلاً: نارمک، ستارخان، منطقه ۵',
                        ),
                      ],
                      const SizedBox(height: 20),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          setState(() {
                            _locationScope = tempScope;
                            if (provCtrl.text.trim().isNotEmpty) {
                              _selectedProvince = provCtrl.text.trim();
                            }
                            if (cityCtrl.text.trim().isNotEmpty) {
                              _selectedCity = cityCtrl.text.trim();
                            }
                            if (neighCtrl.text.trim().isNotEmpty) {
                              _selectedNeighborhood = neighCtrl.text.trim();
                            }
                          });
                          Navigator.pop(ctx);
                        },
                        child: const Text(
                          'تأیید محدوده',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildScopeTile({
    required _PostLocationScope scope,
    required String title,
    required String subtitle,
    required IconData icon,
    required _PostLocationScope current,
    required VoidCallback onTap,
  }) {
    final selected = scope == current;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? AppColors.backgroundAccent : AppColors.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: selected ? Colors.white : AppColors.primaryDark,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? AppColors.primaryDark
                          : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: selected ? AppColors.primary : AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSheetInput({
    required TextEditingController controller,
    required String label,
    required String hint,
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.border),
        ),
      ),
    );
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
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('ثبت'),
          ),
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

  Future<void> _publish() async {
    final title = _titleCtrl.text.trim();
    final body = _bodyCtrl.text.trim();
    final topicText = _topicCtrl.text.trim();
    if (title.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('عنوان را کامل‌تر بنویسید.')),
      );
      return;
    }
    if (body.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('متن پست را بنویسید.')),
      );
      return;
    }

    final matchedTopicId = _topics
        .where((t) => t.title.trim() == topicText)
        .map((t) => t.id)
        .firstOrNull;
    final districtLabel = _formatScopeLabel();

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
          topicId: matchedTopicId,
          topicTitle: matchedTopicId == null && topicText.isNotEmpty
              ? topicText
              : null,
          districtLabel: districtLabel,
          linkedSuggestionId: _linkedSuggestionId,
          linkedLawId: _linkedLawId,
          poll: poll,
        );
        post = bundle.post;
        if (post.status == PeoplePostStatus.draft) {
          final pub = await _repo.publishPost(post.id);
          post = pub.post;
        }
      } else {
        final bundle = await _repo.createPost(
          title: title,
          body: body,
          topicId: matchedTopicId,
          topicTitle: matchedTopicId == null && topicText.isNotEmpty
              ? topicText
              : null,
          districtLabel: districtLabel,
          status: 'published',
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

      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('پست با موفقیت منتشر شد.')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e is ApiException ? e.message : 'انتشار پست ناموفق بود.'),
        ),
      );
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
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // موضوع به صورت دستی + چیپ‌های پیشنهادی
                      TextField(
                        controller: _topicCtrl,
                        maxLength: 80,
                        decoration: InputDecoration(
                          labelText: 'موضوع گفتگو (دستی وارد کنید)',
                          hintText: 'مثلاً: حمل‌ونقل شهری، آموزش، آب و برق...',
                          prefixIcon: const Icon(
                            Icons.tag_rounded,
                            color: AppColors.primaryDark,
                          ),
                          counterText: '',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      if (_topics.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: _topics.map((t) {
                              final selected =
                                  _topicCtrl.text.trim() == t.title;
                              return Padding(
                                padding:
                                    const EdgeInsetsDirectional.only(end: 6),
                                child: ChoiceChip(
                                  label: Text(
                                    t.title,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: selected
                                          ? AppColors.primaryDark
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                  selected: selected,
                                  selectedColor: AppColors.backgroundAccent,
                                  backgroundColor: AppColors.background,
                                  side: BorderSide(
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.border,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  onSelected: (_) {
                                    setState(() {
                                      _topicCtrl.text =
                                          selected ? '' : t.title;
                                    });
                                  },
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),

                      // انتخاب سطح / حوزه مشابه ثبت پیشنهاد
                      InkWell(
                        onTap: _showLocationScopeBottomSheet,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: AppColors.backgroundAccent,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.public_rounded,
                                  color: AppColors.primaryDark,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'حوزه و سطح موضوع',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: AppColors.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _formatScopeLabel(),
                                      style: const TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Text(
                                'تغییر',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.chevron_left_rounded,
                                color: AppColors.primaryDark,
                                size: 18,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      TextField(
                        controller: _titleCtrl,
                        maxLength: 120,
                        decoration: InputDecoration(
                          labelText: 'عنوان',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _bodyCtrl,
                        minLines: 5,
                        maxLines: 10,
                        decoration: InputDecoration(
                          labelText: 'متن گفتگو',
                          alignLabelWithHint: true,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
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
                        label: widget.isCouncil
                            ? 'مصوبه/پیشنهاد'
                            : 'پیشنهاد/قانون',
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
                    child: Image.memory(
                      _imageBytes!,
                      height: 160,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
                if (_linkedLabel != null) ...[
                  const SizedBox(height: 10),
                  SurfaceCard(
                    child: Row(
                      children: [
                        const Icon(
                          Icons.link_rounded,
                          color: AppColors.primaryDark,
                        ),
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
                FilledButton(
                  onPressed: _saving ? null : _publish,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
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
                      : const Text(
                          'انتشار',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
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
