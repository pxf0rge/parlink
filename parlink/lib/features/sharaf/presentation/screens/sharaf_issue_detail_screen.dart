import 'package:flutter/material.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_invitation_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_issue_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_workgroup_model.dart';
import 'package:parlink/features/sharaf/data/repositories/sharaf_repository_impl.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_form_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_workspace_screen.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_back_header.dart';

class SharafIssueDetailScreen extends StatefulWidget {
  final String issueId;
  final SharafIssueModel? initialIssue;
  final SharafRepository? repository;

  const SharafIssueDetailScreen({
    super.key,
    required this.issueId,
    this.initialIssue,
    this.repository,
  });

  @override
  State<SharafIssueDetailScreen> createState() => _SharafIssueDetailScreenState();
}

class _SharafIssueDetailScreenState extends State<SharafIssueDetailScreen> {
  late final SharafRepository _repo;

  SharafIssueModel? _issue;
  List<SharafWorkgroupModel> _workgroups = const [];
  List<SharafInvitationModel> _invitations = const [];
  String _joinStatus = 'none'; // 'none', 'pending', 'accepted', 'declined'
  bool _isLoading = true;
  bool _isSubmitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? SharafRepositoryImpl();
    _issue = widget.initialIssue;
    if (widget.initialIssue?.userJoinStatus != null) {
      _joinStatus = widget.initialIssue!.userJoinStatus!;
    }
    _loadFromRepo();
  }

  Future<void> _loadFromRepo() async {
    setState(() {
      _isLoading = _issue == null;
      _error = null;
    });

    try {
      final res = await _repo.getIssueDetail(widget.issueId);
      if (mounted) {
        setState(() {
          _issue = res.issue;
          _workgroups = res.workgroups;
          _invitations = res.invitations;
          if (res.userJoinStatus != null && res.userJoinStatus!.isNotEmpty) {
            _joinStatus = res.userJoinStatus!;
          } else if (res.issue.userJoinStatus != null && res.issue.userJoinStatus!.isNotEmpty) {
            _joinStatus = res.issue.userJoinStatus!;
          }
          _isLoading = false;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          if (_issue == null) {
            _error = 'خطا در دریافت اطلاعات مسئله: $e';
          }
        });
      }
    }
  }

  Future<void> _submitApply({int? invitationId, bool acceptInvitationDirect = false}) async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);
    try {
      if (acceptInvitationDirect && invitationId != null) {
        await _repo.respondInvitation(invitationId, 'accept');
      } else {
        await _repo.applyToIssue(widget.issueId, invitationId: invitationId);
      }
      if (!mounted) return;
      setState(() {
        _joinStatus = acceptInvitationDirect ? 'accepted' : 'pending';
        _isSubmitting = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            acceptInvitationDirect
                ? 'دعوت کارگروه پذیرفته شد و دسترسی به فضای همکاری فعال گردید.'
                : 'اعلام آمادگی شما با موفقیت ثبت شد.',
          ),
          backgroundColor: const Color(0xFF00A898),
        ),
      );
      await _loadFromRepo();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطا در ثبت درخواست: $e'),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    }
  }

  void _showConfirmApplyDialog({int? invitationId}) {
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: Colors.white,
          title: const Text(
            'اعلام آمادگی',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F1E19),
            ),
          ),
          content: const Text(
            'معرفی تخصصی شما برای مسئول همین مسئله ارسال می‌شود. پذیرش درخواست، مرحلهٔ بعد است.',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13.5,
              height: 1.6,
              color: Color(0xFF334E45),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                'انصراف',
                style: TextStyle(fontFamily: 'Vazirmatn', color: Color(0xFF6B7280)),
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _submitApply(invitationId: invitationId);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00A898),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text(
                'تأیید و ارسال',
                style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFECF6F5),
        body: SafeArea(
          bottom: false,
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF00A898)))
              : RefreshIndicator(
                  onRefresh: _loadFromRepo,
                  color: const Color(0xFF00A898),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildBackHeader(context, 'جزئیات مسئله'),
                        const SizedBox(height: 8),
                        if (_error != null && _issue == null)
                          _buildErrorCard()
                        else if (_issue != null) ...[
                          _buildMainCard(_issue!),
                          if (_workgroups.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            _buildWorkgroupsCard(),
                          ],
                          if (_invitations.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            _buildInvitationsCard(),
                          ],
                        ],
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildErrorCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline_rounded, size: 38, color: Color(0xFFDC2626)),
          const SizedBox(height: 8),
          Text(
            _error ?? 'مسئله مورد نظر یافت نشد.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, color: Color(0xFF1F2937)),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _loadFromRepo,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00A898),
              foregroundColor: Colors.white,
            ),
            child: const Text('تلاش مجدد', style: TextStyle(fontFamily: 'Vazirmatn')),
          ),
        ],
      ),
    );
  }

  Widget _buildBackHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: SharafBackHeader(
        title: title,
        icon: Icons.arrow_forward_ios_rounded,
        iconSize: 14,
        buttonSize: 32,
        titleFontSize: 16,
        titleColor: const Color(0xFF0F1E19),
        borderColor: const Color(0xFFD6EBE4),
        borderRadius: 10,
        onBack: () => Navigator.of(context).maybePop(),
      ),
    );
  }

  Widget _buildMainCard(SharafIssueModel issue) {
    final topic = issue.commissionName.isNotEmpty ? issue.commissionName : 'شبکه شرف';
    final title = issue.titleFa;
    final summary = (issue.descriptionFa?.isNotEmpty == true)
        ? issue.descriptionFa!
        : (issue.summaryFa ?? '');
    final output = (issue.output?.isNotEmpty == true)
        ? issue.output!
        : 'یادداشت مشترک دربارهٔ موانع و پیشنهادهای اجرایی';
    final owner = (issue.owner?.isNotEmpty == true)
        ? issue.owner!
        : (_workgroups.isNotEmpty
            ? 'دبیر کارگروه: ${_workgroups.first.leadName}'
            : 'دبیر کارگروه تخصصی شرف');
    final skills = issue.skills;
    final visibility = (issue.visibility?.isNotEmpty == true)
        ? issue.visibility!
        : 'اطلاعات عمومی مسئله؛ محتوای کارگروه مخصوص اعضاست.';
    final timeframe = (issue.timeframe?.isNotEmpty == true)
        ? issue.timeframe!
        : 'دو هفته پس از تشکیل کارگروه';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFD6EBE4), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0D5C4A).withAlpha(10),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Topic badge & role relevance
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F6F1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              topic,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0D5C4A),
              ),
            ),
          ),
          if (issue.roleReasonFa != null && issue.roleReasonFa!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'مناسب نقش شما: ${issue.roleReasonFa!}',
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11.5,
                color: Color(0xFF6A807B),
              ),
            ),
          ],
          const SizedBox(height: 10),

          // Title
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 20,
              fontWeight: FontWeight.w900,
              height: 1.35,
              color: Color(0xFF0F1E19),
            ),
          ),
          if (summary.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              summary,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13.5,
                height: 1.6,
                color: Color(0xFF334E45),
              ),
            ),
          ],

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(color: Color(0xFFE5EFEA), height: 1),
          ),

          // Expected output
          const Text(
            'خروجی موردانتظار',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0D5C4A),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            output,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              height: 1.5,
              color: Color(0xFF1F2937),
            ),
          ),
          const SizedBox(height: 14),

          // Owner
          const Text(
            'مسئول پیگیری',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0D5C4A),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            owner,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12.5,
              color: Color(0xFF4B635A),
            ),
          ),
          const SizedBox(height: 14),

          // Skills chips
          if (skills.isNotEmpty) ...[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: skills.map((s) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F4),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFD6EBE4)),
                  ),
                  child: Text(
                    s,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF264E41),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
          ],

          // Live stats chips
          if (issue.workgroupsCount > 0 || issue.recordsCount > 0) ...[
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                Text(
                  '${issue.workgroupsCount} کارگروه فعال',
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF00A898),
                  ),
                ),
                Text(
                  '${issue.recordsCount} مشارکت ثبت‌شده',
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF4B635A),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ],

          // Visibility & timeframe notes
          Text(
            visibility,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11.5,
              color: Color(0xFF5A6570),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'زمان‌بندی همکاری: $timeframe',
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11.5,
              color: Color(0xFF5A6570),
            ),
          ),

          const SizedBox(height: 20),

          // Action controls based on joinStatus
          _buildActionControls(issue),
        ],
      ),
    );
  }

  Widget _buildWorkgroupsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD6EBE4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'کارگروه‌های فعال این مسئله (${_workgroups.length})',
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F1E19),
            ),
          ),
          const SizedBox(height: 10),
          ..._workgroups.map((wg) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6FBF8),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFDCECE3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.groups_rounded, size: 20, color: Color(0xFF00A898)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            wg.nameFa,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'دبیر کارگروه: ${wg.leadName}',
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 11.5,
                              color: Color(0xFF5D7777),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildInvitationsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD6EBE4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'فراخوان‌های تخصصی متناسب با نقش شما',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F1E19),
            ),
          ),
          const SizedBox(height: 10),
          ..._invitations.map((inv) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBF0),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      inv.titleFa,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    if (inv.taskDescriptionFa.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        inv.taskDescriptionFa,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12,
                          height: 1.5,
                          color: Color(0xFF4B635A),
                        ),
                      ),
                    ],
                    if (_joinStatus == 'none') ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: _isSubmitting
                              ? null
                              : () => _submitApply(invitationId: inv.id, acceptInvitationDirect: true),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF00A898),
                            side: const BorderSide(color: Color(0xFF00A898)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          child: const Text(
                            'پذیرش دعوت و ورود به کارگروه',
                            style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12.5, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildActionControls(SharafIssueModel issue) {
    switch (_joinStatus) {
      case 'accepted':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  SharafNav.push(
                    context,
                    SharafWorkspaceScreen(
                      issueId: widget.issueId,
                      repository: _repo,
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00A898),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text(
                  'ورود به فضای همکاری',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton(
                onPressed: () {
                  SharafNav.push(
                    context,
                    SharafFormScreen(
                      issueId: widget.issueId,
                      issueTitle: issue.titleFa,
                      returnToPreviousOnSubmit: true,
                      repository: _repo,
                    ),
                  );
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF00A898),
                  side: const BorderSide(color: Color(0xFFBCE1D4)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text(
                  'ثبت مشارکت برای این مسئله',
                  style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        );

      case 'pending':
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF9E6),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFFDE68A)),
          ),
          child: const Row(
            children: [
              Icon(Icons.hourglass_top_rounded, color: Color(0xFF92400E), size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'اعلام آمادگی شما با موفقیت ثبت شده و در انتظار بررسی مسئول کارگروه است.',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF92400E),
                  ),
                ),
              ),
            ],
          ),
        );

      case 'declined':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFECACA)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline_rounded, color: Color(0xFF991B1B), size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'ظرفیت این کارگروه تکمیل شده است. می‌توانید در سایر مسائل راهبردی اعلام آمادگی نمایید.',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF991B1B),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: () => Navigator.of(context).maybePop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE6F4F0),
                foregroundColor: const Color(0xFF00A898),
                elevation: 0,
                side: const BorderSide(color: Color(0xFFBCE3D8)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text(
                'دیدن مسئله‌های دیگر',
                style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.w700),
              ),
            ),
          ],
        );

      case 'none':
      default:
        return SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _isSubmitting ? null : () => _showConfirmApplyDialog(),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00A898),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            child: _isSubmitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : const Text(
                    'اعلام آمادگی برای همکاری',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        );
    }
  }
}
