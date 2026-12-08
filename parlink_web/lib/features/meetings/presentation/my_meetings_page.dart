import 'package:flutter/material.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/core/utils.dart';
import 'package:parlink_web/features/meetings/data/meetings_repository.dart';
import 'package:parlink_web/features/meetings/domain/meeting_models.dart';
import 'package:parlink_web/features/meetings/presentation/meeting_detail_page.dart';
import 'package:parlink_web/features/meetings/presentation/request_meeting_wizard_page.dart';

class MyMeetingsPage extends StatefulWidget {
  const MyMeetingsPage({super.key});

  @override
  State<MyMeetingsPage> createState() => _MyMeetingsPageState();
}

class _MyMeetingsPageState extends State<MyMeetingsPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _repository = MeetingsRepository();

  bool _loading = true;
  List<MeetingItem> _allMeetings = const [];
  MeetingMethod? _selectedMethodFilter;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() => setState(() {}));
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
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
        final matchesTab = m.status == MeetingStatus.pending ||
            m.status == MeetingStatus.awaitingUser ||
            m.status == MeetingStatus.confirmed;
        final matchesFilter =
            _selectedMethodFilter == null || m.method == _selectedMethodFilter;
        return matchesTab && matchesFilter;
      }).toList();

  List<MeetingItem> get _pastMeetings => _allMeetings.where((m) {
        final matchesTab = m.status == MeetingStatus.cancelled ||
            m.status == MeetingStatus.completed;
        final matchesFilter =
            _selectedMethodFilter == null || m.method == _selectedMethodFilter;
        return matchesTab && matchesFilter;
      }).toList();

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('ملاقات‌های من با نماینده'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'تازه‌سازی',
              onPressed: _loadData,
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          onPressed: () async {
            await Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const RequestMeetingWizardPage(),
              ),
            );
            _loadData();
          },
          icon: const Icon(Icons.add_rounded),
          label: const Text('درخواست ملاقات جدید'),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _loadData,
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
                      children: [
                        // بنر بالا
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Stack(
                            children: [
                              Container(
                                height: 140,
                                width: double.infinity,
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Color(0xFF008F82),
                                      Color(0xFF00A898),
                                      Color(0xFF0080D8),
                                    ],
                                    begin: Alignment.topRight,
                                    end: Alignment.bottomLeft,
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 24,
                                top: 24,
                                bottom: 24,
                                left: 160,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Text(
                                      'دیدار مستقیم با نماینده و مسئولان دفتر',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'درخواست‌های حضوری، تلفنی یا ویدیویی خود را ثبت و وضعیت نوبت‌ها را پیگیری کنید.',
                                      style: TextStyle(
                                        color: Colors.white.withValues(alpha: 0.9),
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Positioned(
                                left: 16,
                                bottom: 10,
                                top: 10,
                                child: Image.asset(
                                  'assets/images/meetings/banner_meetings.png',
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.calendar_month_rounded,
                                    size: 70,
                                    color: Colors.white24,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // فیلتر شیوه ملاقات
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              FilterChip(
                                label: const Text('همه شیوه‌ها'),
                                selected: _selectedMethodFilter == null,
                                onSelected: (_) =>
                                    setState(() => _selectedMethodFilter = null),
                              ),
                              const SizedBox(width: 8),
                              FilterChip(
                                label: const Text('حضوری'),
                                selected: _selectedMethodFilter ==
                                    MeetingMethod.inPerson,
                                onSelected: (_) => setState(() =>
                                    _selectedMethodFilter =
                                        MeetingMethod.inPerson),
                              ),
                              const SizedBox(width: 8),
                              FilterChip(
                                label: const Text('تلفنی'),
                                selected:
                                    _selectedMethodFilter == MeetingMethod.phone,
                                onSelected: (_) => setState(() =>
                                    _selectedMethodFilter =
                                        MeetingMethod.phone),
                              ),
                              const SizedBox(width: 8),
                              FilterChip(
                                label: const Text('دیدار ویدیویی برخط'),
                                selected:
                                    _selectedMethodFilter == MeetingMethod.online,
                                onSelected: (_) => setState(() =>
                                    _selectedMethodFilter =
                                        MeetingMethod.online),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        // تب‌ها
                        TabBar(
                          controller: _tabController,
                          labelColor: AppColors.primary,
                          indicatorColor: AppColors.primary,
                          unselectedLabelColor: AppColors.textMuted,
                          tabs: [
                            Tab(
                              text:
                                  'جلسات پیش‌رو (${toPersianNumber(_upcomingMeetings.length)})',
                            ),
                            Tab(
                              text:
                                  'سوابق و گذشته (${toPersianNumber(_pastMeetings.length)})',
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // لیست آیتم‌های تب جاری
                        ...(_tabController.index == 0
                                ? _upcomingMeetings
                                : _pastMeetings)
                            .map((m) => _buildMeetingCard(context, m)),

                        if ((_tabController.index == 0
                                ? _upcomingMeetings
                                : _pastMeetings)
                            .isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40),
                            child: Center(
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.event_busy_rounded,
                                    size: 56,
                                    color: AppColors.textMuted
                                        .withValues(alpha: 0.5),
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    _tabController.index == 0
                                        ? 'جلسهٔ فعالی در این بخش ندارید.'
                                        : 'سابقه‌ای در این بخش یافت نشد.',
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildMeetingCard(BuildContext context, MeetingItem item) {
    final methodIcon = switch (item.method) {
      MeetingMethod.inPerson => Icons.location_on_outlined,
      MeetingMethod.phone => Icons.phone_in_talk_outlined,
      MeetingMethod.online => Icons.videocam_outlined,
    };

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => MeetingDetailPage(
                meetingId: item.id,
                initialMeeting: item,
              ),
            ),
          );
          _loadData();
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: Color(item.status.bgCode),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      item.status.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(item.status.fgCode),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'کد پیگیری: ${item.requestNumberFa}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                item.subject,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(methodIcon, size: 16, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Text(
                    item.method.label,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Icon(Icons.person_outline,
                      size: 16, color: AppColors.textSecondary),
                  const SizedBox(width: 4),
                  Text(
                    item.repName ?? 'نماینده',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.schedule_rounded,
                      size: 16, color: AppColors.primary),
                  const SizedBox(width: 4),
                  Text(
                    item.meetingDay != null
                        ? '${item.meetingDay} ساعت ${item.meetingSlot ?? ''}'
                        : (item.offeredDay != null
                            ? 'پیشنهاد دفتر: ${item.offeredDay} ساعت ${item.offeredSlot ?? ''}'
                            : 'در انتظار تعیین زمان توسط دفتر'),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                  const Spacer(),
                  const Icon(Icons.chevron_left_rounded,
                      color: AppColors.textMuted),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
