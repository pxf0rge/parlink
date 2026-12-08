import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/media/data/media_store.dart';
import 'package:parlink/features/media/domain/media_models.dart';
import 'package:parlink/features/media/presentation/pages/media_account_required_page.dart';
import 'package:parlink/features/media/presentation/pages/media_registration_status_page.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';

/// «مصاحبه و دیدار با نمایندگان» — رسانه‌های تأییدشده سریع‌تر نوبت می‌گیرند:
/// حضوری، تلفنی، برخط یا مکتوب؛ پس از تأیید نماینده، مصاحبه قابل انتشار است.
///
/// اگر از پروفایل نماینده باز شود، [initialRepUserId] همان نماینده را انتخاب و قفل می‌کند.
class MediaInterviewPage extends StatefulWidget {
  const MediaInterviewPage({
    super.key,
    this.initialRepUserId,
    this.initialRepName,
    this.lockRepresentative = false,
  });

  final String? initialRepUserId;
  final String? initialRepName;
  final bool lockRepresentative;

  @override
  State<MediaInterviewPage> createState() => _MediaInterviewPageState();
}

class _MediaInterviewPageState extends State<MediaInterviewPage> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _questionsController = TextEditingController();
  final _preferredController = TextEditingController();

  RepPageSummary? _selectedRep;
  InterviewType _type = InterviewType.inPerson;
  bool _loadingReps = true;
  List<RepPageSummary> _reps = const [];
  int _selectedDayIndex = 0;
  int _fromHour = 10;
  int _toHour = 12;

  static const List<String> _weekdayNames = [
    'دوشنبه',
    'سه‌شنبه',
    'چهارشنبه',
    'پنج‌شنبه',
    'جمعه',
    'شنبه',
    'یکشنبه',
  ];

  static const List<String> _jalaliMonths = [
    'فروردین',
    'اردیبهشت',
    'خرداد',
    'تیر',
    'مرداد',
    'شهریور',
    'مهر',
    'آبان',
    'آذر',
    'دی',
    'بهمن',
    'اسفند',
  ];

  List<({String name, String day, String fullDate})> _workingDays() {
    final result = <({String name, String day, String fullDate})>[];
    var cursor = DateTime.now().add(const Duration(days: 1));
    while (result.length < 5) {
      if (cursor.weekday != DateTime.friday) {
        final j = Jalali.fromDateTime(cursor);
        final wName = _weekdayNames[cursor.weekday - 1];
        final mName = _jalaliMonths[j.month - 1];
        result.add((
          name: wName,
          day: '${j.day}',
          fullDate: '$wName ${j.day} $mName ${j.year}',
        ));
      }
      cursor = cursor.add(const Duration(days: 1));
    }
    return result;
  }

  bool get _hasAnyActiveInterview {
    return MediaStore.instance.interviews.any(
      (r) =>
          r.status == MediaInterviewStatus.pending ||
          r.status == MediaInterviewStatus.approved ||
          r.status == MediaInterviewStatus.scheduled,
    );
  }

  bool get _lockRep =>
      widget.lockRepresentative &&
      (widget.initialRepUserId ?? '').trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    MediaStore.instance.ensureSeeded();
    MediaStore.instance.syncInterviews();
    _ensureRegistration();
    _loadReps();
  }

  Future<void> _ensureRegistration() async {
    await MediaStore.instance.refreshMyRegistration();
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _questionsController.dispose();
    _preferredController.dispose();
    super.dispose();
  }

  Future<void> _loadReps() async {
    final reps = await MediaStore.instance.repPages();
    if (!mounted) return;
    final targetId = (widget.initialRepUserId ?? '').trim();
    RepPageSummary? selected;
    if (targetId.isNotEmpty) {
      for (final rep in reps) {
        if (rep.id == targetId) {
          selected = rep;
          break;
        }
      }
      selected ??= RepPageSummary(
        id: targetId,
        fullName: (widget.initialRepName ?? '').trim().isEmpty
            ? 'نماینده'
            : widget.initialRepName!.trim(),
      );
    } else if (reps.isNotEmpty) {
      selected = reps.first;
    }
    setState(() {
      _reps = reps;
      _selectedRep = selected;
      _loadingReps = false;
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final rep = _selectedRep;
    if (rep == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('نماینده مشخص نیست.')),
      );
      return;
    }
    if (_hasAnyActiveInterview) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'شما در حال حاضر یک درخواست مصاحبه فعال دارید و تا زمان تعیین تکلیف امکان ارسال درخواست جدید نیست.',
          ),
        ),
      );
      return;
    }
    final days = _workingDays();
    final chosenDay = days[_selectedDayIndex].fullDate;
    final chosenSlot = toPersianDigits(
      'از ساعت ${_fromHour.toString().padLeft(2, '0')}:00 تا ${_toHour.toString().padLeft(2, '0')}:00',
    );
    MediaStore.instance.requestInterview(
      repUserId: rep.id,
      repName: rep.fullName,
      type: _type,
      subject: _subjectController.text.trim(),
      questions: _questionsController.text.trim(),
      preferredLabel: '$chosenDay ($chosenSlot)',
    );
    _subjectController.clear();
    _questionsController.clear();
    _preferredController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text(
          'درخواست مصاحبه ثبت شد؛ پس از تأیید نماینده اطلاع‌رسانی می‌شود.',
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _publish(MediaInterviewRequest request) async {
    final controller = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('انتشار متن مصاحبه'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'موضوع: ${request.subject}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            if (request.representativeName.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'نماینده: ${request.representativeName}',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
            ],
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFF0F766E).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFF0F766E).withValues(alpha: 0.2)),
              ),
              child: const Text(
                'این متن ابتدا در پروفایل رسانه شما ثبت شده و سپس به عنوان خبر موثق در «شبکه افراد» حوزه انتخابیه منتشر می‌شود.',
                style: TextStyle(fontSize: 12, height: 1.5, color: Color(0xFF0F766E)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'متن مصاحبه',
                hintText: 'متن کامل، مشروح یا گزیده مصاحبه را وارد کنید...',
                border: OutlineInputBorder(),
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
            onPressed: () {
              if (controller.text.trim().isEmpty) return;
              Navigator.of(context).pop(true);
            },
            child: const Text('ثبت در پروفایل و انتشار در شبکه افراد'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await MediaStore.instance.publishInterview(
      request: request,
      body: controller.text.trim(),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('متن مصاحبه در پروفایل رسانه ثبت و در شبکه افراد منتشر شد.'),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: MediaStore.instance,
      builder: (context, _) {
        final store = MediaStore.instance;
        final myRegistration = store.myRegistration;
        if (myRegistration == null) {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: parlinkAppBar(context, title: 'مصاحبه با نمایندگان'),
            body: const MediaAccountRequiredBody(),
          );
        }

        final isVerified =
            myRegistration.status == MediaVerificationStatus.verified;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: parlinkAppBar(context, title: 'مصاحبه با نمایندگان'),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              SurfaceCard(
                padding: const EdgeInsets.all(14),
                radius: 18,
                child: Row(
                  children: [
                    const AccentIconBox(
                      icon: ParlinkIcons.mic,
                      color: AppColors.moduleBlue,
                      size: 46,
                      iconSize: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        isVerified
                            ? 'حساب رسانه شما تأیید شده است — درخواست‌های شما در اولویت نوبت‌دهی قرار می‌گیرد.'
                            : 'حساب رسانه شما هنوز تأیید نشده است. تا زمان تأیید، ثبت درخواست مصاحبه غیرفعال است.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                              height: 1.6,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!isVerified) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => MediaRegistrationStatusPage(
                            registration: myRegistration,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.info_outline_rounded, size: 18),
                    label: const Text('مشاهده وضعیت حساب رسانه'),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (_hasAnyActiveInterview)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF7E6),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFFBD38D)),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.hourglass_top_rounded,
                        color: Color(0xFFB7791F),
                        size: 20,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'شما در حال حاضر یک درخواست مصاحبه فعال دارید. تا زمان تعیین تکلیف آن، فرم ثبت درخواست بسته است و فقط می‌توانید وضعیت درخواست‌های خود را در زیر مشاهده کنید.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFFB7791F),
                            height: 1.55,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                _RequestFormCard(
                  formKey: _formKey,
                  loadingReps: _loadingReps,
                  reps: _reps,
                  selectedRep: _selectedRep,
                  lockRepresentative: _lockRep,
                  onRepSelected: (rep) => setState(() => _selectedRep = rep),
                  type: _type,
                  onTypeChanged: (type) => setState(() => _type = type),
                  subjectController: _subjectController,
                  questionsController: _questionsController,
                  workingDays: _workingDays(),
                  selectedDayIndex: _selectedDayIndex,
                  onDaySelected: (i) => setState(() => _selectedDayIndex = i),
                  fromHour: _fromHour,
                  toHour: _toHour,
                  onFromHourChanged: (h) {
                    setState(() {
                      _fromHour = h;
                      if (_toHour <= _fromHour) {
                        _toHour = (_fromHour + 1).clamp(9, 20);
                      }
                    });
                  },
                  onToHourChanged: (h) => setState(() => _toHour = h),
                  hasActiveRequest: false,
                  onSubmit: isVerified ? _submit : null,
                ),
              const SizedBox(height: 18),
              Text(
                'درخواست‌های من',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 10),
              if (store.interviews.isEmpty)
                const SurfaceCard(
                  padding: EdgeInsets.all(18),
                  child: Center(
                    child: Text('هنوز درخواست مصاحبه‌ای ثبت نکرده‌اید.'),
                  ),
                )
              else
                for (final request in store.interviews) ...[
                  _InterviewCard(
                    request: request,
                    onPublish:
                        request.canPublish ? () => _publish(request) : null,
                  ),
                  const SizedBox(height: 10),
                ],
            ],
          ),
        );
      },
    );
  }
}

class _RequestFormCard extends StatelessWidget {
  const _RequestFormCard({
    required this.formKey,
    required this.loadingReps,
    required this.reps,
    required this.selectedRep,
    required this.lockRepresentative,
    required this.onRepSelected,
    required this.type,
    required this.onTypeChanged,
    required this.subjectController,
    required this.questionsController,
    required this.workingDays,
    required this.selectedDayIndex,
    required this.onDaySelected,
    required this.fromHour,
    required this.toHour,
    required this.onFromHourChanged,
    required this.onToHourChanged,
    required this.hasActiveRequest,
    required this.onSubmit,
  });

  final GlobalKey<FormState> formKey;
  final bool loadingReps;
  final List<RepPageSummary> reps;
  final RepPageSummary? selectedRep;
  final bool lockRepresentative;
  final ValueChanged<RepPageSummary> onRepSelected;
  final InterviewType type;
  final ValueChanged<InterviewType> onTypeChanged;
  final TextEditingController subjectController;
  final TextEditingController questionsController;
  final List<({String name, String day, String fullDate})> workingDays;
  final int selectedDayIndex;
  final ValueChanged<int> onDaySelected;
  final int fromHour;
  final int toHour;
  final ValueChanged<int> onFromHourChanged;
  final ValueChanged<int> onToHourChanged;
  final bool hasActiveRequest;
  final VoidCallback? onSubmit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      radius: 18,
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'درخواست مصاحبه جدید',
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            if (hasActiveRequest) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF7E6),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFBD38D)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.hourglass_top_rounded, color: Color(0xFFB7791F), size: 18),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'شما یک درخواست مصاحبه فعال با این نماینده دارید. تا زمان تعیین تکلیف آن، امکان ثبت درخواست جدید وجود ندارد.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Color(0xFFB7791F),
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (loadingReps)
              const Center(child: CircularProgressIndicator())
            else if (lockRepresentative) ...[
              InputDecorator(
                decoration: InputDecoration(
                  labelText: 'نماینده',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE0EAE5)),
                  ),
                ),
                child: Text(
                  selectedRep == null
                      ? '—'
                      : (selectedRep!.domainLabel.isEmpty
                          ? selectedRep!.fullName
                          : '${selectedRep!.fullName} — ${selectedRep!.domainLabel}'),
                  style: textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ] else ...[
              DropdownButtonFormField<RepPageSummary>(
                key: ValueKey(selectedRep?.id ?? 'none'),
                initialValue: selectedRep,
                decoration: InputDecoration(
                  labelText: 'نماینده',
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: Color(0xFFE0EAE5)),
                  ),
                ),
                items: [
                  for (final rep in reps)
                    DropdownMenuItem(
                      value: rep,
                      child: Text(
                        rep.domainLabel.isEmpty
                            ? rep.fullName
                            : '${rep.fullName} — ${rep.domainLabel}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) onRepSelected(value);
                },
                validator: (value) =>
                    value == null ? 'نماینده را انتخاب کنید' : null,
              ),
            ],
            const SizedBox(height: 14),
            const Text(
              'چطور مصاحبه کنیم؟',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F2925),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var i = 0; i < InterviewType.values.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: InkWell(
                      onTap: () => onTypeChanged(InterviewType.values[i]),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                        decoration: BoxDecoration(
                          color: type == InterviewType.values[i]
                              ? const Color(0xFFF2F9F7)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: type == InterviewType.values[i]
                                ? const Color(0xFF0E5B4B)
                                : const Color(0xFFE6EFEA),
                            width: type == InterviewType.values[i] ? 1.8 : 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              switch (InterviewType.values[i]) {
                                InterviewType.inPerson => Icons.people_outline_rounded,
                                InterviewType.phone => Icons.phone_outlined,
                                InterviewType.online => Icons.videocam_outlined,
                                InterviewType.written => Icons.article_outlined,
                              },
                              size: 22,
                              color: type == InterviewType.values[i]
                                  ? const Color(0xFF0E5B4B)
                                  : const Color(0xFF68827A),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              InterviewType.values[i].label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: type == InterviewType.values[i]
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: type == InterviewType.values[i]
                                    ? const Color(0xFF0E5B4B)
                                    : const Color(0xFF1A332C),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: subjectController,
              decoration: InputDecoration(
                labelText: 'موضوع مصاحبه',
                hintText: 'موضوع محوری مصاحبه را وارد کنید...',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE0EAE5)),
                ),
              ),
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? 'موضوع را بنویسید' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: questionsController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'سؤال‌ها یا محورهای گفتگو (اختیاری)',
                hintText: 'سؤال‌های پیشنهادی خود را بنویسید...',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFE0EAE5)),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'چه زمانی برایتان مناسب است؟',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F2925),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: List.generate(workingDays.length, (idx) {
                final d = workingDays[idx];
                final selected = selectedDayIndex == idx;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(left: idx < workingDays.length - 1 ? 6 : 0),
                    child: InkWell(
                      onTap: () => onDaySelected(idx),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: selected ? const Color(0xFF0E5B4B) : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected ? const Color(0xFF0E5B4B) : const Color(0xFFE6EFEA),
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              d.name,
                              style: TextStyle(
                                fontSize: 10.5,
                                color: selected ? Colors.white70 : const Color(0xFF68827A),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              toPersianDigits(d.day),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                color: selected ? Colors.white : const Color(0xFF0F2925),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: fromHour,
                    decoration: InputDecoration(
                      labelText: 'از ساعت',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE6EFEA)),
                      ),
                    ),
                    items: List.generate(12, (i) => 8 + i)
                        .map((h) => DropdownMenuItem(
                              value: h,
                              child: Text(toPersianDigits('${h.toString().padLeft(2, '0')}:00')),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) onFromHourChanged(v);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: toHour > fromHour ? toHour : fromHour + 1,
                    decoration: InputDecoration(
                      labelText: 'تا ساعت',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFE6EFEA)),
                      ),
                    ),
                    items: List.generate(12, (i) => 9 + i)
                        .where((h) => h > fromHour)
                        .map((h) => DropdownMenuItem(
                              value: h,
                              child: Text(toPersianDigits('${h.toString().padLeft(2, '0')}:00')),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) onToHourChanged(v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: onSubmit,
                icon: const Icon(Icons.send_rounded, size: 18),
                label: const Text('ثبت درخواست مصاحبه'),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF0E5B4B),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InterviewCard extends StatelessWidget {
  const _InterviewCard({required this.request, this.onPublish});

  final MediaInterviewRequest request;
  final VoidCallback? onPublish;

  Color get _statusColor => switch (request.status) {
        MediaInterviewStatus.pending => const Color(0xFF9A6A00),
        MediaInterviewStatus.approved => const Color(0xFF2E7D4F),
        MediaInterviewStatus.scheduled => AppColors.primary,
        MediaInterviewStatus.published => AppColors.primaryDark,
        MediaInterviewStatus.rejected => const Color(0xFFC62828),
      };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SurfaceCard(
      padding: const EdgeInsets.all(14),
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(request.type.icon, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      request.subject,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${request.type.label} · ${request.representativeName.isEmpty ? 'نماینده' : request.representativeName}',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (request.appointmentLabel.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'زمان مصاحبه: ${request.appointmentLabel}',
              style: textTheme.labelMedium?.copyWith(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
          if (request.repNote.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'پیام دفتر: ${request.repNote}',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                height: 1.6,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: _statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  request.status.label,
                  style: textTheme.labelSmall?.copyWith(
                    color: _statusColor,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
              ),
              const Spacer(),
              if (onPublish != null)
                FilledButton.tonal(
                  onPressed: onPublish,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D4F).withValues(alpha: 0.12),
                    foregroundColor: const Color(0xFF2E7D4F),
                  ),
                  child: const Text('انتشار مصاحبه'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
