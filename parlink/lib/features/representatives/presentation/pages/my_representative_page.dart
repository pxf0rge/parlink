import 'package:flutter/material.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/core/widgets/app_cached_image.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/auth/data/auth_session_storage.dart';
import 'package:parlink/features/auth/domain/models/auth_models.dart';
import 'package:parlink/features/contact_requests/presentation/pages/request_contact_form_page.dart';
import 'package:parlink/features/representatives/data/representatives_repository.dart';
import 'package:parlink/features/representatives/domain/district_match.dart';
import 'package:parlink/features/representatives/domain/models/representative.dart';
import 'package:parlink/features/representatives/presentation/pages/representative_profile_page.dart';

/// «نماینده حوزه من» — فقط نمایندگانی که در پارلینک اکانت فعال دارند.
class MyRepresentativePage extends StatefulWidget {
  const MyRepresentativePage({super.key});

  @override
  State<MyRepresentativePage> createState() => _MyRepresentativePageState();
}

class _MyRepresentativePageState extends State<MyRepresentativePage> {
  final _search = TextEditingController();
  final _repo = RepresentativesRepository();

  AuthUser? _user;
  List<Representative> _all = [];
  String _query = '';
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    final user = await AuthSessionStorage().readCachedUser();
    if (!mounted) return;
    setState(() => _user = user);
    await _load();
  }

  String get _provinceLabel {
    final p = _user?.province?.trim();
    if (p != null && p.isNotEmpty) return p;
    return 'استان شما';
  }

  String get _districtLabel {
    final d = _user?.electoralDistrict?.trim();
    if (d != null && d.isNotEmpty) return d;
    final city = _user?.cityName?.trim();
    if (city != null && city.isNotEmpty) return city;
    return _provinceLabel;
  }

  List<Representative> get _filtered {
    final q = _query.trim();
    if (q.isEmpty) return _all;
    return _all
        .where(
          (r) =>
              r.fullName.contains(q) ||
              (r.electoralDistrict ?? '').contains(q) ||
              (r.constituencyLabel ?? '').contains(q) ||
              (r.provinceName ?? '').contains(q),
        )
        .toList();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final province = _user?.province?.trim();
      var result = await _repo.fetchParlinkRepresentatives(
        page: 1,
        perPage: 100,
        province: (province != null && province.isNotEmpty) ? province : null,
      );
      // اگر برای استان کاربر کسی نبود، همهٔ نمایندگان حاضر در پارلینک را بیاور.
      if (result.items.isEmpty &&
          province != null &&
          province.isNotEmpty) {
        result = await _repo.fetchParlinkRepresentatives(
          page: 1,
          perPage: 100,
        );
      }
      if (!mounted) return;

      var items = result.items;
      final district = _user?.electoralDistrict?.trim();
      if (district != null && district.isNotEmpty) {
        final matched = items.where((r) {
          final ed = (r.electoralDistrict ?? '').trim();
          final cl = (r.constituencyLabel ?? '').trim();
          return ed.contains(district) ||
              district.contains(ed) ||
              cl.contains(district) ||
              district.contains(cl);
        }).toList();
        if (matched.isNotEmpty) items = matched;
      }

      setState(() {
        _all = items;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } on Object catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'بارگذاری نمایندگان ناموفق بود.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          _Header(
            province: _provinceLabel,
            district: _districtLabel,
            onBack: () => Navigator.of(context).maybePop(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
            child: _SearchField(
              controller: _search,
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                'حوزه انتخابیه: $_districtLabel',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ),
          Expanded(child: _body()),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('تلاش مجدد')),
            ],
          ),
        ),
      );
    }
    final items = _filtered;
    if (items.isEmpty) {
      return Center(
        child: Text(
          _query.trim().isEmpty
              ? 'هنوز نماینده‌ای از این حوزه در پارلینک حضور ندارد.'
              : 'نتیجه‌ای پیدا نشد.',
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      itemCount: items.length,
      separatorBuilder: (context, index) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final rep = items[index];
        final canMsg = canMessageRepresentative(
          userProvinceId: _user?.provinceId,
          userProvince: _user?.province,
          userCityId: _user?.cityId,
          userCity: _user?.cityName,
          repProvinceId: rep.provinceId,
          repProvince: rep.provinceName,
          repCityId: rep.cityId,
          repCity: rep.cityName,
        );
        return _RepCard(
          representative: rep,
          district: _districtLabel,
          province: _provinceLabel,
          onOpen: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => RepresentativeProfilePage(
                representative: rep,
                canMessage: canMsg,
              ),
            ),
          ),
          onContact: canMsg
              ? () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => RequestContactFormPage(
                        representativeName: rep.fullName,
                        representativeId: rep.parlinkUserId ?? 0,
                        district: _districtLabel,
                      ),
                    ),
                  )
              : () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      behavior: SnackBarBehavior.floating,
                      content: Text(
                        'فقط می‌توانید به نمایندگان شهر و استان خودتان پیام دهید.',
                      ),
                    ),
                  );
                },
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.province,
    required this.district,
    required this.onBack,
  });

  final String province;
  final String district;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(8, top + 6, 8, 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            AppColors.primaryLight,
            AppColors.primary,
            AppColors.primaryDark,
          ],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                onPressed: onBack,
                icon: const Icon(
                  Icons.chevron_left_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const Expanded(
                child: Text(
                  'نماینده‌ام',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'اعضای نمایندگان استان $province',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 16,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            district,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.88),
              fontWeight: FontWeight.w500,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      padding: EdgeInsets.zero,
      radius: 18,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: 'جستجو افراد',
          hintStyle: const TextStyle(color: AppColors.textMuted),
          prefixIcon: const Icon(
            ParlinkIcons.people,
            color: AppColors.primaryDark,
            size: 20,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
        ),
      ),
    );
  }
}

class _RepCard extends StatelessWidget {
  const _RepCard({
    required this.representative,
    required this.district,
    required this.province,
    required this.onOpen,
    required this.onContact,
  });

  final Representative representative;
  final String district;
  final String province;
  final VoidCallback onOpen;
  final VoidCallback onContact;

  String get _subtitle {
    final parts = <String>[
      if ((representative.electoralDistrict ?? '').trim().isNotEmpty)
        representative.electoralDistrict!.trim(),
      if ((representative.constituencyLabel ?? '').trim().isNotEmpty)
        representative.constituencyLabel!.trim(),
    ];
    if (parts.isEmpty) return 'نماینده مجلس شورای اسلامی';
    return parts.toSet().join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final photo = representative.photoUrl;
    return SurfaceCard(
      onTap: onOpen,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      radius: 22,
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      representative.fullName,
                      style: const TextStyle(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w800,
                        fontSize: 16.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.45,
                          ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'حوزه $district · $province',
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 78,
                  height: 78,
                  child: photo != null && photo.isNotEmpty
                      ? AppCachedNetworkImage(
                          imageUrl: photo,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                            color: AppColors.backgroundAccent,
                            alignment: Alignment.center,
                            child: const Icon(
                              ParlinkIcons.people,
                              color: AppColors.primary,
                              size: 36,
                            ),
                          ),
                        )
                      : Container(
                          color: AppColors.backgroundAccent,
                          alignment: Alignment.center,
                          child: const Icon(
                            ParlinkIcons.people,
                            color: AppColors.primary,
                            size: 36,
                          ),
                        ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _ActionPill(
                  label: 'مشاهده پروفایل',
                  color: AppColors.primaryDark,
                  outlined: true,
                  onTap: onOpen,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ActionPill(
                  label: 'ثبت درخواست',
                  color: AppColors.primary,
                  onTap: onContact,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.label,
    required this.color,
    required this.onTap,
    this.outlined = false,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: outlined ? Colors.transparent : color,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: outlined ? Border.all(color: color, width: 1.4) : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: outlined ? color : Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}
