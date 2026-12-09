import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_issue_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_record_model.dart';
import 'package:parlink/features/sharaf/data/repositories/sharaf_repository_impl.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_form_screen.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_back_header.dart';

/// تابلوی شواهد مدنی و گزارش‌های میدانی شبکه (متصل به API واقعی)
class SharafFieldBoardScreen extends StatefulWidget {
  final SharafRepository? repository;
  final String? initialIssueId;

  const SharafFieldBoardScreen({
    super.key,
    this.repository,
    this.initialIssueId,
  });

  @override
  State<SharafFieldBoardScreen> createState() => _SharafFieldBoardScreenState();
}

class _SharafFieldBoardScreenState extends State<SharafFieldBoardScreen> {
  late final SharafRepository _repo;

  List<Map<String, dynamic>> _boardReports = const [];
  List<SharafRecordModel> _myFieldRecords = const [];
  List<SharafIssueModel> _issues = const [];
  List<String> _knownProvinces = const [];

  String? _selectedProvince;
  String? _selectedIssueId;
  bool _isLoading = true;
  String? _boardError;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? SharafRepositoryImpl();
    if (widget.initialIssueId != null && widget.initialIssueId!.trim().isNotEmpty) {
      _selectedIssueId = widget.initialIssueId!.trim();
    }
    _loadAll();
  }

  Future<void> _loadAll() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _boardError = null;
      });
    }

    List<Map<String, dynamic>> board = _boardReports;
    List<SharafRecordModel> myRecords = _myFieldRecords;
    List<SharafIssueModel> issues = _issues;
    String? errMsg;

    await Future.wait([
      () async {
        try {
          board = await _repo.getFieldBoard(province: _selectedProvince);
        } catch (e) {
          errMsg = 'خطا در دریافت گزارش‌های میدانی شبکه: $e';
        }
      }(),
      () async {
        try {
          final records = await _repo.getMyRecords();
          myRecords = records.where((r) => r.kind == 'field').toList();
        } catch (_) {
          // سازگاری با مخازن تست که فقط تابلوی میدانی را شبیه‌سازی می‌کنند
        }
      }(),
      () async {
        try {
          issues = await _repo.getStrategicIssues();
        } catch (_) {
          // اختیاری در صورت عدم وجود فهرست مسائل در تست‌های مجزا
        }
      }(),
    ]);

    if (!mounted) return;

    final provincesSet = <String>{..._knownProvinces};
    if (_selectedProvince == null) {
      provincesSet.clear();
    }
    for (final item in board) {
      final prov = item['province']?.toString().trim() ?? '';
      if (prov.isNotEmpty && prov != 'نامشخص') {
        provincesSet.add(prov);
      }
    }

    setState(() {
      _boardReports = board;
      _myFieldRecords = myRecords;
      _issues = issues;
      _knownProvinces = provincesSet.toList();
      _boardError = errMsg;
      _isLoading = false;
    });
  }

  Future<void> _selectProvince(String? province) async {
    if (_selectedProvince == province) return;
    setState(() {
      _selectedProvince = province;
      _isLoading = true;
      _boardError = null;
    });
    try {
      final filtered = await _repo.getFieldBoard(province: province);
      if (!mounted) return;
      setState(() {
        _boardReports = filtered;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _boardError = 'خطا در فیلتر گزارش‌های استان: $e';
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _visibleBoardReports {
    if (_selectedIssueId == null || _selectedIssueId!.isEmpty) {
      return _boardReports;
    }
    return _boardReports
        .where((r) => r['issue_id']?.toString() == _selectedIssueId)
        .toList();
  }

  int get _uniqueProvinceCount {
    final set = <String>{};
    for (final r in _visibleBoardReports) {
      final prov = r['province']?.toString().trim() ?? '';
      if (prov.isNotEmpty && prov != 'نامشخص') {
        set.add(prov);
      }
    }
    return set.length;
  }

  String _resolveTargetIssueId() {
    if (_selectedIssueId != null && _selectedIssueId!.isNotEmpty) {
      return _selectedIssueId!;
    }
    if (_issues.isNotEmpty) {
      return _issues.first.id;
    }
    return 'water';
  }

  String _resolveTargetIssueTitle(String issueId) {
    final match = _issues.where((i) => i.id == issueId).firstOrNull;
    return match?.titleFa ?? 'حکمرانی آب';
  }

  void _openAddFieldObservation() {
    final issueId = _resolveTargetIssueId();
    final issueTitle = _resolveTargetIssueTitle(issueId);
    SharafNav.push(
      context,
      SharafFormScreen(
        kind: 'field',
        issueId: issueId,
        issueTitle: issueTitle,
        repository: _repo,
      ),
    ).then((_) => _loadAll());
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
                  color: const Color(0xFF00A898),
                  onRefresh: _loadAll,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildBackHeader(context, 'گزارش مشترک'),
                        const SizedBox(height: 8),
                        _buildHeroSummaryCard(),
                        if (_issues.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          _buildIssueFilterBar(),
                        ],
                        if (_knownProvinces.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          _buildProvinceFilterBar(),
                        ],
                        const SizedBox(height: 16),
                        _buildCollectiveBoardSection(),
                        const SizedBox(height: 22),
                        _buildMyObservationsSection(),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
        ),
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

  Widget _buildHeroSummaryCard() {
    final visibleCount = _visibleBoardReports.length;
    final provincesCount = _uniqueProvinceCount;
    final activeIssueTitle = (_selectedIssueId != null && _selectedIssueId!.isNotEmpty)
        ? _resolveTargetIssueTitle(_selectedIssueId!)
        : 'همه مسائل راهبردی';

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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F6F1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'تابلوی شواهد مدنی · $activeIssueTitle',
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF0D5C4A),
              ),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'مشاهده‌های کنار هم',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0F1E19),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'گزارش‌های میدانی مستند دیده‌بان‌ها و تشکل‌ها با حفظ حریم شخصی اشخاص اینجا تجمیع می‌شود؛ نشان‌دهندهٔ نظر تمام مردم منطقه نیست.',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12.5,
              height: 1.55,
              color: Color(0xFF5A6570),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _buildKpiBox(
                  icon: Iconsax.document_text_copy,
                  value: '$visibleCount گزارش',
                  label: 'مشاهده ثبت‌شده در شبکه',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildKpiBox(
                  icon: Iconsax.location_copy,
                  value: '$provincesCount استان / محدوده',
                  label: 'پوشش جغرافیایی شواهد',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _openAddFieldObservation,
              icon: const Icon(Iconsax.add_circle_copy, size: 19),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00A898),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              label: const Text(
                'افزودن مشاهدهٔ مجموعهٔ من',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiBox({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF6FAF8),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDCECE5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: const Color(0xFF00A898)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F1E19),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 10.5,
              color: Color(0xFF5A6570),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildIssueFilterBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterChip(
            label: 'همه مسائل',
            selected: _selectedIssueId == null || _selectedIssueId!.isEmpty,
            onTap: () => setState(() => _selectedIssueId = null),
          ),
          ..._issues.map((issue) {
            final isSel = _selectedIssueId == issue.id;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _buildFilterChip(
                label: issue.titleFa,
                selected: isSel,
                onTap: () => setState(() => _selectedIssueId = isSel ? null : issue.id),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildProvinceFilterBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterChip(
            label: 'همه استان‌ها',
            selected: _selectedProvince == null,
            onTap: () => _selectProvince(null),
            accentColor: const Color(0xFF1E40AF),
          ),
          ..._knownProvinces.map((prov) {
            final isSel = _selectedProvince == prov;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _buildFilterChip(
                label: prov,
                selected: isSel,
                onTap: () => _selectProvince(isSel ? null : prov),
                accentColor: const Color(0xFF1E40AF),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    Color accentColor = const Color(0xFF00A898),
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? accentColor : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? accentColor : const Color(0xFFD6EBE4),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? Colors.white : const Color(0xFF1E3A33),
          ),
        ),
      ),
    );
  }

  Widget _buildCollectiveBoardSection() {
    final reports = _visibleBoardReports;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'تابلوی جمعی گزارش‌های شبکه',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F1E19),
          ),
        ),
        const SizedBox(height: 8),
        if (_boardError != null)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFFECACA)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _boardError!,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      color: Color(0xFF991B1B),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _loadAll,
                  child: const Text(
                    'تلاش مجدد',
                    style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          )
        else if (reports.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFD6EBE4)),
            ),
            child: const Center(
              child: Text(
                'هنوز گزارش میدانی جمعی‌ای با این فیلتر ثبت نشده است.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12.5,
                  color: Color(0xFF5A6570),
                ),
              ),
            ),
          )
        else
          ...reports.map(_buildBoardReportCard),
      ],
    );
  }

  Widget _buildBoardReportCard(Map<String, dynamic> report) {
    final reportingEntity = report['reporting_entity']?.toString().trim();
    final entityLabel = (reportingEntity != null && reportingEntity.isNotEmpty)
        ? reportingEntity
        : 'تشکل دیده‌بان محلی';
    final province = report['province']?.toString().trim() ?? 'نامشخص';
    final issueTitle = report['issue_title']?.toString().trim() ?? '';
    final title = report['title']?.toString().trim() ?? '';
    final observations = (report['observations'] ?? report['description'] ?? '').toString().trim();
    final impact = (report['community_impact'] ?? '').toString().trim();
    final attachmentName = report['attachment_name']?.toString().trim() ?? '';
    final safeVerified = report['safe_anon_verified'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFD6EBE4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F6F1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        entityLabel,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0D5C4A),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        province,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1D4ED8),
                        ),
                      ),
                    ),
                    if (issueTitle.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F4F6),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          issueTitle,
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 10.5,
                            color: Color(0xFF374151),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (safeVerified)
                const Tooltip(
                  message: 'هویت اشخاص محفوظ است',
                  child: Icon(Iconsax.shield_tick_copy, size: 17, color: Color(0xFF00A898)),
                ),
            ],
          ),
          if (title.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F1E19),
              ),
            ),
          ],
          if (observations.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              observations,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                height: 1.6,
                color: Color(0xFF374151),
              ),
            ),
          ],
          if (impact.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'اثر و پیشنهاد محلی: $impact',
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 11.5,
                  height: 1.5,
                  color: Color(0xFF475569),
                ),
              ),
            ),
          ],
          if (attachmentName.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.attach_file_rounded, size: 14, color: Color(0xFF00A898)),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    attachmentName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      color: Color(0xFF00A898),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMyObservationsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'مشارکت‌های مجموعهٔ من',
          style: TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F1E19),
          ),
        ),
        const SizedBox(height: 8),
        if (_myFieldRecords.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFD6EBE4)),
            ),
            child: const Center(
              child: Text(
                'هنوز مشاهده‌ای از سوی تشکل شما ثبت نشده است.',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12.5,
                  color: Color(0xFF5A6570),
                ),
              ),
            ),
          )
        else
          ..._myFieldRecords.map((r) {
            final statusText = r.isDraft
                ? 'پیش‌نویس (ارسال‌نشده)'
                : r.isApproved
                    ? 'تأییدشده'
                    : r.isReviseRequested
                        ? 'نیازمند اصلاح'
                        : 'در انتظار بررسی';
            final statusColor = r.isDraft
                ? const Color(0xFF4B5563)
                : r.isApproved
                    ? const Color(0xFF0D5C4A)
                    : r.isReviseRequested
                        ? const Color(0xFFB45309)
                        : const Color(0xFF1E40AF);

            return InkWell(
              onTap: () {
                SharafNav.push(
                  context,
                  SharafFormScreen(
                    kind: 'field',
                    issueId: r.issueId.isNotEmpty ? r.issueId : _resolveTargetIssueId(),
                    issueTitle: r.issueTitle ?? _resolveTargetIssueTitle(r.issueId),
                    editingRecord: r,
                    repository: _repo,
                  ),
                ).then((_) => _loadAll());
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFD6EBE4)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.title,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F1E19),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'نسخهٔ ${r.version} · $statusText',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 11.5,
                              color: statusColor,
                            ),
                          ),
                          if (r.hasAttachment) ...[
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                const Icon(Icons.attach_file_rounded,
                                    size: 14, color: Color(0xFF00A898)),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    r.attachmentName ?? 'مستند / تصویر پیوست',
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: 'Vazirmatn',
                                      fontSize: 11,
                                      color: Color(0xFF00A898),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_back_ios_new_rounded,
                        size: 14, color: Color(0xFF8A939C)),
                  ],
                ),
              ),
            );
          }),
      ],
    );
  }
}
