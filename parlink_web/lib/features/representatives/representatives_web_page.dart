import 'package:flutter/material.dart';
import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/features/contact_requests/presentation/request_contact_form_web_page.dart';
import 'package:parlink_web/features/meetings/presentation/request_meeting_wizard_page.dart';

/// صفحه فهرست نمایندگان مجلس و شورا در نسخه وب.
class RepresentativesWebPage extends StatefulWidget {
  const RepresentativesWebPage({super.key, this.initialProvince});

  final String? initialProvince;

  @override
  State<RepresentativesWebPage> createState() => _RepresentativesWebPageState();
}

class _RepresentativesWebPageState extends State<RepresentativesWebPage> {
  final _api = ApiClient();
  final _searchController = TextEditingController();

  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _representatives = [];
  String _selectedProvince = 'همه استان‌ها';
  String _searchQuery = '';

  static const List<String> _provinces = [
    'همه استان‌ها',
    'تهران',
    'خراسان رضوی',
    'اصفهان',
    'فارس',
    'آذربایجان شرقی',
    'خوزستان',
    'مازندران',
    'گیلان',
    'کرمان',
    'قم',
    'البرز',
    'یزد',
    'مرکزی',
    'همدان',
    'قزوین',
    'سمنان',
    'کرمانشاه',
    'لرستان',
    'کردستان',
    'آذربایجان غربی',
    'اردبیل',
    'بوشهر',
    'هرمزگان',
    'سیستان و بلوچستان',
    'زنجان',
    'گلستان',
    'چهارمحال و بختیاری',
    'کهگیلویه و بویراحمد',
    'خراسان جنوبی',
    'خراسان شمالی',
    'ایلام',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialProvince != null && widget.initialProvince!.isNotEmpty) {
      _selectedProvince = widget.initialProvince!;
    }
    _loadRepresentatives();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadRepresentatives() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final queryParams = <String, String>{
        'perPage': '60',
      };
      if (_selectedProvince != 'همه استان‌ها') {
        queryParams['province'] = _selectedProvince;
      }
      if (_searchQuery.trim().isNotEmpty) {
        queryParams['q'] = _searchQuery.trim();
      }

      final qs = queryParams.entries
          .map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
          .join('&');

      final res = await _api.get('/api/representatives?$qs');
      final list = (res['representatives'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList();

      if (!mounted) return;
      setState(() {
        _representatives = list;
        _loading = false;
      });
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'خطا در دریافت لیست نمایندگان: $e';
        _loading = false;
      });
    }
  }

  void _showRepDetails(Map<String, dynamic> rep) {
    showDialog<void>(
      context: context,
      builder: (context) {
        final name = rep['fullName']?.toString() ?? 'نماینده';
        final district = rep['electoralDistrict']?.toString() ?? rep['district']?.toString() ?? '—';
        final province = rep['province']?.toString() ?? '—';
        final commission = rep['commission']?.toString() ?? rep['committee']?.toString() ?? '—';
        final avatar = rep['avatarUrl']?.toString() ?? '';
        final bio = rep['bio']?.toString() ?? 'اطلاعات بیشتری ثبت نشده است.';
        final phone = rep['officePhone']?.toString() ?? rep['phone']?.toString() ?? '—';
        final address = rep['officeAddress']?.toString() ?? 'دفتر ارتباطات مردمی حوزه انتخابیه';
        final repId = (rep['id'] as num?)?.toInt() ?? 0;

        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
          contentPadding: const EdgeInsets.symmetric(horizontal: 24),
          actionsPadding: const EdgeInsets.all(16),
          title: Row(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null,
                child: avatar.isEmpty
                    ? const Icon(Icons.person, color: AppColors.primary, size: 28)
                    : null,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'حوزه: $district ($province)',
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 520,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Divider(),
                  const SizedBox(height: 8),
                  if (commission != '—') ...[
                    _infoRow(Icons.account_balance_outlined, 'کمیسیون / حوزه تخصصی', commission),
                    const SizedBox(height: 10),
                  ],
                  _infoRow(Icons.phone_outlined, 'تلفن دفتر', phone),
                  const SizedBox(height: 10),
                  _infoRow(Icons.location_on_outlined, 'نشانی دفتر', address),
                  const SizedBox(height: 14),
                  const Text('درباره نماینده:', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 6),
                  Text(
                    bio,
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('بستن'),
            ),
            FilledButton.tonalIcon(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const RequestMeetingWizardPage(),
                  ),
                );
              },
              icon: const Icon(Icons.calendar_today_rounded, size: 18),
              label: const Text('درخواست ملاقات'),
            ),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => RequestContactFormWebPage(
                      representativeId: repId,
                      representativeName: name,
                      district: district,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.send_rounded, size: 18),
              label: const Text('ثبت درخواست ارتباط'),
            ),
          ],
        );
      },
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 8),
        Text('$label: ', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // نوار عنوان و هدر
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'نمایندگان مجلس شورای اسلامی',
                        style: textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'مشاهده اطلاعات نمایندگان، مواضع و ثبت درخواست‌های ارتباط مردمی',
                        style: textTheme.bodyMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // فیلترها و نوار جستجو
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          decoration: InputDecoration(
                            hintText: 'جستجوی نام نماینده یا حوزه انتخابیه…',
                            prefixIcon: const Icon(Icons.search_rounded),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded, size: 18),
                                    onPressed: () {
                                      _searchController.clear();
                                      _searchQuery = '';
                                      _loadRepresentatives();
                                    },
                                  )
                                : null,
                            isDense: true,
                          ),
                          onSubmitted: (val) {
                            _searchQuery = val;
                            _loadRepresentatives();
                          },
                        ),
                      ),
                      const SizedBox(width: 16),
                      SizedBox(
                        width: 180,
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedProvince,
                          decoration: const InputDecoration(
                            isDense: true,
                            prefixIcon: Icon(Icons.map_outlined, size: 20),
                          ),
                          items: _provinces.map((p) {
                            return DropdownMenuItem(
                              value: p,
                              child: Text(p, style: const TextStyle(fontSize: 13)),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _selectedProvince = val);
                              _loadRepresentatives();
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // محتوای کارت‌ها یا لودینگ
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_error!, style: const TextStyle(color: Colors.red)),
                                const SizedBox(height: 12),
                                FilledButton.icon(
                                  onPressed: _loadRepresentatives,
                                  icon: const Icon(Icons.refresh_rounded),
                                  label: const Text('تلاش مجدد'),
                                ),
                              ],
                            ),
                          )
                        : _representatives.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.person_search_outlined,
                                        size: 64, color: AppColors.textMuted),
                                    const SizedBox(height: 12),
                                    const Text('نماینده‌ای با این مشخصات یافت نشد.'),
                                  ],
                                ),
                              )
                            : GridView.builder(
                                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 360,
                                  mainAxisExtent: 220,
                                  crossAxisSpacing: 16,
                                  mainAxisSpacing: 16,
                                ),
                                itemCount: _representatives.length,
                                itemBuilder: (context, index) {
                                  final rep = _representatives[index];
                                  return _buildRepCard(rep);
                                },
                              ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRepCard(Map<String, dynamic> rep) {
    final name = rep['fullName']?.toString() ?? 'نماینده';
    final district = rep['electoralDistrict']?.toString() ?? rep['district']?.toString() ?? '—';
    final province = rep['province']?.toString() ?? '—';
    final avatar = rep['avatarUrl']?.toString() ?? '';
    final repId = (rep['id'] as num?)?.toInt() ?? 0;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                  backgroundImage: avatar.isNotEmpty ? NetworkImage(avatar) : null,
                  child: avatar.isEmpty
                      ? const Icon(Icons.person, color: AppColors.primary, size: 28)
                      : null,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$district ($province)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Spacer(),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _showRepDetails(rep),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('پروفایل', style: TextStyle(fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => RequestContactFormWebPage(
                            representativeId: repId,
                            representativeName: name,
                            district: district,
                          ),
                        ),
                      );
                    },
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('ارتباط', style: TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
