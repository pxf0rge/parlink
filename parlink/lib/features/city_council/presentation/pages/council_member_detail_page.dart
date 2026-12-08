import 'package:flutter/material.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/app_cached_image.dart';
import 'package:parlink/core/widgets/parlink_app_bar.dart';
import 'package:parlink/core/widgets/verified_seal.dart';
import 'package:parlink/features/city_council/data/city_council_repository.dart';
import 'package:parlink/features/city_council/domain/council_models.dart';
import 'package:parlink/features/contact_requests/presentation/pages/request_contact_form_page.dart';

class CouncilMemberDetailPage extends StatefulWidget {
  const CouncilMemberDetailPage({
    required this.member,
    super.key,
  });

  final CouncilMemberItem member;

  @override
  State<CouncilMemberDetailPage> createState() => _CouncilMemberDetailPageState();
}

class _CouncilMemberDetailPageState extends State<CouncilMemberDetailPage> {
  final _repo = CityCouncilRepository();
  late CouncilMemberItem _member;
  bool _busyFollow = false;

  @override
  void initState() {
    super.initState();
    _member = widget.member;
    _refreshDetail();
  }

  Future<void> _refreshDetail() async {
    try {
      final updated = await _repo.fetchMemberById(_member.id);
      if (mounted) {
        setState(() => _member = updated);
      }
    } catch (_) {}
  }

  Future<void> _toggleFollow() async {
    if (_busyFollow) return;
    setState(() => _busyFollow = true);
    final currentlyFollowed = _member.isFollowed;
    final success = currentlyFollowed
        ? await _repo.unfollowMember(_member.id)
        : await _repo.followMember(_member.id);

    if (mounted) {
      if (success) {
        final newFollow = !currentlyFollowed;
        final newCount = newFollow
            ? _member.followersCount + 1
            : (_member.followersCount > 0 ? _member.followersCount - 1 : 0);
        setState(() {
          _member = _member.copyWith(isFollowed: newFollow, followersCount: newCount);
          _busyFollow = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(newFollow
                ? '${_member.fullName} به لیست دنبال‌شده‌ها اضافه شد.'
                : 'دنبال کردن ${_member.fullName} لغو شد.'),
          ),
        );
      } else {
        setState(() => _busyFollow = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('خطا در به‌روزرسانی وضعیت دنبال کردن.')),
        );
      }
    }
  }

  void _selectAsMyOffice() {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('دفتر ${_member.fullName} به عنوان دفتر منتخب شورای شما تنظیم شد.'),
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
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: parlinkAppBar(
          context,
          title: 'صفحه عضو شورا',
          actions: [
            IconButton(
              icon: Icon(
                _member.isFollowed ? Icons.bookmark_added_rounded : Icons.bookmark_add_outlined,
                color: _member.isFollowed ? AppColors.primary : null,
              ),
              onPressed: _busyFollow ? null : _toggleFollow,
              tooltip: _member.isFollowed ? 'دنبال‌شده' : 'دنبال کردن',
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Avatar circle / photo
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFDCF5ED),
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x120F5B44),
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: (_member.fullPhotoUrl != null && _member.fullPhotoUrl!.isNotEmpty)
                      ? AppCachedNetworkImage(
                          imageUrl: _member.fullPhotoUrl!,
                          fit: BoxFit.cover,
                          placeholder: Center(
                            child: Text(
                              _member.initials,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 34,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F5B44),
                              ),
                            ),
                          ),
                          errorWidget: Center(
                            child: Text(
                              _member.initials,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 34,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F5B44),
                              ),
                            ),
                          ),
                        )
                      : Center(
                          child: Text(
                            _member.initials,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 34,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF0F5B44),
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 14),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _member.fullName,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F2925),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const VerifiedSeal(size: 20),
                ],
              ),
              const SizedBox(height: 6),

              // Role chip
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _member.role,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Info card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _buildRow(Icons.location_on_outlined, 'حوزه و منطقه', _member.district),
                    const Divider(height: 20),
                    _buildRow(Icons.account_tree_outlined, 'کمیسیون تخصصی', _member.commission),
                    if (_member.party != null && _member.party!.isNotEmpty) ...[
                      const Divider(height: 20),
                      _buildRow(Icons.flag_outlined, 'گرایش / فراکسیون', _member.party!),
                    ],
                    if (_member.phoneHint != null && _member.phoneHint!.isNotEmpty) ...[
                      const Divider(height: 20),
                      _buildRow(Icons.phone_outlined, 'تماس با دفتر', PersianDigits.toPersian(_member.phoneHint!)),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Bio
              if (_member.bio.isNotEmpty) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'درباره و سوابق',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _member.bio,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          height: 1.6,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
              ],

              // CTA buttons
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _selectAsMyOffice,
                  icon: const Icon(Icons.check_circle_outline, size: 20),
                  label: const Text('انتخاب به عنوان دفتر من'),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.primary),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => RequestContactFormPage(
                          representativeId: _member.userId ?? _member.id,
                          representativeName: _member.fullName,
                          district: _member.district,
                          isCouncil: true,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.chat_bubble_outline, color: AppColors.primary, size: 18),
                  label: const Text(
                    'ارسال پیام یا درخواست به دفتر عضو شورا',
                    style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow(IconData icon, String title, String value) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primary),
        const SizedBox(width: 10),
        Text(title, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        const Spacer(),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }
}
