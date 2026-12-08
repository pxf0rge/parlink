import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/widgets/common.dart';
import 'package:parlink_representatives_web/core/widgets/parl_avatar.dart';
import 'package:parlink_representatives_web/domain/models/executive_agency.dart';
import 'package:parlink_representatives_web/domain/store/mock_store.dart';

/// جزئیات دستگاه اجرایی + مشخصات تماس + گفت‌وگوی پیام.
class ExecutiveAgencyDetailPage extends StatefulWidget {
  const ExecutiveAgencyDetailPage({required this.agencyId, super.key});

  final String agencyId;

  @override
  State<ExecutiveAgencyDetailPage> createState() =>
      _ExecutiveAgencyDetailPageState();
}

class _ExecutiveAgencyDetailPageState extends State<ExecutiveAgencyDetailPage> {
  final _composer = TextEditingController();
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    MockStore.instance.refreshExecutiveAgency(widget.agencyId);
  }

  @override
  void dispose() {
    _composer.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _composer.text.trim();
    if (text.isEmpty) return;
    final msg =
        await MockStore.instance.postAgencyMessage(widget.agencyId, text);
    if (!mounted) return;
    if (msg == null) {
      showToast(context, 'ارسال پیام ناموفق بود. دوباره تلاش کنید.');
      return;
    }
    _composer.clear();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    if (_scroll.hasClients) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent + 80,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  void _copy(BuildContext context, String value, String label) {
    Clipboard.setData(ClipboardData(text: value));
    showToast(context, '$label کپی شد');
  }

  @override
  Widget build(BuildContext context) {
    final store = MockStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final agency = store.executiveAgencyById(widget.agencyId);
        if (agency == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('دستگاه اجرایی')),
            body: const EmptyState(
              icon: Icons.account_balance_outlined,
              title: 'یافت نشد',
              subtitle: 'این دستگاه در فهرست نیست.',
            ),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            foregroundColor: AppColors.textPrimary,
            title: Text(agency.shortName.isEmpty ? agency.name : agency.shortName),
          ),
          body: Column(
            children: [
              Expanded(
                child: ListView(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  children: [
                    _Header(agency: agency),
                    const SizedBox(height: 14),
                    _ContactBlock(
                      agency: agency,
                      onCopy: (value, label) => _copy(context, value, label),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'پیام‌ها',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 8),
                    if (agency.messages.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          'هنوز پیامی ثبت نشده. پیام خود را برای این دستگاه بنویسید.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                        ),
                      )
                    else
                      for (final m in agency.messages) ...[
                        _MessageBubble(message: m),
                        const SizedBox(height: 8),
                      ],
                  ],
                ),
              ),
              _Composer(
                controller: _composer,
                onSend: _send,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.agency});

  final ExecutiveAgency agency;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ParlAvatar(
            initials: agency.initials,
            size: 52,
            tintIndex: agency.id.hashCode,
            ring: true,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  agency.name,
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    agency.categoryLabel,
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (agency.description.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    agency.description,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactBlock extends StatelessWidget {
  const _ContactBlock({
    required this.agency,
    required this.onCopy,
  });

  final ExecutiveAgency agency;
  final void Function(String value, String label) onCopy;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'اطلاعات تماس',
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          if (agency.contactPerson.isNotEmpty)
            _ContactRow(
              icon: Icons.person_outline_rounded,
              label: 'مخاطب',
              value: agency.contactPerson,
              onTap: () => onCopy(agency.contactPerson, 'مخاطب'),
            ),
          if (agency.phone.isNotEmpty)
            _ContactRow(
              icon: Icons.phone_outlined,
              label: 'تلفن',
              value: agency.phone,
              onTap: () => onCopy(agency.phone, 'تلفن'),
            ),
          if (agency.email.isNotEmpty)
            _ContactRow(
              icon: Icons.mail_outline_rounded,
              label: 'ایمیل',
              value: agency.email,
              onTap: () => onCopy(agency.email, 'ایمیل'),
            ),
          if (agency.website.isNotEmpty)
            _ContactRow(
              icon: Icons.language_rounded,
              label: 'وب‌سایت',
              value: agency.website,
              onTap: () => onCopy(agency.website, 'وب‌سایت'),
            ),
          if (agency.address.isNotEmpty)
            _ContactRow(
              icon: Icons.location_on_outlined,
              label: 'آدرس',
              value: agency.address,
              onTap: () => onCopy(agency.address, 'آدرس'),
            ),
        ],
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.primaryDark),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.copy_rounded,
              size: 18,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final AgencyChatMessage message;

  @override
  Widget build(BuildContext context) {
    final mine = message.fromMe;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
        decoration: BoxDecoration(
          color: mine
              ? AppColors.primary.withValues(alpha: 0.12)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: mine
                ? AppColors.primary.withValues(alpha: 0.25)
                : AppColors.border,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.body,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    height: 1.4,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              message.createdAtLabel,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.textSecondary,
                    fontSize: 10.5,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({required this.controller, required this.onSend});

  final TextEditingController controller;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                decoration: InputDecoration(
                  hintText: 'پیام برای این دستگاه…',
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: AppColors.primary,
              shape: const CircleBorder(),
              child: IconButton(
                onPressed: onSend,
                icon: const Icon(Icons.send_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
