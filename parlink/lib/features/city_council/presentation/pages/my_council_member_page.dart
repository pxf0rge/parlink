import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/glass_widgets.dart';
import 'package:parlink/features/city_council/data/city_council_repository.dart';
import 'package:parlink/features/city_council/domain/council_models.dart';
import 'package:parlink/features/city_council/presentation/pages/council_member_detail_page.dart';
import 'package:parlink/features/city_council/presentation/pages/council_members_page.dart';
import 'package:parlink/features/contact_requests/presentation/pages/request_contact_form_page.dart';

/// «عضو شورای من» متصل به API واقعی با امکان انتخاب و ارتباط
class MyCouncilMemberPage extends StatefulWidget {
  const MyCouncilMemberPage({this.cityId, super.key});

  final int? cityId;

  @override
  State<MyCouncilMemberPage> createState() => _MyCouncilMemberPageState();
}

class _MyCouncilMemberPageState extends State<MyCouncilMemberPage> {
  final _repo = CityCouncilRepository();
  CouncilMemberItem? _member;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final m = await _repo.fetchMyMember();
    if (mounted) {
      setState(() {
        _member = m;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = _member;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: parlinkAppBar(
          context,
          title: 'عضو شورای من',
          actions: [
            IconButton(
              icon: const Icon(Icons.people_outline_rounded),
              tooltip: 'تمام اعضای شورا',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => CouncilMembersPage(cityId: widget.cityId)),
                ).then((_) => _load());
              },
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
            : m == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.location_city_outlined, size: 64, color: AppColors.primary),
                          const SizedBox(height: 16),
                          const Text(
                            'عضو شورای اسلامی برای شهر شما یافت نشد.',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'می‌توانید تمام اعضای فعال شورای شهر را مرور کنید و عضو مورد نظرتان را انتخاب نمایید.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                          ),
                          const SizedBox(height: 20),
                          FilledButton.icon(
                            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const CouncilMembersPage()),
                              ).then((_) => _load());
                            },
                            icon: const Icon(Icons.list_alt_rounded),
                            label: const Text('مشاهده اعضای شورا'),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                    children: [
                      // Representative office card
                      SurfaceCard(
                        padding: const EdgeInsets.all(20),
                        radius: 20,
                        child: Column(
                          children: [
                            // Big Avatar
                            Container(
                              width: 84,
                              height: 84,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: const LinearGradient(
                                  colors: [Color(0xFF00A898), Color(0xFF4DC9BB)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                border: Border.all(color: Colors.white, width: 3),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(alpha: 0.25),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                m.initials,
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              m.fullName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 20,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                m.role,
                                style: const TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            _buildInfoRow('حوزه و منطقه', m.district),
                            const Divider(height: 16),
                            _buildInfoRow('کمیسیون تخصصی', m.commission),
                            if (m.phoneHint != null && m.phoneHint!.isNotEmpty) ...[
                              const Divider(height: 16),
                              _buildInfoRow('شماره دفتر', PersianDigits.toPersian(m.phoneHint!)),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Actions
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => CouncilMemberDetailPage(member: m),
                              ),
                            );
                          },
                          icon: const Icon(Icons.person_outline, size: 20),
                          label: const Text('مشاهده کامل صفحه و سوابق عضو'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => RequestContactFormPage(
                                  representativeId: m.id,
                                  representativeName: m.fullName,
                                  district: m.district,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.chat_bubble_outline, size: 18, color: AppColors.primary),
                          label: const Text(
                            'مکاتبه و ارسال درخواست به دفتر',
                            style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.primary),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        height: 44,
                        child: TextButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const CouncilMembersPage()),
                            ).then((_) => _load());
                          },
                          icon: const Icon(Icons.swap_horiz_rounded, size: 20, color: AppColors.textSecondary),
                          label: const Text(
                            'تغییر عضو یا دفتر منتخب شورا',
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        const Spacer(),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }
}
