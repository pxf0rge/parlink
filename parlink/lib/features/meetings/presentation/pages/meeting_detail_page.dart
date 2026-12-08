import 'package:flutter/material.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/verified_seal.dart';
import 'package:parlink/features/meetings/data/meetings_repository.dart';
import 'package:parlink/features/meetings/domain/models/meeting_models.dart';
import 'package:parlink/features/meetings/presentation/pages/cancel_meeting_page.dart';
import 'package:parlink/features/meetings/presentation/pages/reschedule_meeting_page.dart';
import 'package:parlink/features/representatives/presentation/pages/representative_office_chat_page.dart';

/// صفحه جزئیات نوبت ملاقات (SCR_02 / SCR_03 / SCR_ONLINE)
class MeetingDetailPage extends StatefulWidget {
  const MeetingDetailPage({
    required this.meetingId,
    this.initialMeeting,
    super.key,
  });

  final int meetingId;
  final MeetingItem? initialMeeting;

  @override
  State<MeetingDetailPage> createState() => _MeetingDetailPageState();
}

class _MeetingDetailPageState extends State<MeetingDetailPage> {
  final _repository = MeetingsRepository();
  late MeetingItem _meeting;
  bool _reminderEnabled = false;
  bool _cameraEnabled = false;
  bool _micEnabled = false;

  @override
  void initState() {
    super.initState();
    _meeting = widget.initialMeeting ??
        MeetingItem(
          id: widget.meetingId,
          requestNumber: '${widget.meetingId}',
          method: MeetingMethod.inPerson,
          status: MeetingStatus.confirmed,
          subject: 'فضای مطالعهٔ کتابخانهٔ محله',
          meetingDay: 'سه‌شنبه ۷ مهر ۱۴۰۵',
          meetingSlot: '۱۰:۳۰ تا ۱۰:۴۵',
          repName: 'دکتر مریم راد',
          locationAddress: 'خیابان فرهنگ، کوچهٔ سرو، پلاک ۱۲',
          coordinatorName: 'نرگس احمدی • کارشناس دفتر',
          logs: const [],
        );
    if (widget.initialMeeting == null) {
      _loadData();
    }
  }

  Future<void> _loadData() async {
    try {
      final res = await _repository.fetchById(widget.meetingId);
      if (mounted) setState(() => _meeting = res);
    } catch (_) {}
  }

  void _openChatWithOffice() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RepresentativeOfficeChatPage(
          representativeName: _meeting.repName?.replaceAll('دکتر ', '') ?? 'مریم راد',
          representativeId: 101,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = _meeting.method == MeetingMethod.phone
        ? 'ملاقات تلفنی'
        : _meeting.method == MeetingMethod.online
            ? 'ملاقات برخط'
            : 'نوبت ملاقات';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF9FBFA),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_forward_rounded, color: Color(0xFF0F2925)),
            onPressed: () => Navigator.of(context).pop(),
          ),
          centerTitle: true,
          title: Text(
            title,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F2925),
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_meeting.method == MeetingMethod.phone)
                  _buildPhoneView()
                else if (_meeting.method == MeetingMethod.online)
                  _buildOnlineView()
                else
                  _buildInPersonView(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // =================== ویو ملاقات حضوری ===================
  Widget _buildInPersonView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // بج وضعیت
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5F1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFA4DFC4)),
            ),
            child: const Text(
              'نوبت قطعی',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0E5B4B),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'ملاقات شما با موفقیت ثبت شد.',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 13,
            color: Color(0xFF68827A),
          ),
        ),
        const SizedBox(height: 14),

        // کارت تاریخ و ساعت با تصویر ۳بعدی تقویم قطعی
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE6EFEA)),
          ),
          child: Row(
            children: [
              Image.asset(
                'assets/images/3d/calendar_confirmed.png',
                width: 64,
                height: 64,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(Icons.event_available_rounded, size: 50, color: Color(0xFF0E5B4B)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      toPersianDigits(_meeting.meetingDay ?? 'سه‌شنبه ۷ مهر ۱۴۰۵'),
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F2925),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      toPersianDigits(_meeting.meetingSlot ?? '۱۰:۳۰ تا ۱۰:۴۵'),
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0E5B4B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      '۱۵ دقیقه • به وقت تهران',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11,
                        color: Color(0xFF68827A),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // کارت روش و طرف گفتگو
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
                children: [
                  Image.asset(
                    'assets/images/3d/mode_in_person.png',
                    width: 32,
                    height: 32,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Icon(Icons.people, color: Color(0xFF0E5B4B)),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'روش:',
                    style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: Color(0xFF68827A)),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'حضوری',
                    style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F2925)),
                  ),
                ],
              ),
              const Divider(height: 20, color: Color(0xFFEDF3F0)),
              Row(
                children: [
                  const Text(
                    'طرف گفتگو:',
                    style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: Color(0xFF68827A)),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${_meeting.repName ?? 'مریم راد'} • نماینده',
                    style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F2925)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // کارت نشانی و نقشه
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE6EFEA)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'دفتر حوزهٔ انتخابیه',
                style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F2925)),
              ),
              const SizedBox(height: 4),
              Text(
                _meeting.locationAddress ?? 'خیابان فرهنگ، کوچهٔ سرو، پلاک ۱۲',
                style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5, color: Color(0xFF68827A)),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('مسیریابی به دفتر نماینده باز شد.')),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0E5B4B),
                    side: const BorderSide(color: Color(0xFF0E5B4B)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.navigation_outlined, size: 18),
                  label: const Text(
                    'مسیریابی',
                    style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13.5, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // تاگل یادآوری
        _buildReminderToggle(),
        const SizedBox(height: 14),

        // ردیف دکمه‌های ثانویه (افزودن به تقویم و گفتگو با دفتر)
        _buildActionRow(),
        const SizedBox(height: 16),

        // لینک‌های تغییر زمان و لغو
        _buildBottomLinks(),
      ],
    );
  }

  // =================== ویو ملاقات تلفنی ===================
  Widget _buildPhoneView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // بج وضعیت
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5F1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFA4DFC4)),
            ),
            child: const Text(
              'نوبت قطعی',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0E5B4B),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // کارت پروفایل هدر
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE6EFEA)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'شماره درخواست ${toPersianDigits(_meeting.requestNumber)}',
                style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5, color: Color(0xFF68827A)),
              ),
              const SizedBox(height: 4),
              Text(
                _meeting.subject,
                style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F2925)),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    _meeting.repName ?? 'دفتر مریم راد',
                    style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFF0E5B4B)),
                  ),
                  const SizedBox(width: 4),
                  const VerifiedSeal(size: 13),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // کارت زمان با آیکون ۳بعدی تلفن
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE6EFEA)),
          ),
          child: Row(
            children: [
              Image.asset(
                'assets/images/3d/mode_phone.png',
                width: 60,
                height: 60,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(Icons.phone_in_talk, size: 50, color: Color(0xFF0E5B4B)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      toPersianDigits(_meeting.meetingDay ?? 'چهارشنبه ۸ مهر ۱۴۰۵'),
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F2925),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      toPersianDigits(_meeting.meetingSlot ?? '۱۱:۰۰ تا ۱۱:۱۵'),
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0E5B4B),
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      '۱۵ دقیقه • به وقت تهران',
                      style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11, color: Color(0xFF68827A)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // کارت طرف گفتگو
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE6EFEA)),
          ),
          child: Row(
            children: [
              const Text(
                'طرف گفتگو:',
                style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: Color(0xFF68827A)),
              ),
              const SizedBox(width: 8),
              Text(
                _meeting.coordinatorName ?? 'نرگس احمدی • کارشناس دفتر',
                style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F2925)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // باکس راهنمای تماس
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF2F9F7),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFA4DFC4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'دفتر با شما تماس می‌گیرد',
                style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0E5B4B)),
              ),
              const SizedBox(height: 4),
              const Text(
                'در ساعت مقرر، تلفن همراهتان در دسترس باشد.',
                style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, color: Color(0xFF68827A)),
              ),
              const Divider(height: 20, color: Color(0xFFE2E8F0)),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'شمارهٔ تماس شما:',
                    style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5, color: Color(0xFF68827A)),
                  ),
                  Text(
                    toPersianDigits('۰۹۱۲۰۰۰۴۵۶۷'),
                    style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13.5, fontWeight: FontWeight.w800, color: Color(0xFF0F2925)),
                  ),
                  InkWell(
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('شماره همراه کاربر به روز شد.')),
                      );
                    },
                    child: const Text(
                      'تغییر شماره',
                      style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11.5, fontWeight: FontWeight.w700, color: Color(0xFF0E5B4B)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        _buildReminderToggle(),
        const SizedBox(height: 14),

        // دکمه بزرگ گفتگو با دفتر
        SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton.icon(
            onPressed: _openChatWithOffice,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0E5B4B),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
            label: const Text(
              'گفتگو با دفتر',
              style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 14.5, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const SizedBox(height: 12),

        _buildBottomLinks(),
      ],
    );
  }

  // =================== ویو ملاقات برخط ===================
  Widget _buildOnlineView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // هویت دفتر
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE6EFEA)),
          ),
          child: Row(
            children: [
              Image.asset(
                'assets/images/3d/mode_online.png',
                width: 44,
                height: 44,
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Icon(Icons.videocam_rounded, color: Color(0xFF0E5B4B)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _meeting.repName ?? 'دفتر مریم راد',
                      style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFF0F2925)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'با ${_meeting.repName ?? 'مریم راد'} • نماینده',
                      style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, color: Color(0xFF68827A)),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5F1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFA4DFC4)),
                ),
                child: const Text(
                  'نوبت قطعی',
                  style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 10.5, fontWeight: FontWeight.w800, color: Color(0xFF0E5B4B)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // کارت شمارش معکوس و متای جلسه
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF2F9F7),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFA4DFC4)),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'زمان جلسه:',
                    style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5, color: Color(0xFF68827A)),
                  ),
                  Text(
                    '${toPersianDigits(_meeting.meetingDay ?? 'پنجشنبه ۹ مهر ۱۴۰۵')} (${toPersianDigits(_meeting.meetingSlot ?? '۹:۴۵ تا ۱۰:۰۰')})',
                    style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF0F2925)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFE0F4EE),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.timer_outlined, size: 16, color: Color(0xFF0E5B4B)),
                    SizedBox(width: 6),
                    Text(
                      '۴ دقیقه تا شروع جلسه',
                      style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5, fontWeight: FontWeight.w800, color: Color(0xFF0E5B4B)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // شبیه‌ساز پیش‌نمایش دوربین
        Container(
          height: 180,
          decoration: BoxDecoration(
            color: const Color(0xFF0F2925),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: const BoxDecoration(
                    color: Color(0xFF1E3A34),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.person, color: Colors.white70, size: 36),
                ),
                const SizedBox(height: 10),
                const Text(
                  'پیش‌نمایش شما',
                  style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 14, fontWeight: FontWeight.w800, color: Colors.white),
                ),
                const SizedBox(height: 2),
                Text(
                  _cameraEnabled ? 'دوربین شما روشن است' : 'دوربین شما خاموش است',
                  style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 11, color: Colors.white70),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // کنترل‌های دوربین و میکروفون
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => setState(() => _cameraEnabled = !_cameraEnabled),
                style: OutlinedButton.styleFrom(
                  backgroundColor: _cameraEnabled ? const Color(0xFFE8F5F1) : Colors.white,
                  foregroundColor: _cameraEnabled ? const Color(0xFF0E5B4B) : const Color(0xFF68827A),
                  side: BorderSide(color: _cameraEnabled ? const Color(0xFF0E5B4B) : const Color(0xFFE0EAE5)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: Icon(_cameraEnabled ? Icons.videocam : Icons.videocam_off, size: 18),
                label: Text(
                  _cameraEnabled ? 'دوربین روشن' : 'دوربین خاموش',
                  style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => setState(() => _micEnabled = !_micEnabled),
                style: OutlinedButton.styleFrom(
                  backgroundColor: _micEnabled ? const Color(0xFFE8F5F1) : Colors.white,
                  foregroundColor: _micEnabled ? const Color(0xFF0E5B4B) : const Color(0xFF68827A),
                  side: BorderSide(color: _micEnabled ? const Color(0xFF0E5B4B) : const Color(0xFFE0EAE5)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: Icon(_micEnabled ? Icons.mic : Icons.mic_off, size: 18),
                label: Text(
                  _micEnabled ? 'میکروفن روشن' : 'میکروفن خاموش',
                  style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // دکمه ورود به اتاق ملاقات
        SizedBox(
          width: double.infinity,
          height: 52,
          child: FilledButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('در حال اتصال به اتاق گفتگوی ویدیویی...'),
                  backgroundColor: Color(0xFF0E5B4B),
                ),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF0E5B4B),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(Icons.meeting_room_rounded, size: 20),
            label: const Text(
              'ورود به اتاق ملاقات',
              style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 15, fontWeight: FontWeight.w800),
            ),
          ),
        ),
        const SizedBox(height: 10),

        Center(
          child: TextButton(
            onPressed: _openChatWithOffice,
            child: const Text(
              'مشکل در ورود؟ گفتگو با دفتر',
              style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF0E5B4B)),
            ),
          ),
        ),
        const SizedBox(height: 10),

        _buildBottomLinks(),
      ],
    );
  }

  // =================== کامپوننت‌های مشترک ===================
  Widget _buildReminderToggle() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE6EFEA)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'یادآوری ملاقات',
                style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF0F2925)),
              ),
              Text(
                'یک ساعت قبل',
                style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 11, color: Color(0xFF68827A)),
              ),
            ],
          ),
          Switch(
            value: _reminderEnabled,
            activeColor: const Color(0xFF0E5B4B),
            onChanged: (val) => setState(() => _reminderEnabled = val),
          ),
        ],
      ),
    );
  }

  Widget _buildActionRow() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('نوبت به تقویم دستگاه افزوده شد.')),
              );
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF0E5B4B),
              side: const BorderSide(color: Color(0xFF0E5B4B)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.calendar_today_rounded, size: 16),
            label: const Text(
              'افزودن به تقویم',
              style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _openChatWithOffice,
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF0E5B4B),
              side: const BorderSide(color: Color(0xFF0E5B4B)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
            label: const Text(
              'گفتگو با دفتر',
              style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomLinks() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        TextButton(
          onPressed: () async {
            final res = await Navigator.of(context).push<bool>(
              MaterialPageRoute(builder: (_) => RescheduleMeetingPage(meeting: _meeting)),
            );
            if (res == true) _loadData();
          },
          child: const Text(
            'درخواست تغییر زمان',
            style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFF68827A)),
          ),
        ),
        Container(width: 1, height: 16, color: const Color(0xFFCBD5E1)),
        TextButton(
          onPressed: () async {
            final res = await Navigator.of(context).push<bool>(
              MaterialPageRoute(builder: (_) => CancelMeetingPage(meeting: _meeting)),
            );
            if (res == true) _loadData();
          },
          child: const Text(
            'لغو ملاقات',
            style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5, fontWeight: FontWeight.w700, color: Color(0xFFD9383A)),
          ),
        ),
      ],
    );
  }
}
