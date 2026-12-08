import 'package:flutter/material.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/verified_seal.dart';
import 'package:parlink/features/meetings/data/meetings_repository.dart';
import 'package:parlink/features/meetings/domain/models/meeting_models.dart';
import 'package:parlink/features/meetings/presentation/pages/meeting_detail_page.dart';
import 'package:parlink/features/meetings/presentation/pages/office_proposal_page.dart';
import 'package:parlink/features/meetings/presentation/pages/request_meeting_wizard_page.dart';

/// صفحه لیست ملاقات‌های من (SCR_01) مطابق با اسکرین‌شات «لیست ملاقات های من.webp»
class MyMeetingsPage extends StatefulWidget {
  const MyMeetingsPage({super.key});

  @override
  State<MyMeetingsPage> createState() => _MyMeetingsPageState();
}

class _MyMeetingsPageState extends State<MyMeetingsPage> {
  final _repository = MeetingsRepository();
  int _activeTabIndex = 0; // 0: پیش‌رو, 1: گذشته
  bool _loading = true;
  List<MeetingItem> _allMeetings = const [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    final items = await _repository.fetchMine();
    if (mounted) {
      setState(() {
        _allMeetings = items;
        _loading = false;
      });
    }
  }

  List<MeetingItem> get _upcomingMeetings => _allMeetings.where((m) {
        return m.status == MeetingStatus.pending ||
            m.status == MeetingStatus.awaitingUser ||
            m.status == MeetingStatus.confirmed;
      }).toList();

  List<MeetingItem> get _pastMeetings => _allMeetings.where((m) {
        return m.status == MeetingStatus.cancelled ||
            m.status == MeetingStatus.completed;
      }).toList();

  @override
  Widget build(BuildContext context) {
    final activeList = _activeTabIndex == 0 ? _upcomingMeetings : _pastMeetings;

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
          title: const Text(
            'ملاقات',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F2925),
            ),
          ),
        ),
        body: SafeArea(
          child: Stack(
            children: [
              RefreshIndicator(
                color: const Color(0xFF0E5B4B),
                onRefresh: _loadData,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                  children: [
                    // کارت هدر با تصویرسازی سه‌بعدی تقویم
                    _buildHeaderCard(),
                    const SizedBox(height: 16),

                    // تب‌های سگمنتی (پیش‌رو / گذشته)
                    _buildSegmentedTabs(),
                    const SizedBox(height: 16),

                    // لیست کارت‌ها
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Center(
                          child: CircularProgressIndicator(color: Color(0xFF0E5B4B)),
                        ),
                      )
                    else if (activeList.isEmpty)
                      _buildEmptyState()
                    else
                      ...activeList.map(_buildMeetingCard),
                  ],
                ),
              ),

              // دکمه شناور پایینی برای درخواست ملاقات
              Positioned(
                bottom: 16,
                left: 16,
                right: 16,
                child: SizedBox(
                  height: 52,
                  child: FilledButton.icon(
                    onPressed: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const RequestMeetingWizardPage(),
                        ),
                      );
                      _loadData();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0E5B4B),
                      foregroundColor: Colors.white,
                      elevation: 4,
                      shadowColor: const Color(0x330E5B4B),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    icon: const Icon(Icons.calendar_month_outlined, size: 20),
                    label: const Text(
                      'درخواست ملاقات',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE6EFEA)),
      ),
      child: Row(
        children: [
          Image.asset(
            'assets/images/3d/calendar_header.png',
            width: 58,
            height: 58,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Icon(
              Icons.calendar_month_rounded,
              size: 46,
              color: Color(0xFF0E5B4B),
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ملاقات‌های من',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0F2925),
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'درخواست‌ها و زمان‌های هماهنگ‌شده',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12,
                    color: Color(0xFF68827A),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentedTabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEDF3F0),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: () => setState(() => _activeTabIndex = 0),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: _activeTabIndex == 0 ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: _activeTabIndex == 0
                      ? const [BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2))]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  'پیش‌رو',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    fontWeight: _activeTabIndex == 0 ? FontWeight.w800 : FontWeight.w600,
                    color: _activeTabIndex == 0 ? const Color(0xFF0E5B4B) : const Color(0xFF68827A),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: () => setState(() => _activeTabIndex = 1),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: _activeTabIndex == 1 ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: _activeTabIndex == 1
                      ? const [BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2))]
                      : null,
                ),
                alignment: Alignment.center,
                child: Text(
                  'گذشته',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    fontWeight: _activeTabIndex == 1 ? FontWeight.w800 : FontWeight.w600,
                    color: _activeTabIndex == 1 ? const Color(0xFF0E5B4B) : const Color(0xFF68827A),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMeetingCard(MeetingItem meeting) {
    // تعیین بج وضعیت و دکمه اقدام بر اساس status
    String badgeText;
    Color badgeBg;
    Color badgeFg;
    Color badgeBorder;
    String actionLabel;
    VoidCallback onAction;

    if (meeting.status == MeetingStatus.confirmed) {
      badgeText = 'قطعی';
      badgeBg = const Color(0xFFE8F5F1);
      badgeFg = const Color(0xFF0E5B4B);
      badgeBorder = const Color(0xFFA4DFC4);
      actionLabel = 'جزئیات نوبت';
      onAction = () async {
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => MeetingDetailPage(meetingId: meeting.id, initialMeeting: meeting)),
        );
        _loadData();
      };
    } else if (meeting.status == MeetingStatus.awaitingUser) {
      badgeText = 'منتظر پاسخ شما';
      badgeBg = const Color(0xFFFEF7E6);
      badgeFg = const Color(0xFFB7791F);
      badgeBorder = const Color(0xFFFBD38D);
      actionLabel = 'دیدن پیشنهاد';
      onAction = () async {
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => OfficeProposalPage(meeting: meeting)),
        );
        _loadData();
      };
    } else if (meeting.status == MeetingStatus.cancelled) {
      badgeText = 'لغوشده';
      badgeBg = const Color(0xFFFFF5F5);
      badgeFg = const Color(0xFFD9383A);
      badgeBorder = const Color(0xFFFED7D7);
      actionLabel = 'مشاهده جزئیات';
      onAction = () async {
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => MeetingDetailPage(meetingId: meeting.id, initialMeeting: meeting)),
        );
        _loadData();
      };
    } else {
      badgeText = 'در انتظار هماهنگی';
      badgeBg = const Color(0xFFFEF7E6);
      badgeFg = const Color(0xFFB7791F);
      badgeBorder = const Color(0xFFFBD38D);
      actionLabel = 'پیگیری درخواست';
      onAction = () async {
        await Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => MeetingDetailPage(meetingId: meeting.id, initialMeeting: meeting)),
        );
        _loadData();
      };
    }

    final displayTime = meeting.status == MeetingStatus.awaitingUser
        ? 'پیشنهاد دفتر: ${toPersianDigits(meeting.offeredDay ?? meeting.meetingDay ?? 'چهارشنبه ۸ مهر')} ، ${toPersianDigits(meeting.offeredSlot ?? '۱۱:۰۰')}'
        : meeting.status == MeetingStatus.pending
            ? 'هنوز زمانی تعیین نشده است.'
            : '${toPersianDigits(meeting.meetingDay ?? 'سه‌شنبه ۷ مهر')} ، ${toPersianDigits(meeting.meetingSlot ?? '۱۰:۳۰')}';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE6EFEA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ردیف بج وضعیت و موضوع
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: badgeBorder),
                ),
                child: Text(
                  badgeText,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: badgeFg,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                'شماره ${toPersianDigits(meeting.requestNumber)}',
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 11,
                  color: Color(0xFF9AB1A9),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // موضوع جلسه
          Text(
            meeting.subject,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F2925),
            ),
          ),
          const SizedBox(height: 6),

          // دفتر و طرف گفتگو
          Row(
            children: [
              Text(
                meeting.repName ?? 'دفتر مریم راد',
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0E5B4B),
                ),
              ),
              const SizedBox(width: 4),
              const VerifiedSeal(size: 13),
              const SizedBox(width: 8),
              Text(
                '• با ${meeting.repName ?? 'مریم راد'} (نماینده)',
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 11.5,
                  color: Color(0xFF68827A),
                ),
              ),
            ],
          ),
          const Divider(height: 18, color: Color(0xFFEDF3F0)),

          // شیوه و زمان
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFF2F9F7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  meeting.method.label,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0E5B4B),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  displayTime,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11.5,
                    color: Color(0xFF68827A),
                  ),
                ),
              ),
              InkWell(
                onTap: onAction,
                child: Text(
                  actionLabel,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0E5B4B),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      alignment: Alignment.center,
      child: Column(
        children: [
          Image.asset(
            'assets/images/3d/calendar_header.png',
            width: 70,
            height: 70,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Icon(Icons.event_note_rounded, size: 60, color: Color(0xFFCBD5E1)),
          ),
          const SizedBox(height: 14),
          const Text(
            'ملاقاتی در این بخش وجود ندارد.',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Color(0xFF68827A),
            ),
          ),
        ],
      ),
    );
  }
}
