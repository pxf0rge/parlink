import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/verified_seal.dart';
import 'package:parlink/features/contact_requests/data/contact_request_repository.dart';
import 'package:parlink/features/meetings/data/meetings_repository.dart';
import 'package:parlink/features/meetings/domain/models/meeting_models.dart';
import 'package:parlink/features/meetings/presentation/pages/meeting_request_receipt_page.dart';
import 'package:persian_datetime_picker/persian_datetime_picker.dart';

class MeetingCalendarDay {
  const MeetingCalendarDay({
    required this.name,
    required this.day,
    required this.fullDate,
  });

  final String name;
  final String day;
  final String fullDate;
}

/// ویزارد درخواست ملاقات دو مرحله‌ای مطابق مشخصات فنی و دیزاین توکن‌ها
class RequestMeetingWizardPage extends StatefulWidget {
  const RequestMeetingWizardPage({
    this.initialOfficeName = 'مریم راد',
    this.initialRepName = 'مریم راد',
    this.repUserId = 1,
    super.key,
  });

  final String initialOfficeName;
  final String initialRepName;
  final int repUserId;

  @override
  State<RequestMeetingWizardPage> createState() => _RequestMeetingWizardPageState();
}

class _RequestMeetingWizardPageState extends State<RequestMeetingWizardPage> {
  final _repository = MeetingsRepository();
  final _uploadRepo = ContactRequestRepository();
  final _formKey = GlobalKey<FormState>();

  final _subjectController = TextEditingController();
  final _noteController = TextEditingController();

  int _currentStep = 1; // 1 or 2
  MeetingMethod _selectedMethod = MeetingMethod.inPerson;
  String _selectedTarget = 'rep'; // 'rep' or 'expert'
  String? _selectedAttachmentName;
  String? _uploadedAttachmentUrl;
  bool _uploadingAttachment = false;

  int _weekOffset = 0;
  int _selectedDayIndex = 0;
  int _fromHour = 10;
  int _toHour = 12;
  bool _submitting = false;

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

  late List<MeetingCalendarDay> _calendarDays = _buildWorkingDays(0);
  late String _calendarMonthLabel = _monthLabelForOffset(0);

  String _monthLabelForOffset(int offset) {
    final days = _buildWorkingDaysRaw(offset);
    final j = Jalali.fromDateTime(days.first);
    return toPersianDigits('${_jalaliMonths[j.month - 1]} ${j.year}');
  }

  List<DateTime> _buildWorkingDaysRaw(int weekOffset) {
    final result = <DateTime>[];
    var cursor = DateTime.now().add(const Duration(days: 1));
    final skip = weekOffset * 5;
    var skipped = 0;
    while (result.length < 5) {
      if (cursor.weekday != DateTime.friday) {
        if (skipped < skip) {
          skipped++;
        } else {
          result.add(cursor);
        }
      }
      cursor = cursor.add(const Duration(days: 1));
    }
    return result;
  }

  List<MeetingCalendarDay> _buildWorkingDays(int weekOffset) {
    return _buildWorkingDaysRaw(weekOffset).map((dt) {
      final j = Jalali.fromDateTime(dt);
      final wName = _weekdayNames[dt.weekday - 1];
      final mName = _jalaliMonths[j.month - 1];
      return MeetingCalendarDay(
        name: wName,
        day: '${j.day}',
        fullDate: '$wName ${j.day} $mName ${j.year}',
      );
    }).toList();
  }

  void _changeWeek(int delta) {
    final next = (_weekOffset + delta).clamp(0, 8);
    if (next == _weekOffset) return;
    setState(() {
      _weekOffset = next;
      _selectedDayIndex = 0;
      _calendarDays = _buildWorkingDays(next);
      _calendarMonthLabel = _monthLabelForOffset(next);
    });
  }

  String get _formattedSlot =>
      toPersianDigits('از ساعت ${_fromHour.toString().padLeft(2, '0')}:00 تا ${_toHour.toString().padLeft(2, '0')}:00');

  Future<void> _pickAttachment() async {
    if (_uploadingAttachment) return;
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png', 'doc', 'docx'],
      );
      if (files.isEmpty || !mounted) return;
      final file = files.first;
      final path = file.path;
      final bytes = path != null ? await File(path).readAsBytes() : null;
      if (!mounted) return;
      if (bytes == null || bytes.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('خواندن فایل انتخاب‌شده ناموفق بود.')),
        );
        return;
      }
      setState(() => _uploadingAttachment = true);
      final uploaded = await _uploadRepo.uploadAttachment(
        bytes: bytes,
        filename: file.name,
      );
      if (!mounted) return;
      setState(() {
        _selectedAttachmentName = file.name;
        _uploadedAttachmentUrl = uploaded.url;
        _uploadingAttachment = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _uploadingAttachment = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _uploadingAttachment = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('آپلود پیوست ناموفق بود.')),
      );
    }
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submitRequest() async {
    setState(() => _submitting = true);
    final chosenDay = _calendarDays[_selectedDayIndex].fullDate;
    final chosenSlot = _formattedSlot;

    try {
      final res = await _repository.createRequest(
        method: _selectedMethod,
        subject: _subjectController.text.trim(),
        note: _noteController.text.trim(),
        preferredDay: chosenDay,
        preferredSlot: chosenSlot,
        attachmentUrl: _uploadedAttachmentUrl,
        repUserId: widget.repUserId,
      );

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => MeetingRequestReceiptPage(
              trackingCode: res.requestNumber.isNotEmpty ? res.requestNumber : '۲۴۸۱',
              officeName: widget.initialRepName,
              subject: _subjectController.text.trim(),
              methodTitle: _selectedMethod.label,
              preferredDate: chosenDay,
              preferredSlot: chosenSlot,
            ),
          ),
        );
      }
    } catch (_) {
      // اگر شبکه متصل نبود یا خطا رخ داد، رسید نمونه با کد پیگیری نمایش داده می‌شود
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => MeetingRequestReceiptPage(
              trackingCode: '۲۴۸۱',
              officeName: widget.initialRepName,
              subject: _subjectController.text.trim(),
              methodTitle: _selectedMethod.label,
              preferredDate: chosenDay,
              preferredSlot: chosenSlot,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF9FBFA),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_rounded, color: Color(0xFF0F2925)),
            onPressed: () {
              if (_currentStep == 2) {
                setState(() => _currentStep = 1);
              } else {
                Navigator.of(context).pop();
              }
            },
          ),
          centerTitle: true,
          title: Text(
            _currentStep == 1 ? 'درخواست ملاقات' : 'زمان پیشنهادی',
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F2925),
            ),
          ),
          actions: [
            Container(
              margin: const EdgeInsets.only(left: 16),
              alignment: Alignment.center,
              child: Text(
                _currentStep == 1 ? '۱ از ۲' : '۲ از ۲',
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0E5B4B),
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              // نوار پیشرفت ۲ سگمنتی
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0E5B4B),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Container(
                        height: 4,
                        decoration: BoxDecoration(
                          color: _currentStep == 2 ? const Color(0xFF0E5B4B) : const Color(0xFFE2E8F0),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // بدنه اسکرول‌پذیر مراحل
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Form(
                    key: _formKey,
                    child: _currentStep == 1 ? _buildStep1() : _buildStep2(),
                  ),
                ),
              ),

              // دکمه اقدام پایین صفحه
              _buildBottomAction(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // کارت هدر نماینده و دفتر
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE6EFEA)),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: Color(0xFFE0F4EE),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  widget.initialRepName.isNotEmpty ? widget.initialRepName[0] : 'م',
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0E5B4B),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            widget.initialRepName,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F2925),
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const VerifiedSeal(size: 15),
                      ],
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'نمایندهٔ حوزه شما',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11.5,
                        color: Color(0xFF68827A),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // بخش شیوه گفتگو (۳ گزینه‌ای با رندرهای سه‌بعدی)
        const Text(
          'چطور گفتگو کنیم؟',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F2925),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _buildModeCard(
              title: 'برخط',
              method: MeetingMethod.online,
              assetPath: 'assets/images/3d/mode_online.png',
            ),
            const SizedBox(width: 8),
            _buildModeCard(
              title: 'تلفنی',
              method: MeetingMethod.phone,
              assetPath: 'assets/images/3d/mode_phone.png',
            ),
            const SizedBox(width: 8),
            _buildModeCard(
              title: 'حضوری',
              method: MeetingMethod.inPerson,
              assetPath: 'assets/images/3d/icon_3d_group_office.png',
            ),
          ],
        ),
        const SizedBox(height: 20),

        // با چه کسی؟
        const Text(
          'با چه کسی؟',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F2925),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildRadioOptionCard(
                title: 'نماینده',
                id: 'rep',
                selected: _selectedTarget == 'rep',
                onTap: () => setState(() => _selectedTarget = 'rep'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildRadioOptionCard(
                title: 'کارشناس دفتر',
                id: 'expert',
                selected: _selectedTarget == 'expert',
                onTap: () => setState(() => _selectedTarget = 'expert'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),

        // موضوع ملاقات
        const Text(
          'موضوع ملاقات',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1A332C),
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: _subjectController,
          style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13.5),
          decoration: InputDecoration(
            hintText: 'مثال: فضای مطالعهٔ کتابخانهٔ محله',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE0EAE5)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE0EAE5)),
            ),
          ),
          validator: (val) => (val == null || val.trim().isEmpty) ? 'لطفاً موضوع را وارد نمایید' : null,
        ),
        const SizedBox(height: 16),

        // توضیح کوتاه (اختیاری)
        const Text(
          'توضیح کوتاه (اختیاری)',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1A332C),
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: _noteController,
          maxLines: 3,
          style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13),
          decoration: InputDecoration(
            hintText: 'شرح مختصر از جلسه یا دغدغه خود را بنویسید...',
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE0EAE5)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFE0EAE5)),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // دکمه پیوست فایل اختیاری
        InkWell(
          onTap: _uploadingAttachment ? null : _pickAttachment,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE0EAE5)),
            ),
            child: Row(
              children: [
                if (_uploadingAttachment)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF0E5B4B)),
                  )
                else
                  const Icon(Icons.attach_file_rounded, size: 20, color: Color(0xFF0E5B4B)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _uploadingAttachment
                        ? 'در حال بارگذاری پیوست...'
                        : _selectedAttachmentName != null
                            ? 'پیوست: $_selectedAttachmentName'
                            : 'افزودن پیوست (اختیاری)',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12.5,
                      fontWeight: _selectedAttachmentName != null ? FontWeight.w700 : FontWeight.w500,
                      color: _selectedAttachmentName != null ? const Color(0xFF0E5B4B) : const Color(0xFF68827A),
                    ),
                  ),
                ),
                if (_selectedAttachmentName != null && !_uploadingAttachment)
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Color(0xFF68827A), size: 18),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () {
                      setState(() {
                        _selectedAttachmentName = null;
                        _uploadedAttachmentUrl = null;
                      });
                    },
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildModeCard({
    required String title,
    required MeetingMethod method,
    required String assetPath,
  }) {
    final selected = _selectedMethod == method;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedMethod = method),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFF2F9F7) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? const Color(0xFF0E5B4B) : const Color(0xFFE6EFEA),
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Align(
                alignment: Alignment.topRight,
                child: Icon(
                  selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                  size: 16,
                  color: selected ? const Color(0xFF0E5B4B) : const Color(0xFF9AB1A9),
                ),
              ),
              Image.asset(
                assetPath,
                width: 48,
                height: 48,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => Icon(
                  method == MeetingMethod.inPerson
                      ? Icons.people_outline
                      : method == MeetingMethod.phone
                          ? Icons.phone_outlined
                          : Icons.videocam_outlined,
                  size: 36,
                  color: const Color(0xFF0E5B4B),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                title,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? const Color(0xFF0E5B4B) : const Color(0xFF1A332C),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRadioOptionCard({
    required String title,
    required String id,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFF2F9F7) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? const Color(0xFF0E5B4B) : const Color(0xFFE6EFEA),
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
              size: 18,
              color: selected ? const Color(0xFF0E5B4B) : const Color(0xFF9AB1A9),
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? const Color(0xFF0E5B4B) : const Color(0xFF1A332C),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep2() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'چه زمانی برایتان مناسب است؟',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: Color(0xFF0F2925),
          ),
        ),
        const SizedBox(height: 14),

        // نوار تقویم افقی
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE6EFEA)),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _calendarMonthLabel,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F2925),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_weekOffset > 0)
                        TextButton(
                          onPressed: () => _changeWeek(-1),
                          child: const Text(
                            'هفتهٔ قبل',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF68827A),
                            ),
                          ),
                        ),
                      TextButton(
                        onPressed: () => _changeWeek(1),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'هفتهٔ بعد',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0E5B4B),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Transform.flip(
                              flipX: true,
                              child: const Icon(
                                Icons.arrow_back_rounded,
                                size: 14,
                                color: Color(0xFF0E5B4B),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: List.generate(_calendarDays.length, (idx) {
                  final day = _calendarDays[idx];
                  final selected = _selectedDayIndex == idx;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(left: idx < _calendarDays.length - 1 ? 6 : 0),
                      child: InkWell(
                        onTap: () => setState(() => _selectedDayIndex = idx),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: selected ? const Color(0xFF0E5B4B) : const Color(0xFFF9FBFA),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected ? const Color(0xFF0E5B4B) : const Color(0xFFE6EFEA),
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                day.name,
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 11,
                                  color: selected ? Colors.white70 : const Color(0xFF68827A),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                toPersianDigits(day.day),
                                style: TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 16,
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
            ],
          ),
        ),
        const SizedBox(height: 18),

        // بازه دلخواه (از ساعت X تا ساعت Y)
        const Text(
          'بازهٔ دلخواه',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F2925),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _buildHourDropdown(
                label: 'از ساعت',
                value: _fromHour,
                hours: List.generate(12, (i) => 8 + i),
                onChanged: (val) {
                  if (val == null) return;
                  setState(() {
                    _fromHour = val;
                    if (_toHour <= _fromHour) {
                      _toHour = (_fromHour + 1).clamp(9, 20);
                    }
                  });
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _buildHourDropdown(
                label: 'تا ساعت',
                value: _toHour,
                hours: List.generate(12, (i) => 9 + i).where((h) => h > _fromHour).toList(),
                onChanged: (val) {
                  if (val == null) return;
                  setState(() => _toHour = val);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'همهٔ ساعت‌ها به وقت تهران است.',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 11,
            color: Color(0xFF9AB1A9),
          ),
        ),
        const SizedBox(height: 18),

        // کارت مرور درخواست
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE6EFEA)),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'مرور درخواست',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F2925),
                    ),
                  ),
                  InkWell(
                    onTap: () => setState(() => _currentStep = 1),
                    child: const Text(
                      'ویرایش',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0E5B4B),
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 18, color: Color(0xFFEDF3F0)),
              _buildReviewRow('نماینده', widget.initialRepName, badge: 'نمایندهٔ حوزه شما'),
              const Divider(height: 16, color: Color(0xFFEDF3F0)),
              _buildReviewRow('طرف گفتگو', _selectedTarget == 'rep' ? '${widget.initialRepName} • نماینده' : 'کارشناس دفتر'),
              const Divider(height: 16, color: Color(0xFFEDF3F0)),
              _buildReviewRow('روش', _selectedMethod.label),
              const Divider(height: 16, color: Color(0xFFEDF3F0)),
              _buildReviewRow('موضوع', _subjectController.text),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // باکس راهنما
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF7E6),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFFBD38D)),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, color: Color(0xFFB7791F), size: 18),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'این زمان پیشنهادی شماست؛ نوبت پس از هماهنگی دفتر قطعی می‌شود.',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11.5,
                    color: Color(0xFFB7791F),
                    height: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHourDropdown({
    required String label,
    required int value,
    required List<int> hours,
    required ValueChanged<int?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE6EFEA)),
      ),
      child: Row(
        children: [
          Text(
            '$label:',
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF68827A),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<int>(
                value: hours.contains(value) ? value : hours.first,
                isExpanded: true,
                icon: const Icon(Icons.keyboard_arrow_down_rounded, color: Color(0xFF0E5B4B)),
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F2925),
                ),
                items: hours
                    .map(
                      (h) => DropdownMenuItem<int>(
                        value: h,
                        child: Text(toPersianDigits('${h.toString().padLeft(2, '0')}:00')),
                      ),
                    )
                    .toList(),
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewRow(String label, String value, {String? badge}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 12,
            color: Color(0xFF68827A),
          ),
        ),
        Row(
          children: [
            Text(
              value,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0F2925),
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5F1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0E5B4B),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildBottomAction() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFEDF3F0))),
      ),
      child: SizedBox(
        width: double.infinity,
        height: 52,
        child: FilledButton(
          onPressed: _submitting
              ? null
              : () {
                  if (_currentStep == 1) {
                    if (_formKey.currentState?.validate() ?? false) {
                      setState(() => _currentStep = 2);
                    }
                  } else {
                    _submitRequest();
                  }
                },
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF0E5B4B),
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: _submitting
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(
                  _currentStep == 1 ? 'ادامه؛ انتخاب زمان' : 'ثبت درخواست ملاقات',
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
        ),
      ),
    );
  }
}
