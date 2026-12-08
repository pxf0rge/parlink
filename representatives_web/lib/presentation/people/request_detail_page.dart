import 'package:flutter/material.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/utils/persian_digits.dart';
import 'package:parlink_representatives_web/core/widgets/common.dart';
import 'package:parlink_representatives_web/core/widgets/parl_avatar.dart';
import 'package:parlink_representatives_web/core/widgets/status_chip.dart';
import 'package:parlink_representatives_web/domain/enums.dart';
import 'package:parlink_representatives_web/domain/models/citizen_request.dart';
import 'package:parlink_representatives_web/domain/models/citizens.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';

/// جزئیات درخواست شهروند + اقدام‌های دفتر.
class RequestDetailPage extends StatefulWidget {
  const RequestDetailPage({super.key, required this.requestId});

  final String requestId;

  @override
  State<RequestDetailPage> createState() => _RequestDetailPageState();
}

class _RequestDetailPageState extends State<RequestDetailPage> {
  static const _referralTargets = [
    'شهرداری بیرجند',
    'فرمانداری شهرستان',
    'اداره راه و شهرسازی',
    'اداره امور آب منطقه‌ای',
    'دانشگاه علوم پزشکی',
    'اداره کل نوسازی مدارس',
    'شرکت شهرک‌های صنعتی',
  ];

  MockStore get store => MockStore.instance;

  Future<void> _respond() async {
    final text = await _showComposeSheet(
      title: 'پاسخ به شهروند',
      hint: 'متن پاسخ را بنویسید…',
      confirmLabel: 'ارسال پاسخ',
    );
    if (text == null || !mounted) return;
    final ok = await store.respondToRequest(widget.requestId, text);
    if (!mounted) return;
    showToast(
      context,
      ok
          ? 'پاسخ ثبت و برای شهروند ارسال شد.'
          : 'ارسال پاسخ ناموفق بود. دوباره تلاش کنید.',
    );
  }

  Future<void> _changeStatus() async {
    final request = store.requestById(widget.requestId);
    if (request == null) return;
    final selected = await showOptionSheet<RequestStatus>(
      context,
      title: 'تغییر وضعیت درخواست',
      options: [
        for (final status in RequestStatus.values)
          SheetOption(
            label: status.label,
            selected: status == request.status,
            value: status,
          ),
      ],
    );
    if (selected == null || selected == request.status || !mounted) return;
    final ok = await store.updateRequestStatus(widget.requestId, selected);
    if (!mounted) return;
    showToast(
      context,
      ok
          ? 'وضعیت به «${selected.label}» تغییر کرد.'
          : 'تغییر وضعیت ناموفق بود. دوباره تلاش کنید.',
    );
  }

  Future<void> _refer() async {
    final selected = await showOptionSheet<String>(
      context,
      title: 'ارجاع به نهاد مربوطه',
      options: [
        for (final target in _referralTargets)
          SheetOption(label: target, value: target),
      ],
    );
    if (selected == null || !mounted) return;
    final ok = await store.referRequest(widget.requestId, selected);
    if (!mounted) return;
    showToast(
      context,
      ok
          ? 'درخواست به $selected ارجاع شد.'
          : 'ارجاع ناموفق بود. دوباره تلاش کنید.',
    );
  }

  Future<void> _addNote() async {
    final text = await _showComposeSheet(
      title: 'ثبت یادداشت داخلی',
      hint: 'یادداشت فقط برای دفتر نماینده قابل مشاهده است…',
      confirmLabel: 'ثبت یادداشت',
      multiline: true,
    );
    if (text == null || !mounted) return;
    final ok = await store.addRequestNote(widget.requestId, text);
    if (!mounted) return;
    showToast(
      context,
      ok ? 'یادداشت ثبت شد.' : 'ثبت یادداشت ناموفق بود. دوباره تلاش کنید.',
    );
  }

  Future<void> _openActions() async {
    final action = await showOptionSheet<String>(
      context,
      title: 'اقدامات',
      options: const [
        SheetOption(
          label: 'پاسخ دادن',
          icon: Icons.reply_rounded,
          value: 'respond',
        ),
        SheetOption(
          label: 'ارجاع',
          icon: Icons.outbound_rounded,
          value: 'refer',
        ),
        SheetOption(
          label: 'تغییر وضعیت',
          icon: Icons.loop_rounded,
          value: 'status',
        ),
        SheetOption(
          label: 'ثبت یادداشت',
          icon: Icons.sticky_note_2_outlined,
          value: 'note',
        ),
      ],
    );
    if (action == null || !mounted) return;
    switch (action) {
      case 'respond':
        await _respond();
      case 'refer':
        await _refer();
      case 'status':
        await _changeStatus();
      case 'note':
        await _addNote();
    }
  }

  Future<String?> _showComposeSheet({
    required String title,
    required String hint,
    required String confirmLabel,
    bool multiline = false,
  }) async {
    final controller = TextEditingController();
    final submitted = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SafeArea(
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.divider,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    minLines: multiline ? 3 : 1,
                    maxLines: multiline ? 6 : 3,
                    textInputAction: multiline
                        ? TextInputAction.newline
                        : TextInputAction.send,
                    onSubmitted: multiline
                        ? null
                        : (value) => Navigator.of(context).pop(value),
                    decoration: fieldDecoration(
                      hint: hint,
                      icon: Icons.edit_outlined,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () =>
                        Navigator.of(context).pop(controller.text.trim()),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(
                      confirmLabel,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    controller.dispose();
    if (submitted == null || submitted.isEmpty) return null;
    return submitted;
  }

  InputDecoration fieldDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.textMuted),
      prefixIcon: Icon(icon, size: 20, color: AppColors.textMuted),
      filled: true,
      fillColor: AppColors.background,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final request = store.requestById(widget.requestId);
        if (request == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('درخواست')),
            body: const EmptyState(
              icon: Icons.inbox_outlined,
              title: 'درخواست یافت نشد',
              subtitle: 'این درخواست در داده‌های نمایشی وجود ندارد.',
            ),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: Text('درخواست ${toPersianDigits(request.id)}'),
            actions: [
              IconButton(
                onPressed: _openActions,
                icon: const Icon(Icons.more_horiz_rounded),
                color: AppColors.textSecondary,
                tooltip: 'اقدامات',
              ),
              const SizedBox(width: 4),
            ],
          ),
          bottomNavigationBar: _ActionBar(
            onRespond: _respond,
            onMore: _openActions,
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              _CitizenHeader(request: request),
              const SizedBox(height: 14),
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            request.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.w800, height: 1.5),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      request.description,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.8,
                          ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        CategoryChip(label: request.category),
                        StatusChip(
                          label: request.status.label,
                          colors: requestStatusColors(request.status),
                        ),
                        if (request.referredTo.isNotEmpty)
                          StatusChip(
                            label: 'ارجاع به ${request.referredTo}',
                            colors: ChipColors.purple,
                            icon: Icons.outbound_rounded,
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(height: 1, color: AppColors.divider),
                    const SizedBox(height: 12),
                    _MetaRow(
                      icon: Icons.location_on_outlined,
                      text: request.location,
                    ),
                    if (request.location.isEmpty)
                      _MetaRow(
                        icon: Icons.location_on_outlined,
                        text: request.citizen.city,
                      ),
                    const SizedBox(height: 6),
                    _MetaRow(
                      icon: Icons.calendar_month_outlined,
                      text: '${request.dateLabel} (${request.timeAgo})',
                    ),
                  ],
                ),
              ),
              if (request.attachments.isNotEmpty) ...[
                const SizedBox(height: 14),
                InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SectionLabel('پیوست‌ها'),
                      const SizedBox(height: 10),
                      for (final attachment in request.attachments)
                        _AttachmentRow(attachment: attachment),
                    ],
                  ),
                ),
              ],
              if (request.responses.isNotEmpty) ...[
                const SizedBox(height: 14),
                InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SectionLabel('پاسخ‌های قبلی'),
                      const SizedBox(height: 6),
                      for (final response in request.responses)
                        _ResponseBubble(response: response),
                    ],
                  ),
                ),
              ],
              if (request.notes.isNotEmpty) ...[
                const SizedBox(height: 14),
                InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.lock_outline_rounded,
                            size: 15,
                            color: AppColors.accent,
                          ),
                          const SizedBox(width: 6),
                          _SectionLabel('یادداشت‌های داخلی'),
                        ],
                      ),
                      const SizedBox(height: 8),
                      for (final note in request.notes)
                        _NoteBubble(note: note),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),
              _SectionLabel('چرخه رسیدگی'),
              const SizedBox(height: 8),
              GroupCard(child: _Timeline(timeline: request.timeline)),
            ],
          ),
        );
      },
    );
  }
}

class _CitizenHeader extends StatelessWidget {
  const _CitizenHeader({required this.request});

  final CitizenRequest request;

  @override
  Widget build(BuildContext context) {
    final citizen = request.citizen;
    return GroupCard(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            ParlAvatar(initials: citizen.initials, size: 54, tintIndex: 1, ring: true),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    citizen.fullName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        citizen.city,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                      ),
                      const SizedBox(width: 12),
                      Icon(
                        Icons.phone_iphone_rounded,
                        size: 13,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        citizen.phoneMasked,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => _CitizenSheet(citizen: citizen),
                  ),
                );
              },
              icon: const Icon(Icons.person_search_outlined, size: 17),
              label: const Text('پروفایل'),
            ),
          ],
        ),
      ),
    );
  }
}

/// صفحه کوچک نمای شهروند (دمو).
class _CitizenSheet extends StatelessWidget {
  const _CitizenSheet({required this.citizen});

  final Citizen citizen;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('پروفایل شهروند')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GroupCard(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  ParlAvatar(
                    initials: citizen.initials,
                    size: 76,
                    tintIndex: 1,
                    ring: true,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    citizen.fullName,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'ساکن ${citizen.city}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                  const SizedBox(height: 16),
                  if (citizen.bio.isNotEmpty)
                    Text(
                      citizen.bio,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.7,
                          ),
                    ),
                  const Divider(height: 24, color: AppColors.divider),
                  _MetaRow(
                    icon: Icons.phone_iphone_rounded,
                    text: citizen.phoneMasked.isEmpty
                        ? 'نامشخص'
                        : toPersianDigits(citizen.phoneMasked),
                  ),
                  const SizedBox(height: 10),
                  _MetaRow(
                    icon: Icons.location_city_rounded,
                    text: '${citizen.city}، خراسان جنوبی',
                  ),
                  const SizedBox(height: 10),
                  _MetaRow(
                    icon: Icons.verified_user_outlined,
                    text: 'حساب تأییدشده پارلینک',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionLabel('سابقه تعامل'),
                const SizedBox(height: 10),
                const _MetaRow(
                  icon: Icons.assignment_outlined,
                  text: '۳ درخواست ثبت‌شده',
                ),
                const SizedBox(height: 8),
                const _MetaRow(
                  icon: Icons.lightbulb_outline_rounded,
                  text: '۲ پیشنهاد مردمی',
                ),
                const SizedBox(height: 8),
                const _MetaRow(
                  icon: Icons.chat_bubble_outline_rounded,
                  text: '۶ گفتگو با دفتر',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textMuted),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
        ),
      ],
    );
  }
}

class _AttachmentRow extends StatelessWidget {
  const _AttachmentRow({required this.attachment});

  final Attachment attachment;

  @override
  Widget build(BuildContext context) {
    final icon = switch (attachment.icon) {
      1 => Icons.description_outlined,
      2 => Icons.audiotrack_rounded,
      _ => Icons.image_outlined,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => showToast(
          context,
          'پیش‌نمایش فایل در نسخه نمایشی فعال نیست.',
        ),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primaryDark),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  attachment.name,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              Text(
                attachment.sizeLabel,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResponseBubble extends StatelessWidget {
  const _ResponseBubble({required this.response});

  final ResponseEntry response;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.backgroundAccent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.reply_rounded,
                  size: 15,
                  color: AppColors.primaryDark,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    response.author,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
                Text(
                  response.dateLabel,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 10.5,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              response.text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                    height: 1.7,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteBubble extends StatelessWidget {
  const _NoteBubble({required this.note});

  final NoteEntry note;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.accent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              note.dateLabel,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: const Color(0xFF9A6A00),
                    fontWeight: FontWeight.w700,
                    fontSize: 10.5,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              note.text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                    height: 1.7,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.timeline});

  final List<TimelineEvent> timeline;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < timeline.length; i++)
          _TimelineRow(event: timeline[i], isLast: i == timeline.length - 1),
      ],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.event, required this.isLast});

  final TimelineEvent event;
  final bool isLast;

  ({IconData icon, Color color}) _style(TimelineKind kind) {
    return switch (kind) {
      TimelineKind.created => (
          icon: Icons.add_rounded,
          color: AppColors.primary,
        ),
      TimelineKind.status => (
          icon: Icons.track_changes_rounded,
          color: AppColors.secondary,
        ),
      TimelineKind.response => (
          icon: Icons.reply_rounded,
          color: AppColors.success,
        ),
      TimelineKind.note => (
          icon: Icons.sticky_note_2_outlined,
          color: AppColors.accent,
        ),
      TimelineKind.referral => (
          icon: Icons.outbound_rounded,
          color: AppColors.primaryLight,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final style = _style(event.kind);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 44,
            child: Column(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: style.color.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(style.icon, size: 15, color: style.color),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: AppColors.divider,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 20, top: 3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          event.title,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        event.dateLabel,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.textMuted,
                              fontSize: 10.5,
                            ),
                      ),
                    ],
                  ),
                  if (event.description.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      event.description,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.onRespond, required this.onMore});

  final VoidCallback onRespond;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onMore,
                customBorder: const CircleBorder(),
                child: Ink(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.background,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    Icons.more_horiz_rounded,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: SizedBox(
                height: 48,
                child: FilledButton.icon(
                  onPressed: onRespond,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: const Icon(Icons.reply_rounded, size: 18),
                  label: const Text(
                    'پاسخ دادن',
                    style: TextStyle(fontWeight: FontWeight.w700),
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
