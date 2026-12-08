import 'package:flutter/material.dart';
import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/core/utils.dart';
import 'package:parlink_web/features/support/loan_check_page.dart';
import 'package:parlink_web/features/support/support_models.dart';

/// «مسکن و حمایت» — فهرست مسکن‌ها با فیلتر استان/شهر و درخواست اسکان با
/// تعداد نفرات، منابع مالی، پیگیری درخواست‌ها و بررسی وام.
class SupportHubPage extends StatefulWidget {
  const SupportHubPage({super.key});

  @override
  State<SupportHubPage> createState() => _SupportHubPageState();
}

class _SupportHubPageState extends State<SupportHubPage> {
  List<SupportResource> _resources = [];
  List<SupportTicket> _tickets = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final resources = await _fetchAllResources();
      final tickets = await ApiClient().get('/api/support/requests');
      if (!mounted) return;
      setState(() {
        _resources = resources;
        _tickets = (tickets['requests'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(SupportTicket.fromJson)
            .toList();
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _error = 'بارگذاری ناموفق بود.';
        _loading = false;
      });
    }
  }

  Future<List<SupportResource>> _fetchAllResources() async {
    final accommodation = await ApiClient()
        .get('/api/support/resources?category=accommodation');
    final financial = await ApiClient().get('/api/support/resources?category=financial');
    return [
      ...(accommodation['resources'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(SupportResource.fromJson),
      ...(financial['resources'] as List<dynamic>? ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(SupportResource.fromJson),
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: const Text('تلاش مجدد')),
          ],
        ),
      );
    }

    final accommodations =
        _resources.where((r) => r.isAccommodation).toList();
    final financials = _resources.where((r) => !r.isAccommodation).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        _SectionIntro(
          icon: Icons.night_shelter_rounded,
          title: 'مسکن و اسکان',
          subtitle:
              'مسکن‌های معرفی‌شده و اسکان‌گاه‌ها — با فیلتر استان و شهر، درخواست اسکان با تعداد نفرات، و کاهش ظرفیت پس از تأیید.',
        ),
        const SizedBox(height: 12),
        _ResourcesSection(
          resources: accommodations,
          title: 'مسکن‌ها و اسکان‌گاه‌ها (${toPersianNumber(accommodations.length)})',
          onRequested: () async {
            final tickets = await ApiClient().get('/api/support/requests');
            if (!mounted) return;
            setState(() {
              _tickets = (tickets['requests'] as List<dynamic>? ?? const [])
                  .whereType<Map<String, dynamic>>()
                  .map(SupportTicket.fromJson)
                  .toList();
            });
          },
        ),
        const SizedBox(height: 22),
        _SectionIntro(
          icon: Icons.account_balance_rounded,
          title: 'وام و مسائل مالی',
          subtitle: 'منابع مالی معرفی‌شده و برنامه‌های وام منطبق با وضعیت شما.',
        ),
        const SizedBox(height: 12),
        _ResourcesSection(
          resources: financials,
          title: 'منابع مالی (${toPersianNumber(financials.length)})',
          onRequested: () async {
            final tickets = await ApiClient().get('/api/support/requests');
            if (!mounted) return;
            setState(() {
              _tickets = (tickets['requests'] as List<dynamic>? ?? const [])
                  .whereType<Map<String, dynamic>>()
                  .map(SupportTicket.fromJson)
                  .toList();
            });
          },
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const LoanCheckPage()),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.speed_rounded,
                            color: AppColors.primary,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'بررسی اعتباری و تطبیق وام',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'ببینید به کدام برنامه‌های وام تعلق می‌گیرید.',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(color: AppColors.textSecondary),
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
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        _MyRequestsSection(tickets: _tickets),
        const SizedBox(height: 8),
        Center(
          child: TextButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('تازه‌سازی'),
          ),
        ),
      ],
    );
  }
}

class _SectionIntro extends StatelessWidget {
  const _SectionIntro({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: AppColors.primary, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.6,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// فهرست منابع یک دسته + جزئیات و درخواست.
class _ResourcesSection extends StatelessWidget {
  const _ResourcesSection({
    required this.resources,
    required this.title,
    required this.onRequested,
  });

  final List<SupportResource> resources;
  final String title;
  final VoidCallback onRequested;

  @override
  Widget build(BuildContext context) {
    if (resources.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'موردی ثبت نشده است.',
          style: TextStyle(color: AppColors.textMuted),
        ),
      );
    }
    if (resources.every((r) => r.isAccommodation)) {
      // مسکن‌ها: کارت + جزئیات با فیلتر استان/شهر.
      return _AccommodationList(resources: resources, onRequested: onRequested);
    }
    return Column(
      children: [
        for (final r in resources)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ResourceTile(resource: r, onRequested: onRequested),
          ),
      ],
    );
  }
}

class _AccommodationList extends StatefulWidget {
  const _AccommodationList({required this.resources, required this.onRequested});

  final List<SupportResource> resources;
  final VoidCallback onRequested;

  @override
  State<_AccommodationList> createState() => _AccommodationListState();
}

class _AccommodationListState extends State<_AccommodationList> {
  String? _province;
  String? _city;

  List<SupportResource> get _filtered => widget.resources.where((r) {
        if (_province != null && r.province != _province) return false;
        if (_city != null && r.city != _city) return false;
        return true;
      }).toList();

  @override
  Widget build(BuildContext context) {
    final provinces = <String>{for (final r in widget.resources) r.province}.toList()..sort();
    final cities = <String>{
      for (final r in widget.resources)
        if (_province == null || r.province == _province)
          if (r.city.isNotEmpty) r.city,
    }.toList()
      ..sort();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'فیلتر استان و شهر',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.textMuted,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _province,
                        hint: const Text('استان'),
                        items: [
                          for (final p in provinces)
                            DropdownMenuItem(value: p, child: Text(p)),
                        ],
                        onChanged: (p) => setState(() {
                          _province = p;
                          _city = null;
                        }),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _city,
                        hint: const Text('شهر'),
                        items: [
                          for (final c in cities)
                            DropdownMenuItem(value: c, child: Text(c)),
                        ],
                        onChanged: (c) => setState(() => _city = c),
                      ),
                    ),
                    if (_province != null || _city != null)
                      IconButton(
                        tooltip: 'حذف فیلتر',
                        onPressed: () => setState(() {
                          _province = null;
                          _city = null;
                        }),
                        icon: const Icon(Icons.close_rounded),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (_filtered.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'برای این استان/شهر مسکنی پیدا نشد.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
        for (final r in _filtered)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ResourceTile(resource: r, onRequested: widget.onRequested),
          ),
      ],
    );
  }
}

class _ResourceTile extends StatelessWidget {
  const _ResourceTile({required this.resource, required this.onRequested});

  final SupportResource resource;
  final VoidCallback onRequested;

  @override
  Widget build(BuildContext context) {
    final teal = const Color(0xFF0F766E);
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () async {
          await showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            builder: (_) => _ResourceDetailSheet(
              resource: resource,
              onRequested: onRequested,
            ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: teal.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      resource.isAccommodation
                          ? Icons.night_shelter_rounded
                          : Icons.account_balance_rounded,
                      color: teal,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          resource.title,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${resource.subcategory} · ${resource.locationLabel}',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: AppColors.textMuted,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (resource.isAccommodation)
                    _Chip(
                      icon: Icons.groups_outlined,
                      label: resource.capacitySummary,
                      color: teal,
                    ),
                  if (resource.costLabel.isNotEmpty)
                    _Chip(
                      icon: Icons.payments_outlined,
                      label: resource.costLabel,
                      color: const Color(0xFF2E7D4F),
                    ),
                  if (resource.phone.isNotEmpty)
                    _Chip(
                      icon: Icons.call_outlined,
                      label: resource.phone,
                      color: AppColors.secondary,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.icon, required this.label, required this.color});

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
          ),
        ],
      ),
    );
  }
}

class _ResourceDetailSheet extends StatefulWidget {
  const _ResourceDetailSheet({required this.resource, required this.onRequested});

  final SupportResource resource;
  final VoidCallback onRequested;

  @override
  State<_ResourceDetailSheet> createState() => _ResourceDetailSheetState();
}

class _ResourceDetailSheetState extends State<_ResourceDetailSheet> {
  int _peopleCount = 1;
  bool _submitting = false;

  bool get _canRequest =>
      widget.resource.capacity == null || _peopleCount <= widget.resource.capacity!;

  Future<void> _submit() async {
    if (!_canRequest || _submitting) return;
    setState(() => _submitting = true);
    try {
      final data = await ApiClient().post(
        '/api/support/requests',
        body: {
          'category': widget.resource.category,
          'resourceId': widget.resource.id,
          if (widget.resource.isAccommodation) 'peopleCount': _peopleCount,
          'formData': {
            if (widget.resource.isAccommodation) 'نفرات': toPersianNumber(_peopleCount),
            'منبع': 'درخواست از نسخه وب',
          },
        },
      );
      final ticket = SupportTicket.fromJson(
        data['request'] as Map<String, dynamic>? ?? const {},
      );
      if (!mounted) return;
      Navigator.of(context).pop();
      widget.onRequested();
      _showSuccess(ticket);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
    } on Object {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ثبت درخواست ناموفق بود.')),
      );
    }
  }

  void _showSuccess(SupportTicket ticket) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('درخواست ثبت شد'),
        content: Text(
          'درخواست ${widget.resource.isAccommodation ? 'اسکان برای ${toPersianNumber(_peopleCount)} نفر' : 'حمایتی'} '
          'با کد رهگیری «${ticket.trackingCode}» ثبت شد و به دفتر نماینده ارسال گردید. '
          'پس از تأیید، به همان تعداد از ظرفیت خالی کم می‌شود.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('باشه'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final r = widget.resource;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              r.title,
              style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              r.locationLabel,
              style: textTheme.labelMedium?.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: 14),
            _infoRow(Icons.info_outline_rounded, r.description),
            if (r.address.isNotEmpty) _infoRow(Icons.location_on_outlined, 'آدرس: ${r.address}'),
            if (r.phone.isNotEmpty) _infoRow(Icons.call_outlined, 'تلفن: ${r.phone}'),
            if (r.costLabel.isNotEmpty) _infoRow(Icons.payments_outlined, 'هزینه: ${r.costLabel}'),
            _infoRow(Icons.groups_outlined, r.capacitySummary),
            if (r.eligibility.isNotEmpty)
              _infoRow(Icons.check_circle_outline_rounded, 'شرایط: ${r.eligibility}'),
            if (r.isAccommodation) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  const Icon(Icons.groups_outlined, size: 18, color: AppColors.textMuted),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'تعداد نفرات اسکان',
                      style: textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: _peopleCount > 1
                        ? () => setState(() => _peopleCount--)
                        : null,
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                    color: AppColors.primaryDark,
                  ),
                  Text(
                    toPersianNumber(_peopleCount),
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  IconButton(
                    onPressed: r.capacity == null || _peopleCount < r.capacity!
                        ? () => setState(() => _peopleCount++)
                        : null,
                    icon: const Icon(Icons.add_circle_outline_rounded),
                    color: AppColors.primaryDark,
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _canRequest && !_submitting ? _submit : null,
                child: _submitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(r.isAccommodation ? 'درخواست اسکان' : 'درخواست خودکار'),
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: Text(
                _canRequest
                    ? 'درخواست با کد رهگیری ثبت و در دفتر نماینده پیگیری می‌شود.'
                    : 'ظرفیت خالی برای ${toPersianNumber(_peopleCount)} نفر کافی نیست.',
                style: textTheme.labelSmall?.copyWith(
                  color: _canRequest ? AppColors.textMuted : AppColors.moduleRose,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.textMuted),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.6,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MyRequestsSection extends StatelessWidget {
  const _MyRequestsSection({required this.tickets});

  final List<SupportTicket> tickets;

  @override
  Widget build(BuildContext context) {
    final sorted = List<SupportTicket>.of(tickets)..sort((a, b) => b.id.compareTo(a.id));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'پیگیری‌های من (${toPersianNumber(sorted.length)})',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
        ),
        const SizedBox(height: 10),
        if (sorted.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'هنوز درخواستی ثبت نکرده‌اید.',
              style: TextStyle(color: AppColors.textMuted),
            ),
          ),
        for (final t in sorted)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: (t.category == 'accommodation'
                              ? const Color(0xFF0F766E)
                              : const Color(0xFF9A6A00))
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      t.category == 'accommodation'
                          ? Icons.night_shelter_rounded
                          : Icons.account_balance_rounded,
                      color: t.category == 'accommodation'
                          ? const Color(0xFF0F766E)
                          : const Color(0xFF9A6A00),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.resourceTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'کد ${t.trackingCode}'
                          '${t.category == 'accommodation' ? ' · ${toPersianNumber(t.peopleCount)} نفر' : ''}'
                          ' · ${t.createdAtLabel}',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: AppColors.textMuted,
                              ),
                        ),
                        if (t.adminNote.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            'ادمین: ${t.adminNote}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                          ),
                        ],
                        if (t.repNote.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            'نماینده: ${t.repNote}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppColors.textSecondary,
                                  height: 1.5,
                                ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _statusColor(t.status).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      t.statusLabel,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: _statusColor(t.status),
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Color _statusColor(String status) => switch (status) {
        'approved' || 'completed' => const Color(0xFF2E7D4F),
        'rejected' => AppColors.moduleRose,
        'under_review' => const Color(0xFF9A6A00),
        _ => AppColors.primary,
      };
}