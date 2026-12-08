import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/app_cached_image.dart';
import 'package:parlink/core/widgets/parlink_app_bar.dart';
import 'package:parlink/core/widgets/verified_seal.dart';
import 'package:parlink/features/city_council/data/city_council_repository.dart';
import 'package:parlink/features/city_council/domain/council_models.dart';
import 'package:parlink/features/city_council/presentation/pages/council_member_detail_page.dart';

/// فهرست اعضای شورای اسلامی شهر متصل به API
class CouncilMembersPage extends StatefulWidget {
  const CouncilMembersPage({this.cityId, super.key});

  final int? cityId;

  @override
  State<CouncilMembersPage> createState() => _CouncilMembersPageState();
}

class _CouncilMembersPageState extends State<CouncilMembersPage> {
  final _repo = CityCouncilRepository();
  final _searchController = TextEditingController();

  bool _loading = true;
  List<CouncilMemberItem> _members = [];
  String _selectedCommission = 'همه';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _fetchMembers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchMembers() async {
    setState(() => _loading = true);
    try {
      final list = await _repo.fetchMembers(
        cityId: widget.cityId,
        commission: _selectedCommission != 'همه' ? _selectedCommission : null,
        q: _searchQuery.isNotEmpty ? _searchQuery : null,
      );
      if (mounted) {
        setState(() {
          _members = list;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  List<String> get _commissions {
    final set = <String>{'همه'};
    for (final m in _members) {
      if (m.commission.isNotEmpty) set.add(m.commission);
    }
    return set.toList();
  }

  List<CouncilMemberItem> get _filteredMembers {
    var list = _members;
    if (_selectedCommission != 'همه') {
      list = list.where((m) => m.commission == _selectedCommission).toList();
    }
    final q = _searchQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list
          .where(
            (m) =>
                m.fullName.toLowerCase().contains(q) ||
                m.district.toLowerCase().contains(q) ||
                m.role.toLowerCase().contains(q) ||
                m.commission.toLowerCase().contains(q),
          )
          .toList();
    }
    return list;
  }

  void _selectOffice(CouncilMemberItem member) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('دفتر ${member.fullName} به عنوان دفتر منتخب شورای شما تنظیم شد.'),
        backgroundColor: const Color(0xFF00A898),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        action: SnackBarAction(
          label: 'بازگردانی',
          textColor: Colors.white,
          onPressed: () {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Text('انتخاب دفتر لغو شد.'),
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = _filteredMembers;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: parlinkAppBar(
          context,
          title: 'اعضای شورای اسلامی شهر',
        ),
        body: Column(
          children: [
            // Search field
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _searchController,
                onChanged: (v) {
                  setState(() => _searchQuery = v);
                },
                decoration: InputDecoration(
                  hintText: 'جستجو نام عضو، منطقه یا کمیسیون…',
                  prefixIcon: const Icon(Icons.search_rounded, color: AppColors.textSecondary),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
            ),

            // Commission horizontal filters
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                children: _commissions.map((c) {
                  final isSelected = _selectedCommission == c;
                  return Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: FilterChip(
                      selected: isSelected,
                      label: Text(c),
                      labelStyle: TextStyle(
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        color: isSelected ? Colors.white : AppColors.textPrimary,
                      ),
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.surface,
                      showCheckmark: false,
                      side: BorderSide(
                        color: isSelected ? AppColors.primary : AppColors.border,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      onSelected: (val) {
                        setState(() {
                          _selectedCommission = c;
                        });
                        _fetchMembers();
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 8),

            // Members count badge
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                children: [
                  Text(
                    '${PersianDigits.toPersian(items.length)} عضو شورا',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            // List of members
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : items.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.asset(
                                'assets/images/representatives/icon_three_people.png',
                                width: 90,
                                height: 90,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.people_outline_rounded,
                                  size: 48,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                'عضوی با این مشخصات یافت نشد.',
                                style: TextStyle(color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _fetchMembers,
                          color: AppColors.primary,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                            itemCount: items.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final m = items[index];
                              return _buildMemberCard(m);
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMemberCard(CouncilMemberItem m) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Avatar circle / photo
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFDCF5ED),
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: ClipOval(
                  child: (m.fullPhotoUrl != null && m.fullPhotoUrl!.isNotEmpty)
                      ? AppCachedNetworkImage(
                          imageUrl: m.fullPhotoUrl!,
                          fit: BoxFit.cover,
                          placeholder: Center(
                            child: Text(
                              m.initials,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F5B44),
                              ),
                            ),
                          ),
                          errorWidget: Center(
                            child: Text(
                              m.initials,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F5B44),
                              ),
                            ),
                          ),
                        )
                      : Center(
                          child: Text(
                            m.initials,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F5B44),
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            m.fullName,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F2925),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const VerifiedSeal(size: 15),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            m.role,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined, size: 14, color: AppColors.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          m.district,
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Commission pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.account_tree_outlined, size: 14, color: AppColors.primary),
                const SizedBox(width: 6),
                Text(
                  m.commission,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Buttons: دیدن صفحه / انتخاب عضو
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => CouncilMemberDetailPage(member: m),
                      ),
                    );
                  },
                  child: const Text(
                    'دیدن صفحه',
                    style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onPressed: () => _selectOffice(m),
                  child: const Text('انتخاب عضو'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
