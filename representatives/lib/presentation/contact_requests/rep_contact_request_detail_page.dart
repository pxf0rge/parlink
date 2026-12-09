import 'package:flutter/material.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/widgets/common.dart';
import 'package:parlink_representatives/core/widgets/parl_avatar.dart';
import 'package:parlink_representatives/core/widgets/status_chip.dart';
import 'package:parlink_representatives/domain/models/rep_contact_request.dart';
import 'package:parlink_representatives/domain/store/mock_store.dart';
import 'package:parlink_representatives/presentation/contact_requests/contact_chips.dart';

/// جزئیات درخواست ارتباط + اقدام‌های دفتر نماینده (محلی).
class RepContactRequestDetailPage extends StatelessWidget {
  const RepContactRequestDetailPage({required this.requestId, super.key});

  final String requestId;

  Future<void> _accept(BuildContext context, RepContactRequest request) async {
    MockStore.instance.updateContactRequest(
      request.id,
      status: ContactActionStatus.accepted,
      note: 'درخواست پذیرفته شد؛ برای هماهنگی زمان با شهروند تماس گرفته می‌شود.',
    );
    showToast(context, 'درخواست پذیرفته شد.');
  }

  Future<void> _reject(BuildContext context, RepContactRequest request) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => const _ContactRejectDialog(),
    );
    if (reason == null || reason.trim().isEmpty || !context.mounted) return;
    await MockStore.instance.updateContactRequest(
      request.id,
      status: ContactActionStatus.rejected,
      note: 'رد درخواست: ${reason.trim()}',
    );
    if (!context.mounted) return;
    showToast(context, 'درخواست با ذکر دلیل رد شد.');
  }

  Future<void> _askMoreInfo(
    BuildContext context,
    RepContactRequest request,
  ) async {
    final question = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => const _ContactAskInfoSheet(),
    );
    if (question == null || question.trim().isEmpty || !context.mounted) return;
    await MockStore.instance.updateContactRequest(
      request.id,
      status: ContactActionStatus.needsInfo,
      note: 'درخواست اطلاعات بیشتر: ${question.trim()}',
    );
    if (!context.mounted) return;
    showToast(context, 'پرسش شما برای شهروند ارسال شد.');
  }

  Future<void> _scheduleTime(
    BuildContext context,
    RepContactRequest request,
  ) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => _ContactScheduleSheet(
        initialValue: request.scheduledTimeLabel ?? '',
      ),
    );
    if (selected == null || selected.trim().isEmpty || !context.mounted) return;
    await MockStore.instance.updateContactRequest(
      request.id,
      status: ContactActionStatus.scheduled,
      scheduledTimeLabel: selected.trim(),
      note: 'زمان ارتباط تعیین و به شهروند اعلام شد: ${selected.trim()}',
    );
    if (!context.mounted) return;
    showToast(context, 'زمان ارتباط برای شهروند ارسال شد.');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: MockStore.instance,
      builder: (context, _) {
        final request = MockStore.instance.contactRequestById(requestId);
        if (request == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('درخواست ارتباط')),
            body: const EmptyState(
              icon: Icons.contact_phone_outlined,
              title: 'درخواست یافت نشد',
              subtitle: 'این درخواست در داده‌های نمایشی وجود ندارد.',
            ),
          );
        }

        final textTheme = Theme.of(context).textTheme;
        final priorityColors = contactPriorityColors(request.priority);
        final statusColors = contactStatusColors(request.status);
        final open = request.status.isOpen;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            foregroundColor: AppColors.textPrimary,
            title: Text(request.trackingNumber),
          ),
          bottomNavigationBar: open
              ? SafeArea(
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      border: const Border(
                        top: BorderSide(color: AppColors.border),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.04),
                          blurRadius: 12,
                          offset: const Offset(0, -4),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: SizedBox(
                                height: 46,
                                child: FilledButton.icon(
                                  onPressed: () => _accept(context, request),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.check_circle_outline_rounded,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    'پذیرش درخواست',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: SizedBox(
                                height: 46,
                                child: FilledButton.tonalIcon(
                                  onPressed: () =>
                                      _scheduleTime(context, request),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFF0F766E)
                                        .withValues(alpha: 0.12),
                                    foregroundColor: const Color(0xFF0F766E),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.event_available_rounded,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    'تعیین زمان',
                                    style:
                                        TextStyle(fontWeight: FontWeight.w800),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: SizedBox(
                                height: 42,
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      _askMoreInfo(context, request),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: const Color(0xFF1B6FC2),
                                    side: const BorderSide(
                                      color: Color(0xFF1B6FC2),
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.question_answer_outlined,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'پرسش / اطلاعات بیشتر',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: SizedBox(
                                height: 42,
                                child: OutlinedButton.icon(
                                  onPressed: () => _reject(context, request),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.error,
                                    side: const BorderSide(
                                      color: AppColors.error,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.cancel_outlined,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'رد با دلیل',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )
              : null,
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              GroupCard(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      ParlAvatar(
                        initials: request.citizen.initials,
                        size: 50,
                        tintIndex: 2,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              request.citizen.fullName,
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'ساکن ${request.citizen.city} · ثبت ${request.dateLabel}',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusChip(
                        label: request.priority.label,
                        colors: priorityColors,
                        icon: request.priority == ContactPriority.urgent
                            ? Icons.priority_high_rounded
                            : null,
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
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            request.subject,
                            style: textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        StatusChip(
                          label: request.status.label,
                          colors: statusColors,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      request.description,
                      style: textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.8,
                      ),
                    ),
                    if (request.citizen.phoneMasked.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(
                            Icons.phone_outlined,
                            size: 15,
                            color: AppColors.textMuted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            request.citizen.phoneMasked,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (request.scheduledTimeLabel != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE9F6EE),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF2E7D4F).withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFF2E7D4F)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(
                          Icons.event_available_rounded,
                          color: Color(0xFF2E7D4F),
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'زمان ارتباط: ${request.scheduledTimeLabel}',
                          style: textTheme.bodyMedium?.copyWith(
                            color: const Color(0xFF2E7D4F),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'اقدام‌های دفتر',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (request.notes.isEmpty)
                      Text(
                        'هنوز اقدامی روی این درخواست ثبت نشده است.',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      )
                    else
                      for (var i = 0; i < request.notes.length; i++)
                        _NoteRow(
                          note: request.notes[i],
                          isLast: i == request.notes.length - 1,
                        ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NoteRow extends StatelessWidget {
  const _NoteRow({required this.note, required this.isLast});

  final String note;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isLast ? AppColors.primary : AppColors.divider,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              note,
              style: textTheme.bodySmall?.copyWith(
                color: isLast ? AppColors.textPrimary : AppColors.textSecondary,
                fontWeight: isLast ? FontWeight.w600 : FontWeight.w400,
                height: 1.6,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ContactRejectDialog extends StatefulWidget {
  const _ContactRejectDialog();

  @override
  State<_ContactRejectDialog> createState() => _ContactRejectDialogState();
}

class _ContactRejectDialogState extends State<_ContactRejectDialog> {
  final _controller = TextEditingController();
  bool _showError = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('رد درخواست ارتباط'),
      content: TextField(
        controller: _controller,
        maxLines: 3,
        autofocus: true,
        onChanged: (_) {
          if (_showError) setState(() => _showError = false);
        },
        decoration: InputDecoration(
          hintText: 'دلیل رد درخواست را برای شهروند بنویسید…',
          errorText: _showError ? 'نوشتن دلیل رد الزامی است' : null,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('انصراف'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          onPressed: () {
            final text = _controller.text.trim();
            if (text.isEmpty) {
              setState(() => _showError = true);
              return;
            }
            Navigator.pop(context, text);
          },
          child: const Text('ثبت رد درخواست'),
        ),
      ],
    );
  }
}

class _ContactAskInfoSheet extends StatefulWidget {
  const _ContactAskInfoSheet();

  @override
  State<_ContactAskInfoSheet> createState() => _ContactAskInfoSheetState();
}

class _ContactAskInfoSheetState extends State<_ContactAskInfoSheet> {
  final _controller = TextEditingController();
  bool _showError = false;

  static const _quickPrompts = <String>[
    'لطفاً شماره پرونده یا کد ملی را ارسال کنید.',
    'لطفاً مدارک و مستندات تکمیلی را پیوست نمایید.',
    'لطفاً درباره جزئیات موضوع و زمان وقوع توضیح بیشتری بدهید.',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'درخواست اطلاعات بیشتر از شهروند',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            'پرسش یا موردی که نیاز دارید شهروند تکمیل کند را بنویسید:',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _quickPrompts.map((p) {
              return ActionChip(
                label: Text(p, style: const TextStyle(fontSize: 12)),
                backgroundColor: AppColors.backgroundAccent,
                side: const BorderSide(color: AppColors.border),
                onPressed: () {
                  _controller.text = p;
                  _controller.selection = TextSelection.fromPosition(
                    TextPosition(offset: p.length),
                  );
                  if (_showError) setState(() => _showError = false);
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            maxLines: 3,
            autofocus: true,
            onChanged: (_) {
              if (_showError) setState(() => _showError = false);
            },
            decoration: InputDecoration(
              labelText: 'متن پرسش یا اطلاعات مورد نیاز',
              hintText: 'مثلاً: لطفاً نام اداره مربوطه و شماره پیگیری نامه را بفرستید…',
              errorText: _showError ? 'لطفاً متن پرسش را وارد کنید' : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('انصراف'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: () {
                    final text = _controller.text.trim();
                    if (text.isEmpty) {
                      setState(() => _showError = true);
                      return;
                    }
                    Navigator.pop(context, text);
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    backgroundColor: const Color(0xFF1B6FC2),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'ارسال پرسش به شهروند',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ContactScheduleSheet extends StatefulWidget {
  const _ContactScheduleSheet({required this.initialValue});

  final String initialValue;

  @override
  State<_ContactScheduleSheet> createState() => _ContactScheduleSheetState();
}

class _ContactScheduleSheetState extends State<_ContactScheduleSheet> {
  late final TextEditingController _controller;

  static const _presets = <String>[
    'فردا ساعت ۱۰:۰۰ — دفتر ملاقات‌های مردمی',
    'چهارشنبه ساعت ۱۶:۰۰ — دفتر حوزه انتخابیه',
    'شنبه آینده ساعت ۱۱:۰۰ — تماس تلفنی',
  ];

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.divider,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'تعیین زمان ارتباط یا ملاقات',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _presets.map((p) {
              return ActionChip(
                label: Text(p, style: const TextStyle(fontSize: 12)),
                backgroundColor: AppColors.backgroundAccent,
                side: const BorderSide(color: AppColors.border),
                onPressed: () {
                  _controller.text = p;
                  _controller.selection = TextSelection.fromPosition(
                    TextPosition(offset: p.length),
                  );
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'زمان و محل ارتباط',
              hintText: 'مثلاً: سه‌شنبه ساعت ۱۰:۳۰ — دفتر تهران',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('انصراف'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: () {
                    final text = _controller.text.trim();
                    if (text.isEmpty) return;
                    Navigator.pop(context, text);
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    backgroundColor: const Color(0xFF0F766E),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'ثبت زمان ارتباط',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
