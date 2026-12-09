import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/utils/persian_digits.dart';
import 'package:parlink_representatives/core/widgets/common.dart';
import 'package:parlink_representatives/core/widgets/feature_image.dart';
import 'package:parlink_representatives/domain/models/office_training.dart';
import 'package:parlink_representatives/domain/store/mock_store.dart';

/// «آموزش مسئول دفتر» — درس‌هایی که پارلینک یا خود نماینده برای مسئول دفتر
/// ساخته تا کار دفتر بهتر انجام شود.
class OfficeTrainingPage extends StatefulWidget {
  const OfficeTrainingPage({super.key});

  @override
  State<OfficeTrainingPage> createState() => _OfficeTrainingPageState();
}

class _OfficeTrainingPageState extends State<OfficeTrainingPage> {
  String _selectedAudienceFilter = 'all';

  Future<void> _createTraining(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const _TrainingFormPage()),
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
        title: Text(
          store.isOfficeChief ? 'آموزش‌های دفتر' : 'آموزش مشاوران و مسئول دفتر',
        ),
        actions: [
          if (!store.isOfficeChief)
            IconButton(
              tooltip: 'درس جدید',
              icon: const Icon(Icons.add_rounded),
              onPressed: () => _createTraining(context),
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final allTrainings = store.trainings;
          final trainings = allTrainings.where((t) {
            if (store.isOfficeChief && t.targetAudience == 'advisors') return false;
            if (_selectedAudienceFilter == 'all') return true;
            return t.targetAudience == _selectedAudienceFilter;
          }).toList();

          return Column(
            children: [
              // Progress Summary + Filter Chips
              if (trainings.isNotEmpty)
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary.withValues(alpha: 0.1),
                        AppColors.backgroundAccent,
                      ],
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.18),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.school_rounded,
                          color: AppColors.primaryDark,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'پیشرفت آموزش‌های دفتر',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: trainings.isEmpty
                                    ? 0
                                    : trainings.where((t) => t.completed).length /
                                        trainings.length,
                                minHeight: 6,
                                backgroundColor:
                                    AppColors.surface.withValues(alpha: 0.9),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${toPersianNumber(trainings.where((t) => t.completed).length)} از ${toPersianNumber(trainings.length)}',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ],
                  ),
                ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('همه آموزش‌ها', style: TextStyle(fontSize: 11)),
                      selected: _selectedAudienceFilter == 'all',
                      selectedColor: AppColors.primary.withAlpha(35),
                      onSelected: (_) => setState(() => _selectedAudienceFilter = 'all'),
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      label: const Text('مشاوران و مسئول دفتر', style: TextStyle(fontSize: 11)),
                      selected: _selectedAudienceFilter == 'both',
                      selectedColor: AppColors.primary.withAlpha(35),
                      onSelected: (_) => setState(() => _selectedAudienceFilter = 'both'),
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      label: const Text('صرفاً مسئول دفتر', style: TextStyle(fontSize: 11)),
                      selected: _selectedAudienceFilter == 'office_head',
                      selectedColor: AppColors.primary.withAlpha(35),
                      onSelected: (_) => setState(() => _selectedAudienceFilter = 'office_head'),
                    ),
                    const SizedBox(width: 6),
                    ChoiceChip(
                      label: const Text('صرفاً مشاوران', style: TextStyle(fontSize: 11)),
                      selected: _selectedAudienceFilter == 'advisors',
                      selectedColor: AppColors.primary.withAlpha(35),
                      onSelected: (_) => setState(() => _selectedAudienceFilter = 'advisors'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: trainings.isEmpty
                    ? EmptyState(
                        icon: Icons.school_outlined,
                        title: 'درسی در این بخش یافت نشد',
                        subtitle: store.isOfficeChief
                            ? 'وقتی نماینده درس جدیدی بسازد اینجا دیده می‌شود.'
                            : 'با دکمهٔ + یک درس جدید منتشر کنید.',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        itemCount: trainings.length,
                        itemBuilder: (context, index) {
                          final training = trainings[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GroupCard(
                  padding: const EdgeInsets.all(14),
                  onTap: () => _openTraining(context, training),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: const FeatureImage(
                          asset: ParlinkGlyphs.officeTraining,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              training.title,
                              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              training.summary,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppColors.textSecondary,
                                    height: 1.6,
                                  ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withAlpha(20),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    training.targetAudienceLabel,
                                    style: const TextStyle(fontSize: 10, color: AppColors.primary, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                Text(
                                  '${training.category} · ${toPersianNumber(training.durationMin)} دقیقه · ${training.authorLabel}'
                              '${training.hasMedia ? ' · ${toPersianNumber(training.media.length)} فایل' : ''}'
                              '${training.completed ? ' · تکمیل‌شده' : ''}',
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: training.completed
                                        ? const Color(0xFF2E7D4F)
                                        : AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_left_rounded,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openTraining(BuildContext context, OfficeTrainingModule training) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _TrainingDetailPage(trainingId: training.id),
      ),
    );
  }
}

/// فرم «درس جدید» — نماینده عنوان، توضیح، گام‌ها و مدت را می‌نویسد و می‌تواند
/// عکس و ویدیو هم برای درس انتخاب کند.
class _TrainingFormPage extends StatefulWidget {
  const _TrainingFormPage();

  @override
  State<_TrainingFormPage> createState() => _TrainingFormPageState();
}

class _TrainingFormPageState extends State<_TrainingFormPage> {
  final _titleController = TextEditingController();
  final _categoryController = TextEditingController();
  final _summaryController = TextEditingController();
  final _stepsController = TextEditingController();
  final _durationController = TextEditingController();
  final _picker = ImagePicker();
  final List<TrainingMedia> _media = [];
  bool _saving = false;
  String _targetAudience = 'both';

  @override
  void dispose() {
    _titleController.dispose();
    _categoryController.dispose();
    _summaryController.dispose();
    _stepsController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  /// تبدیل ارقام فارسی/عربی به انگلیسی برای عدد مدت (دقیقه).
  static int _parseNumber(String raw) {
    const persian = '۰۱۲۳۴۵۶۷۸۹';
    const arabic = '٠١٢٣٤٥٦٧٨٩';
    var normalized = raw.trim();
    for (var i = 0; i < 10; i++) {
      normalized = normalized.replaceAll(persian[i], '$i');
      normalized = normalized.replaceAll(arabic[i], '$i');
    }
    final value = int.tryParse(normalized.replaceAll(RegExp(r'[^\d]'), ''));
    return value ?? 0;
  }

  Future<void> _pickImages() async {
    try {
      final picked = await _picker.pickMultiImage(limit: 10);
      if (picked.isEmpty) return;
      setState(() {
        _media.addAll(
          picked.map(
            (file) => TrainingMedia(
              type: TrainingMediaType.image,
              label: file.name.isNotEmpty ? file.name : 'عکس-${DateTime.now().millisecondsSinceEpoch}.jpg',
              path: file.path,
            ),
          ),
        );
      });
    } on PlatformException catch (_) {
      _toast('انتخاب عکس ممکن نشد؛ در دستگاه فعلی گالری در دسترس نیست.');
    } on Object {
      _toast('انتخاب عکس ممکن نشد.');
    }
  }

  Future<void> _pickVideo() async {
    try {
      final picked = await _picker.pickVideo(source: ImageSource.gallery);
      if (picked == null) return;
      setState(() {
        _media.add(
          TrainingMedia(
            type: TrainingMediaType.video,
            label: picked.name.isNotEmpty ? picked.name : 'ویدیو-${DateTime.now().millisecondsSinceEpoch}.mp4',
            path: picked.path,
          ),
        );
      });
    } on PlatformException catch (_) {
      _toast('انتخاب ویدیو ممکن نشد؛ در دستگاه فعلی گالری در دسترس نیست.');
    } on Object {
      _toast('انتخاب ویدیو ممکن نشد.');
    }
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      _toast('عنوان درس را وارد کنید.');
      return;
    }
    setState(() => _saving = true);
    final created = await MockStore.instance.createTraining(
      title: title,
      category: _categoryController.text.trim().isEmpty
          ? 'از طرف نماینده'
          : _categoryController.text.trim(),
      summary: _summaryController.text.trim(),
      steps: _stepsController.text.split('\n'),
      durationMin: _parseNumber(_durationController.text),
      media: _media,
      targetAudience: _targetAudience,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (created == null) {
      _toast('ثبت درس ناموفق بود. دوباره تلاش کنید.');
      return;
    }
    showToast(
      context,
      _media.isEmpty
          ? 'درس آموزشی ثبت شد.'
          : 'درس آموزشی با ${toPersianNumber(_media.length)} فایل اضافه شد.',
    );
    Navigator.of(context).pop();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('درس جدید'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.backgroundAccent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 20,
                    color: AppColors.primaryDark,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'درس جدید بلافاصله در فهرست آموزش مسئول دفتر نمایش داده می‌شود. '
                      'می‌توانید برای هر درس عکس و ویدیو هم پیوست کنید.',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w600,
                        height: 1.6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'جامعه هدف و دریافت‌کنندگان آموزش *',
              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                ChoiceChip(
                  label: const Text('مشاوران و مسئول دفتر (هر دو)', style: TextStyle(fontSize: 11)),
                  selected: _targetAudience == 'both',
                  selectedColor: AppColors.primary.withAlpha(35),
                  onSelected: (_) => setState(() => _targetAudience = 'both'),
                ),
                ChoiceChip(
                  label: const Text('صرفاً مسئول دفتر', style: TextStyle(fontSize: 11)),
                  selected: _targetAudience == 'office_head',
                  selectedColor: AppColors.primary.withAlpha(35),
                  onSelected: (_) => setState(() => _targetAudience = 'office_head'),
                ),
                ChoiceChip(
                  label: const Text('صرفاً مشاوران', style: TextStyle(fontSize: 11)),
                  selected: _targetAudience == 'advisors',
                  selectedColor: AppColors.primary.withAlpha(35),
                  onSelected: (_) => setState(() => _targetAudience = 'advisors'),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'عنوان درس *',
              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _titleController,
              textInputAction: TextInputAction.next,
              decoration: _field('مثلاً: نوبت‌دهی مراجعات مردمی'),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'دسته‌بندی',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _categoryController,
                        textInputAction: TextInputAction.next,
                        decoration: _field('مثلاً: خدمات دفتر'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'مدت (دقیقه)',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _durationController,
                        textInputAction: TextInputAction.next,
                        keyboardType: TextInputType.number,
                        decoration: _field('مثلاً: ۲۰'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'توضیح کوتاه',
              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _summaryController,
              textInputAction: TextInputAction.next,
              decoration: _field('خلاصه‌ای از این درس'),
            ),
            const SizedBox(height: 18),
            Text(
              'گام‌های کاری (هر خط یک گام)',
              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _stepsController,
              minLines: 4,
              maxLines: 8,
              decoration: _field('۱) …\n۲) …'),
            ),
            const SizedBox(height: 18),
            Text(
              'عکس و ویدیو',
              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'از گالری دستگاه انتخاب کنید؛ چند عکس یا یک ویدیو برای هر درس.',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textMuted,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickImages,
                    icon: const Icon(Icons.photo_library_outlined, size: 19),
                    label: const Text('افزودن عکس'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryDark,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      backgroundColor: AppColors.surface,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickVideo,
                    icon: const Icon(Icons.video_library_outlined, size: 19),
                    label: const Text('افزودن ویدیو'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primaryDark,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      backgroundColor: AppColors.surface,
                    ),
                  ),
                ),
              ],
            ),
            if (_media.isNotEmpty) ...[
              const SizedBox(height: 12),
              _SelectedMediaList(
                media: _media,
                onRemove: (index) => setState(() => _media.removeAt(index)),
              ),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_rounded),
              label: Text(
                _saving ? 'در حال ثبت…' : 'افزودن درس',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _field(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppColors.surface,
      hintStyle: const TextStyle(color: AppColors.textMuted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: AppColors.border),
      ),
    );
  }
}

/// فهرست رسانه‌های انتخاب‌شده در فرم — تصویر بندانگشتی یا آیکون ویدیو + حذف.
class _SelectedMediaList extends StatelessWidget {
  const _SelectedMediaList({required this.media, required this.onRemove});

  final List<TrainingMedia> media;
  final ValueChanged<int> onRemove;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < media.length; i++)
          Container(
            width: 96,
            height: 96,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _MediaThumb(media: media[i]),
                Positioned(
                  top: 4,
                  left: 4,
                  child: InkWell(
                    onTap: () => onRemove(i),
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 15,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// نمایش یک رسانه: عکس واقعی اگر مسیر محلی داشته باشد، وگرنه آیکون + برچسب.
class _MediaThumb extends StatelessWidget {
  const _MediaThumb({required this.media});

  final TrainingMedia media;

  @override
  Widget build(BuildContext context) {
    if (media.isImage) {
      final path = media.path;
      if (path != null && File(path).existsSync()) {
        return Image.file(
          File(path),
          fit: BoxFit.cover,
          errorBuilder: (_, e, st) => _placeholder(),
        );
      }
      return _placeholder();
    }
    return Container(
      color: const Color(0xFF0F172A).withValues(alpha: 0.06),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.play_circle_fill_rounded,
            size: 30,
            color: AppColors.primary,
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              media.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 9, color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: const Color(0xFF0F172A).withValues(alpha: 0.06),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            media.isImage
                ? Icons.image_outlined
                : Icons.videocam_outlined,
            size: 28,
            color: AppColors.textMuted,
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              media.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 9, color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrainingDetailPage extends StatelessWidget {
  const _TrainingDetailPage({required this.trainingId});

  final String trainingId;

  void _openImage(BuildContext context, TrainingMedia media) {
    final path = media.path;
    if (path == null || !File(path).existsSync()) {
      showToast(context, 'نمونه تصویر: ${media.label}');
      return;
    }
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.black,
        clipBehavior: Clip.antiAlias,
        child: InteractiveViewer(
          child: Image.file(
            File(path),
            fit: BoxFit.contain,
            errorBuilder: (_, e, st) => const Center(
              child: Icon(Icons.broken_image_outlined, color: Colors.white70),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _complete(BuildContext context) async {
    final ok = await MockStore.instance.completeTraining(trainingId);
    if (!context.mounted) return;
    showToast(
      context,
      ok
          ? 'این درس به‌عنوان تکمیل‌شده ثبت شد.'
          : 'ثبت تکمیل ناموفق بود. دوباره تلاش کنید.',
    );
    if (ok) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = MockStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final training = store.trainingById(trainingId);
        if (training == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('درس آموزشی')),
            body: const EmptyState(
              icon: Icons.school_outlined,
              title: 'یافت نشد',
              subtitle: 'این درس در فهرست نیست.',
            ),
          );
        }

        final textTheme = Theme.of(context).textTheme;
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            foregroundColor: AppColors.textPrimary,
            title: const Text('درس آموزشی'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      training.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${training.category} · ${toPersianNumber(training.durationMin)} دقیقه · تهیه توسط ${training.authorLabel}'
                      '${training.completed ? ' · تکمیل‌شده' : ''}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: training.completed
                                ? const Color(0xFF2E7D4F)
                                : AppColors.textMuted,
                          ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      training.summary,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.7,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SectionHeader(title: 'گام‌های کاری', actionLabel: ''),
              const SizedBox(height: 10),
              InfoCard(
                child: Column(
                  children: [
                    for (var i = 0; i < training.steps.length; i++) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 11,
                              backgroundColor:
                                  AppColors.primary.withValues(alpha: 0.12),
                              child: Text(
                                toPersianNumber(i + 1),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                training.steps[i],
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: AppColors.textSecondary,
                                      height: 1.7,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (i < training.steps.length - 1)
                        const Divider(height: 1, color: AppColors.divider),
                    ],
                  ],
                ),
              ),
              if (training.hasMedia) ...[
                const SizedBox(height: 16),
                SectionHeader(title: 'فایل‌های پیوست', actionLabel: ''),
                const SizedBox(height: 10),
                InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (training.images.isNotEmpty) ...[
                        Text(
                          'عکس‌ها (${toPersianNumber(training.images.length)})',
                          style: textTheme.labelMedium?.copyWith(
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 108,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: training.images.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, index) {
                              final media = training.images[index];
                              return GestureDetector(
                                onTap: () => _openImage(context, media),
                                child: Container(
                                  width: 108,
                                  clipBehavior: Clip.antiAlias,
                                  decoration: BoxDecoration(
                                    color: AppColors.backgroundAccent,
                                    borderRadius: BorderRadius.circular(14),
                                    border:
                                        Border.all(color: AppColors.border),
                                  ),
                                  child: _MediaThumb(media: media),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                      if (training.videos.isNotEmpty) ...[
                        if (training.images.isNotEmpty)
                          const SizedBox(height: 14),
                        Text(
                          'ویدیوها (${toPersianNumber(training.videos.length)})',
                          style: textTheme.labelMedium?.copyWith(
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final video in training.videos) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.backgroundAccent,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.play_circle_fill_rounded,
                                  color: AppColors.primary,
                                  size: 26,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    video.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.textPrimary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  'پیوست شده',
                                  style: textTheme.labelSmall?.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (!training.completed)
                FilledButton.icon(
                  onPressed: () => _complete(context),
                  icon: const Icon(Icons.done_all_rounded, size: 20),
                  label: const Text('این درس را یاد گرفتم'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                )
              else
                OutlinedButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.check_circle_outline_rounded),
                  label: const Text('تکمیل‌شده'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
