import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_issue_model.dart';
import 'package:parlink/features/sharaf/data/repositories/sharaf_repository_impl.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_attachment_tile.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_back_header.dart';

/// صفحه بسته مطبوعاتی و استعلام رسانه‌ای پارلینک شرف
class SharafPresskitScreen extends StatefulWidget {
  final String issueId;
  final SharafRepository? repository;

  const SharafPresskitScreen({
    super.key,
    this.issueId = 'water',
    this.repository,
  });

  @override
  State<SharafPresskitScreen> createState() => _SharafPresskitScreenState();
}

class _SharafPresskitScreenState extends State<SharafPresskitScreen> {
  late final SharafRepository _repo;
  late String _selectedIssueId;
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic>? _presskitData;
  List<SharafIssueModel> _issues = const [];

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? SharafRepositoryImpl();
    _selectedIssueId = widget.issueId;
    _loadPresskit();
  }

  Future<void> _loadPresskit([String? issueId]) async {
    final targetIssueId = issueId ?? _selectedIssueId;
    setState(() {
      _selectedIssueId = targetIssueId;
      _isLoading = true;
      _error = null;
    });

    try {
      late Map<String, dynamic> data;
      var loadedIssues = _issues;

      await Future.wait([
        () async {
          data = await _repo.getPresskit(targetIssueId);
        }(),
        () async {
          try {
            final fetched = await _repo.getStrategicIssues();
            if (fetched.isNotEmpty) {
              loadedIssues = fetched;
            }
          } catch (_) {
            // مخازن تست حداقلی ممکن است فهرست مسائل را پیاده‌سازی نکرده باشند
          }
        }(),
      ]);

      if (!mounted) return;
      setState(() {
        _presskitData = data;
        _issues = loadedIssues;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'خطا در دریافت بسته رسانه‌ای: $e';
        _isLoading = false;
      });
    }
  }

  String _safeDigestPdfUrl(Map<String, dynamic> data) {
    final fromPayload =
        data['downloadable_digest_url']?.toString().trim().isNotEmpty == true
            ? data['downloadable_digest_url'].toString().trim()
            : (data['digest_pdf_url']?.toString().trim() ?? '');
    if (fromPayload.isNotEmpty) {
      return fromPayload;
    }
    try {
      return _repo.getDigestPdfUrl(_selectedIssueId);
    } catch (_) {
      return '/api/sharaf/parliament/digest/$_selectedIssueId.pdf';
    }
  }

  void _openDigestPdf(Map<String, dynamic> data) {
    SharafAttachmentTile.openAttachment(
      context,
      attachmentUrl: _safeDigestPdfUrl(data),
      attachmentName: 'sharaf_policy_digest_$_selectedIssueId.pdf',
    );
  }

  void _showInquiryDialog() {
    final issueMap = _presskitData?['issue'] as Map<String, dynamic>? ?? {};
    final defaultCommission =
        issueMap['commission_name']?.toString().trim().isNotEmpty == true
            ? issueMap['commission_name'].toString().trim()
            : 'کمیسیون تخصصی مجلس';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: _MediaInquirySheet(
            initialCommission: defaultCommission,
            onSubmit: (payload, commission) async {
              await _repo.submitMediaInquiry(
                _selectedIssueId,
                jsonEncode(payload),
                targetMinistry: commission,
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F8F6),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: SharafBackHeader(
                  title: 'بسته مطبوعاتی و استعلام رسانه‌ای',
                  onBack: () => Navigator.of(context).maybePop(),
                ),
              ),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
        bottomNavigationBar: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(10),
                blurRadius: 10,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: ElevatedButton.icon(
              onPressed: _showInquiryDialog,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              icon: const Icon(Iconsax.microphone_2_copy, size: 20),
              label: const Text(
                'طرح استعلام و پرسش از کمیسیون مجلس',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFDC2626)),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Iconsax.info_circle_copy, size: 48, color: Color(0xFFEF4444)),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontFamily: 'Vazirmatn', color: AppColors.textPrimary),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => _loadPresskit(_selectedIssueId),
                child: const Text(
                  'تلاش مجدد',
                  style: TextStyle(fontFamily: 'Vazirmatn'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final data = _presskitData ?? {};
    final issue = data['issue'] as Map<String, dynamic>? ?? {};
    final summary = data['background_summary']?.toString() ?? '';
    final stats = data['verified_statistics'] as List<dynamic>? ?? [];
    final hearing = data['parliament_hearing'] as Map<String, dynamic>?;
    final controversies = data['key_controversy_points'] as List<dynamic>? ?? [];
    final networkSummary = data['network_summary'] as Map<String, dynamic>?;

    final issueTitle = (issue['title_fa']?.toString().trim().isNotEmpty == true)
        ? issue['title_fa'].toString().trim()
        : (issue['title']?.toString().trim().isNotEmpty == true
            ? issue['title'].toString().trim()
            : 'مسئله راهبردی مجلس');
    final commissionLabel =
        (issue['commission_name']?.toString().trim().isNotEmpty == true)
            ? issue['commission_name'].toString().trim()
            : 'کمیسیون تخصصی مجلس';

    return RefreshIndicator(
      onRefresh: () => _loadPresskit(_selectedIssueId),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          if (_issues.isNotEmpty) ...[
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _issues.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final iss = _issues[index];
                  final selected = iss.id == _selectedIssueId;
                  return ChoiceChip(
                    label: Text(
                      iss.titleFa,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11.5,
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                        color: selected ? Colors.white : AppColors.textPrimary,
                      ),
                    ),
                    selected: selected,
                    selectedColor: const Color(0xFFDC2626),
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: selected ? const Color(0xFFDC2626) : const Color(0xFFE2E8F0),
                    ),
                    onSelected: (_) {
                      if (!selected) {
                        _loadPresskit(iss.id);
                      }
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Issue Header Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFDC2626), Color(0xFFB91C1C)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFDC2626).withAlpha(60),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withAlpha(40),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          commissionLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Iconsax.verify_copy, color: Colors.white, size: 18),
                    const SizedBox(width: 4),
                    const Text(
                      'بسته رسمی تاییدشده',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11,
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  issueTitle,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                if (summary.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    summary,
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      height: 1.6,
                      color: Colors.white.withAlpha(230),
                    ),
                  ),
                ],
                if (networkSummary != null && networkSummary.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _HeaderMetricPill(
                        label: '${networkSummary['total_records'] ?? 0} مشارکت شبکه',
                      ),
                      _HeaderMetricPill(
                        label: '${networkSummary['approved_records'] ?? 0} خروجی تأییدشده',
                      ),
                      _HeaderMetricPill(
                        label: '${networkSummary['collaborators_count'] ?? 0} همکار فعال',
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Download PDF Digest Card
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _openDigestPdf(data),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.picture_as_pdf_outlined, color: Color(0xFFDC2626), size: 22),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'دریافت نسخه PDF خلاصه سیاستی',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'گزارش قابل استناد برای پرونده‌های خبری و تحریریه',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.download_rounded, color: Color(0xFFDC2626), size: 20),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Verified Statistics Section
          if (stats.isNotEmpty) ...[
            const Row(
              children: [
                Icon(Iconsax.chart_2_copy, size: 18, color: Color(0xFFDC2626)),
                SizedBox(width: 8),
                Text(
                  'آمارهای استنادی و راستی‌آزمایی‌شده',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.4,
              ),
              itemCount: stats.length,
              itemBuilder: (context, index) {
                final st = stats[index] as Map<String, dynamic>;
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border.withAlpha(140)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        st['value']?.toString() ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFFDC2626),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        st['label']?.toString() ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 20),
          ],

          // Parliamentary Hearing Session Card
          if (hearing != null) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Iconsax.calendar_copy, size: 18, color: Color(0xFFD97706)),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'جلسه استماع و بررسی در صحن/کمیسیون',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD97706).withAlpha(30),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          hearing['session_date']?.toString() ?? '',
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    hearing['topic']?.toString() ?? '',
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF78350F),
                    ),
                  ),
                  if (hearing['invited'] != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      'مدعوین: ${hearing['invited']}',
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11,
                        color: Color(0xFF92400E),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],

          // Key Controversy Points
          if (controversies.isNotEmpty) ...[
            const Row(
              children: [
                Icon(Iconsax.warning_2_copy, size: 18, color: Color(0xFFD97706)),
                SizedBox(width: 8),
                Text(
                  'محورهای مناقشه‌برانگیز و اختلافی در گزارش‌ها',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...controversies.map((c) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border.withAlpha(120)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Icon(Iconsax.arrow_left_copy, size: 14, color: Color(0xFFDC2626)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        c.toString(),
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12,
                          height: 1.5,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _HeaderMetricPill extends StatelessWidget {
  final String label;

  const _HeaderMetricPill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(38),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _MediaInquirySheet extends StatefulWidget {
  final String initialCommission;
  final Future<void> Function(Map<String, String> payload, String commission) onSubmit;

  const _MediaInquirySheet({
    required this.initialCommission,
    required this.onSubmit,
  });

  @override
  State<_MediaInquirySheet> createState() => _MediaInquirySheetState();
}

class _MediaInquirySheetState extends State<_MediaInquirySheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _angleCtrl = TextEditingController();
  late final TextEditingController _commissionCtrl;
  final _evidenceCtrl = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _commissionCtrl = TextEditingController(text: widget.initialCommission);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _angleCtrl.dispose();
    _commissionCtrl.dispose();
    _evidenceCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    try {
      final commission = _commissionCtrl.text.trim();
      await widget.onSubmit(
        {
          'title': _titleCtrl.text.trim(),
          'press_angle': _angleCtrl.text.trim(),
          'target_commission': commission,
          'evidence_summary': _evidenceCtrl.text.trim(),
        },
        commission,
      );
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('استعلام رسانه‌ای شما با موفقیت ثبت شد و به کمیسیون ارجاع گردید.'),
          backgroundColor: Color(0xFF059669),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطا در ثبت استعلام: $e'),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withAlpha(25),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Iconsax.microphone_2_copy,
                      color: Color(0xFFDC2626),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'طرح پرسش و استعلام رسانه‌ای از مجلس',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'پرسش رسمی خبرنگاران شرف از کمیسیون تخصصی',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleCtrl,
                decoration: InputDecoration(
                  labelText: 'عنوان گزارش یا محور مصاحبه *',
                  filled: true,
                  fillColor: const Color(0xFFF9FAFB),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'عنوان را وارد کنید' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _commissionCtrl,
                decoration: InputDecoration(
                  labelText: 'کمیسیون یا دستگاه مخاطب *',
                  filled: true,
                  fillColor: const Color(0xFFF9FAFB),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'دستگاه مخاطب را وارد کنید' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _angleCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: 'زاویه پرسش رسانه‌ای و انگیزه طرح موضوع *',
                  filled: true,
                  fillColor: const Color(0xFFF9FAFB),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'زاویه پرسش را مشخص کنید' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _evidenceCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'شواهد استنادی و متن پرسش اصلی *',
                  filled: true,
                  fillColor: const Color(0xFFF9FAFB),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'متن پرسش را وارد کنید' : null,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Text(
                          'ارسال رسمی پرسش به کمیسیون',
                          style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.w800),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
