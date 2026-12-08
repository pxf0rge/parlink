import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink_representatives/core/api/meetings_api.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/utils/persian_digits.dart';
import 'package:parlink_representatives/core/widgets/app_cached_image.dart';

class RepMeetingsPage extends StatefulWidget {
  const RepMeetingsPage({super.key});

  @override
  State<RepMeetingsPage> createState() => _RepMeetingsPageState();
}

class _RepMeetingsPageState extends State<RepMeetingsPage> {
  bool _loading = true;
  bool _loadFailed = false;
  List<Map<String, dynamic>> _meetings = [];

  @override
  void initState() {
    super.initState();
    _loadMeetings();
  }

  Future<void> _loadMeetings() async {
    setState(() {
      _loading = true;
      _loadFailed = false;
    });
    final list = await MeetingsApi.fetchRepMeetingsOrNull();
    if (!mounted) return;
    if (list != null) {
      setState(() {
        _meetings = list;
        _loading = false;
      });
      return;
    }

    setState(() {
      _loadFailed = true;
      _meetings = const [];
      _loading = false;
    });
  }

  String _methodLabel(String? method) => switch (method) {
        'phone' => 'تلفنی',
        'online' => 'برخط (آنلاین)',
        _ => 'حضوری',
      };

  ({String label, Color bg, Color fg}) _statusStyle(String? status) =>
      switch (status) {
        'confirmed' => (
            label: 'تأییدشده',
            bg: const Color(0xFFDCFCE7),
            fg: const Color(0xFF15803D),
          ),
        'awaiting_user' => (
            label: 'در انتظار تأیید شهروند',
            bg: const Color(0xFFE0F2FE),
            fg: const Color(0xFF0369A1),
          ),
        'cancelled' => (
            label: 'لغوشده',
            bg: const Color(0xFFFEE2E2),
            fg: const Color(0xFFB91C1C),
          ),
        'completed' => (
            label: 'انجام‌شده',
            bg: const Color(0xFFF3F4F6),
            fg: const Color(0xFF374151),
          ),
        _ => (
            label: 'در انتظار بررسی',
            bg: const Color(0xFFFEF3C7),
            fg: const Color(0xFFD97706),
          ),
      };

  Future<bool> _offerSlot(Map<String, dynamic> m) async {
    final id = (m['id'] as num?)?.toInt() ?? 0;
    final initialDay = (m['offered_day'] ?? m['meeting_day'] ?? '').toString().trim();
    final initialSlot = (m['offered_slot'] ?? m['meeting_slot'] ?? '۱۱:۰۰ - ۱۲:۰۰').toString().trim();
    final dayController = TextEditingController(
      text: initialDay.isNotEmpty ? initialDay : '۱۴۰۵/۰۷/۲۰',
    );
    final slotController = TextEditingController(
      text: initialSlot.isNotEmpty ? initialSlot : '۱۱:۰۰ - ۱۲:۰۰',
    );
    const presetSlots = [
      '۰۹:۰۰ - ۱۰:۰۰',
      '۱۰:۰۰ - ۱۱:۰۰',
      '۱۱:۰۰ - ۱۲:۰۰',
      '۱۵:۰۰ - ۱۶:۰۰',
      '۱۶:۰۰ - ۱۷:۰۰',
    ];

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text(
            'پیشنهاد زمان ملاقات به شهروند',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: dayController,
                  decoration: const InputDecoration(
                    labelText: 'تاریخ پیشنهادی (مثلاً ۱۴۰۵/۰۷/۲۰)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: slotController,
                  decoration: const InputDecoration(
                    labelText: 'بازه زمانی پیشنهادی',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final s in presetSlots)
                      ActionChip(
                        label: Text(s, style: const TextStyle(fontSize: 11.5)),
                        onPressed: () => slotController.text = s,
                      ),
                  ],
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
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: () {
                if (dayController.text.trim().isEmpty ||
                    slotController.text.trim().isEmpty) {
                  return;
                }
                Navigator.pop(ctx, true);
              },
              child: const Text('ارسال به شهروند'),
            ),
          ],
        ),
      ),
    );

    if (ok != true) {
      dayController.dispose();
      slotController.dispose();
      return false;
    }

    final result = await MeetingsApi.offerSlot(
      id,
      dayController.text.trim(),
      slotController.text.trim(),
    );
    dayController.dispose();
    slotController.dispose();

    if (!mounted) return false;
    if (result.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('زمان پیشنهادی برای شهروند ارسال شد.')),
      );
      await _loadMeetings();
      return true;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.message ?? 'ارسال زمان پیشنهادی ناموفق بود.')),
    );
    return false;
  }

  Future<bool> _confirmMeeting(Map<String, dynamic> m) async {
    final id = (m['id'] as num?)?.toInt() ?? 0;
    final method = m['method']?.toString() ?? 'in_person';
    final addressCtrl = TextEditingController(
      text: (m['location_address'] ??
              'تهران، بهارستان، ساختمان مراجعات مردمی مجلس شورای اسلامی')
          .toString(),
    );
    final lobbyCtrl = TextEditingController(
      text: (m['online_lobby_room'] ?? 'lobby-$id').toString(),
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text(
            'تأیید نهایی درخواست ملاقات',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'زمان جلسه: ${PersianDigits.toPersian('${m['meeting_day'] ?? ''} ساعت ${m['meeting_slot'] ?? ''}')}',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              if (method == 'online')
                TextField(
                  controller: lobbyCtrl,
                  decoration: const InputDecoration(
                    labelText: 'شناسه / اتاق جلسه برخط',
                    border: OutlineInputBorder(),
                  ),
                )
              else if (method == 'in_person')
                TextField(
                  controller: addressCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'نشانی محل ملاقات',
                    border: OutlineInputBorder(),
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('انصراف'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('تأیید نهایی'),
            ),
          ],
        ),
      ),
    );

    if (ok != true) {
      addressCtrl.dispose();
      lobbyCtrl.dispose();
      return false;
    }

    final result = await MeetingsApi.confirm(
      id,
      address: method == 'in_person' ? addressCtrl.text.trim() : null,
      lobbyRoom: method == 'online' ? lobbyCtrl.text.trim() : null,
    );
    addressCtrl.dispose();
    lobbyCtrl.dispose();

    if (!mounted) return false;
    if (result.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('جلسه با موفقیت تأیید و نهایی شد.')),
      );
      await _loadMeetings();
      return true;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.message ?? 'تأیید جلسه ناموفق بود.')),
    );
    return false;
  }

  Future<void> _openDetails(Map<String, dynamic> initial) async {
    final id = (initial['id'] as num?)?.toInt() ?? 0;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => _MeetingDetailSheet(
        meetingId: id,
        initial: initial,
        methodLabel: _methodLabel,
        statusStyle: _statusStyle,
        onConfirm: (m) async {
          final done = await _confirmMeeting(m);
          if (done && sheetCtx.mounted) Navigator.pop(sheetCtx);
        },
        onOfferSlot: (m) async {
          final done = await _offerSlot(m);
          if (done && sheetCtx.mounted) Navigator.pop(sheetCtx);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('کارتابل ملاقات‌های مردمی'),
          centerTitle: true,
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : _loadFailed
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('دریافت کارتابل ملاقات‌ها ناموفق بود.'),
                        const SizedBox(height: 10),
                        FilledButton(
                          onPressed: _loadMeetings,
                          child: const Text('تلاش مجدد'),
                        ),
                      ],
                    ),
                  )
                : _meetings.isEmpty
                    ? RefreshIndicator(
                        onRefresh: _loadMeetings,
                        child: ListView(
                          children: const [
                            SizedBox(height: 160),
                            Center(child: Text('درخواست ملاقاتی وجود ندارد.')),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadMeetings,
                        child: ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: _meetings.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final m = _meetings[index];
                            final id = (m['id'] as num?)?.toInt() ?? 0;
                            final citizen =
                                '${m['citizen_first_name'] ?? ''} ${m['citizen_last_name'] ?? ''}'
                                    .trim();
                            final status = m['status']?.toString();
                            final st = _statusStyle(status);
                            final isFinal = status == 'confirmed' ||
                                status == 'cancelled' ||
                                status == 'completed';
                            final note = (m['note'] ?? '').toString().trim();
                            final hasAttachment =
                                (m['attachment_url'] ?? '').toString().trim().isNotEmpty;

                            return InkWell(
                              onTap: () => _openDetails(m),
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: st.bg,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            st.label,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: st.fg,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.background,
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            _methodLabel(m['method']?.toString()),
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                        if (hasAttachment) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 7,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.primary.withValues(alpha: 0.1),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: const Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.attach_file_rounded,
                                                  size: 13,
                                                  color: AppColors.primaryDark,
                                                ),
                                                SizedBox(width: 3),
                                                Text(
                                                  'پیوست',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: AppColors.primaryDark,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                        const Spacer(),
                                        Text(
                                          'کد: ${PersianDigits.toPersian('${m['request_number'] ?? id}')}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      m['subject']?.toString() ?? '',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    if (note.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      Text(
                                        note,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: AppColors.textSecondary,
                                          height: 1.45,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 8),
                                    Wrap(
                                      spacing: 14,
                                      runSpacing: 4,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.person_outline,
                                              size: 16,
                                              color: AppColors.textMuted,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'متقاضی: ${citizen.isEmpty ? 'شهروند' : citizen}',
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.phone_outlined,
                                              size: 16,
                                              color: AppColors.textMuted,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              PersianDigits.toPersian(
                                                m['citizen_phone']?.toString() ?? '—',
                                              ),
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                color: AppColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.access_time_rounded,
                                          size: 16,
                                          color: AppColors.primary,
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            PersianDigits.toPersian(
                                              '${m['meeting_day'] ?? ''} ساعت ${m['meeting_slot'] ?? ''}',
                                            ),
                                            style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ),
                                        TextButton.icon(
                                          onPressed: () => _openDetails(m),
                                          icon: const Icon(Icons.visibility_outlined, size: 16),
                                          label: const Text('جزئیات کامل', style: TextStyle(fontSize: 12)),
                                          style: TextButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(horizontal: 6),
                                            minimumSize: const Size(0, 30),
                                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (status == 'awaiting_user' &&
                                        (m['offered_day'] ?? '').toString().isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        PersianDigits.toPersian(
                                          'زمان پیشنهادی شما: ${m['offered_day']} ساعت ${m['offered_slot'] ?? ''}',
                                        ),
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Color(0xFF0369A1),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        if (!isFinal) ...[
                                          Expanded(
                                            child: FilledButton(
                                              style: FilledButton.styleFrom(
                                                backgroundColor: AppColors.primary,
                                              ),
                                              onPressed: () => _confirmMeeting(m),
                                              child: const Text('تأیید جلسه'),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: OutlinedButton(
                                              onPressed: () => _offerSlot(m),
                                              child: const Text('پیشنهاد زمان دیگر'),
                                            ),
                                          ),
                                        ] else
                                          Expanded(
                                            child: Text(
                                              status == 'confirmed'
                                                  ? 'جلسه نهایی و قطعی شده است.'
                                                  : st.label,
                                              style: TextStyle(
                                                color: st.fg,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 13,
                                              ),
                                              textAlign: TextAlign.center,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
      ),
    );
  }
}

class _MeetingDetailSheet extends StatefulWidget {
  const _MeetingDetailSheet({
    required this.meetingId,
    required this.initial,
    required this.methodLabel,
    required this.statusStyle,
    required this.onConfirm,
    required this.onOfferSlot,
  });

  final int meetingId;
  final Map<String, dynamic> initial;
  final String Function(String?) methodLabel;
  final ({String label, Color bg, Color fg}) Function(String?) statusStyle;
  final Future<void> Function(Map<String, dynamic>) onConfirm;
  final Future<void> Function(Map<String, dynamic>) onOfferSlot;

  @override
  State<_MeetingDetailSheet> createState() => _MeetingDetailSheetState();
}

class _MeetingDetailSheetState extends State<_MeetingDetailSheet> {
  late Map<String, dynamic> _data;
  bool _loadingDetail = true;

  @override
  void initState() {
    super.initState();
    _data = Map<String, dynamic>.from(widget.initial);
    _fetchFull();
  }

  Future<void> _fetchFull() async {
    final full = await MeetingsApi.fetchMeetingDetail(widget.meetingId);
    if (!mounted) return;
    setState(() {
      if (full != null) {
        _data = {..._data, ...full};
      }
      _loadingDetail = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final st = widget.statusStyle(_data['status']?.toString());
    final status = _data['status']?.toString();
    final isFinal =
        status == 'confirmed' || status == 'cancelled' || status == 'completed';
    final citizen =
        '${_data['citizen_first_name'] ?? ''} ${_data['citizen_last_name'] ?? ''}'
            .trim();
    final note = (_data['note'] ?? '').toString().trim();
    final attachmentUrl = (_data['attachment_url'] ?? '').toString().trim();
    final locationAddress = (_data['location_address'] ?? '').toString().trim();
    final lobbyRoom = (_data['online_lobby_room'] ?? '').toString().trim();
    final coordinatorName = (_data['coordinator_name'] ?? '').toString().trim();
    final coordinatorPhone = (_data['coordinator_phone'] ?? '').toString().trim();
    final cancelReason = (_data['cancel_reason'] ?? '').toString().trim();
    final logs = (_data['logs'] as List?)?.whereType<Map>().toList() ?? const [];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: DraggableScrollableSheet(
        initialChildSize: 0.78,
        minChildSize: 0.5,
        maxChildSize: 0.94,
        expand: false,
        builder: (context, scrollController) {
          return Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: st.bg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            st.label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: st.fg,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'کد پیگیری: ${PersianDigits.toPersian('${_data['request_number'] ?? widget.meetingId}')}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _data['subject']?.toString() ?? '',
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _InfoRow(
                      icon: Icons.person_outline,
                      label: 'متقاضی',
                      value: citizen.isEmpty ? 'شهروند' : citizen,
                    ),
                    _InfoRow(
                      icon: Icons.phone_outlined,
                      label: 'شماره تماس',
                      value: PersianDigits.toPersian(
                        _data['citizen_phone']?.toString() ?? '—',
                      ),
                    ),
                    _InfoRow(
                      icon: Icons.video_call_outlined,
                      label: 'نوع ملاقات',
                      value: widget.methodLabel(_data['method']?.toString()),
                    ),
                    _InfoRow(
                      icon: Icons.event_outlined,
                      label: 'زمان درخواستی شهروند',
                      value: PersianDigits.toPersian(
                        '${_data['meeting_day'] ?? '—'} ساعت ${_data['meeting_slot'] ?? '—'}',
                      ),
                    ),
                    if ((_data['offered_day'] ?? '').toString().isNotEmpty)
                      _InfoRow(
                        icon: Icons.schedule_send_outlined,
                        label: 'زمان پیشنهادی دفتر',
                        value: PersianDigits.toPersian(
                          '${_data['offered_day']} ساعت ${_data['offered_slot'] ?? ''}',
                        ),
                      ),
                    if (locationAddress.isNotEmpty)
                      _InfoRow(
                        icon: Icons.location_on_outlined,
                        label: 'نشانی محل ملاقات',
                        value: locationAddress,
                      ),
                    if (lobbyRoom.isNotEmpty)
                      _InfoRow(
                        icon: Icons.meeting_room_outlined,
                        label: 'اتاق آنلاین',
                        value: lobbyRoom,
                      ),
                    if (coordinatorName.isNotEmpty || coordinatorPhone.isNotEmpty)
                      _InfoRow(
                        icon: Icons.support_agent_outlined,
                        label: 'هماهنگ‌کننده',
                        value: PersianDigits.toPersian(
                          [coordinatorName, coordinatorPhone]
                              .where((s) => s.isNotEmpty)
                              .join(' • '),
                        ),
                      ),
                    if (cancelReason.isNotEmpty)
                      _InfoRow(
                        icon: Icons.cancel_outlined,
                        label: 'علت لغو',
                        value: cancelReason,
                      ),
                    const SizedBox(height: 12),
                    const Text(
                      'شرح درخواست شهروند',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        note.isNotEmpty ? note : 'توضیح اضافه‌ای ثبت نشده است.',
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.6,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    if (attachmentUrl.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Text(
                        'فایل پیوست',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _MeetingAttachmentPreview(
                        rawUrl: attachmentUrl,
                      ),
                    ],
                    if (_loadingDetail)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      )
                    else if (logs.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      const Text(
                        'تاریخچه اقدامات',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      for (final log in logs)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 5),
                                child: Icon(
                                  Icons.circle,
                                  size: 7,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${log['description'] ?? log['action'] ?? ''} (${PersianDigits.toPersian('${log['created_at'] ?? ''}')})',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    if (!isFinal) ...[
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              onPressed: () => widget.onConfirm(_data),
                              child: const Text('تأیید جلسه'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              onPressed: () => widget.onOfferSlot(_data),
                              child: const Text('پیشنهاد زمان دیگر'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: AppColors.primary),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MeetingAttachmentPreview extends StatelessWidget {
  const _MeetingAttachmentPreview({required this.rawUrl});

  final String rawUrl;

  String get _resolvedUrl {
    var trimmed = rawUrl.trim().replaceAll(
      '/parlink_backend/parlink_backend/',
      '/parlink_backend/',
    );
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    if (trimmed.startsWith('/parlink_backend/')) {
      return 'https://parlinkapp.ir$trimmed';
    }
    if (trimmed.startsWith('/')) {
      trimmed = trimmed.substring(1);
    }
    return 'https://parlinkapp.ir/parlink_backend/$trimmed';
  }

  bool get _isImage {
    final lower = _resolvedUrl.toLowerCase().split('?').first;
    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.bmp');
  }

  String get _fileName {
    final uri = Uri.tryParse(_resolvedUrl);
    final segs = uri?.pathSegments ?? const [];
    if (segs.isNotEmpty && segs.last.trim().isNotEmpty) {
      return segs.last;
    }
    return 'فایل پیوست';
  }

  void _openImageDialog(BuildContext context, String url) {
    showDialog<void>(
      context: context,
      builder: (_) => Dialog.fullscreen(
        backgroundColor: Colors.black.withValues(alpha: 0.94),
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: AppCachedNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Positioned(
              top: 40,
              right: 16,
              child: IconButton(
                icon: const Icon(Icons.close_rounded, color: Colors.white, size: 28),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final url = _resolvedUrl;
    if (_isImage) {
      return InkWell(
        onTap: () => _openImageDialog(context, url),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 170,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Stack(
              fit: StackFit.expand,
              children: [
                AppCachedNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.cover,
                ),
                Positioned(
                  bottom: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.zoom_in_rounded, size: 15, color: Colors.white),
                        SizedBox(width: 4),
                        Text(
                          'مشاهده تصویر پیوست',
                          style: TextStyle(fontSize: 11.5, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.insert_drive_file_rounded, color: AppColors.primary, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _fileName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: url));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('لینک فایل پیوست کپی شد.')),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: const Text('کپی لینک', style: TextStyle(fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
