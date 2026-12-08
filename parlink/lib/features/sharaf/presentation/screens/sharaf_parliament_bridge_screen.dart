import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/features/sharaf/data/repositories/sharaf_repository_impl.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_auth_cubit.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_attachment_tile.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_back_header.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_packet_status_card.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_parliament_pipeline_diagram.dart';

/// صفحه مسیر تا مجلس و پل دانش با کمیسیون‌های تخصصی
class SharafParliamentBridgeScreen extends StatefulWidget {
  final String issueId;
  final SharafRepository? repository;

  const SharafParliamentBridgeScreen({
    super.key,
    this.issueId = 'water',
    this.repository,
  });

  @override
  State<SharafParliamentBridgeScreen> createState() => _SharafParliamentBridgeScreenState();
}

class _SharafParliamentBridgeScreenState extends State<SharafParliamentBridgeScreen> {
  late final SharafRepository _repo;
  late String _selectedIssueId;
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic>? _pipelineData;
  List<Map<String, String>> _topics = const [];

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? SharafRepositoryImpl();
    _selectedIssueId = widget.issueId;
    _loadPipeline();
  }

  Future<void> _loadPipeline([String? overrideIssueId]) async {
    final targetIssueId = overrideIssueId ?? _selectedIssueId;
    setState(() {
      _selectedIssueId = targetIssueId;
      _isLoading = true;
      _error = null;
    });

    try {
      late Map<String, dynamic> data;
      List<Map<String, String>> loadedTopics = const [];

      await Future.wait([
        () async {
          data = await _repo.getParliamentPipeline(targetIssueId);
        }(),
        () async {
          try {
            final issues = await _repo.getStrategicIssues();
            if (issues.isNotEmpty) {
              loadedTopics = issues
                  .map((iss) => {
                        'id': iss.id,
                        'title': iss.titleFa,
                        'subtitle': '${iss.commissionName} · ${iss.recordsCount} مشارکت ثبت‌شده',
                      })
                  .toList();
            }
          } catch (_) {
            // برخی مخازن تست حداقلی متد getStrategicIssues را پیاده‌سازی نکرده‌اند
          }
        }(),
      ]);

      if (loadedTopics.isEmpty) {
        final issueMap = data['issue'] as Map<String, dynamic>?;
        final fallbackTitle = data['issue_title']?.toString().trim().isNotEmpty == true
            ? data['issue_title'].toString().trim()
            : (issueMap?['title_fa']?.toString().trim() ?? '');
        if (fallbackTitle.isNotEmpty) {
          final summaryMap = data['records_summary'] as Map<String, dynamic>? ?? {};
          final subCount = int.tryParse(summaryMap['total_submitted']?.toString() ?? '') ?? 0;
          final appCount = int.tryParse(summaryMap['total_approved']?.toString() ?? '') ?? 0;
          loadedTopics = [
            {
              'id': data['issue_id']?.toString() ?? targetIssueId,
              'title': fallbackTitle,
              'subtitle': '$appCount پیشنهاد تأییدشده · $subCount مشارکت ثبت‌شده',
            },
          ];
        }
      }

      if (!mounted) return;
      setState(() {
        _pipelineData = data;
        _topics = loadedTopics;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'خطا در بارگذاری خط‌سیر مجلس: $e';
        _isLoading = false;
      });
    }
  }

  bool _canSubmitMpInquiry() {
    try {
      final authCubit = BlocProvider.of<SharafAuthCubit>(context, listen: false);
      if (authCubit.state is SharafAuthenticated) {
        final auth = authCubit.state as SharafAuthenticated;
        final roleId = auth.role.id;
        final userRoleId = auth.user.roleId;
        return auth.user.isCoordinator ||
            roleId == 'mp_rep' ||
            roleId == 'mp_office' ||
            userRoleId == 'mp_rep' ||
            userRoleId == 'mp_office' ||
            userRoleId == 'workgroup_lead' ||
            userRoleId == 'network_secretary' ||
            userRoleId == 'admin';
      }
    } catch (_) {}
    return false;
  }

  String _safeDigestPdfUrl(Map<String, dynamic> data) {
    final fromPayload = data['digest_pdf_url']?.toString().trim() ?? '';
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

  void _showMpInquiryDialog(Map<String, dynamic> packet) {
    final packetId = packet['id']?.toString().trim() ?? '';
    if (packetId.isEmpty) return;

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
          child: _MpInquirySheet(
            packetRef: packet['packet_ref']?.toString() ?? '',
            initialQuestion: packet['mp_question_text']?.toString() ?? '',
            onSubmit: (question) async {
              await _repo.submitMpInquiry(packetId, question);
            },
            onCompleted: () => _loadPipeline(_selectedIssueId),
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
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF08775F)))
              : _buildContent(),
        ),
      ),
    );
  }

  Widget _buildContent() {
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
                onPressed: () => _loadPipeline(_selectedIssueId),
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

    final data = _pipelineData ?? {};
    final rawSteps = data['pipeline_steps'] ?? data['steps'];
    final steps = rawSteps is List ? rawSteps : const <dynamic>[];
    final packet = data['packet'] as Map<String, dynamic>?;
    final rawApproved = data['approved_records'];
    final approvedRecords = rawApproved is List ? rawApproved : const <dynamic>[];
    final summary = data['records_summary'] as Map<String, dynamic>? ?? {};
    final totalSubmitted =
        int.tryParse(summary['total_submitted']?.toString() ?? '') ?? approvedRecords.length;
    final totalApproved =
        int.tryParse(summary['total_approved']?.toString() ?? '') ?? approvedRecords.length;
    final canInquire = _canSubmitMpInquiry();

    return RefreshIndicator(
      onRefresh: () => _loadPipeline(_selectedIssueId),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildBackHeader(context, 'مسیر تا مجلس'),
            const SizedBox(height: 8),

            // Visual Hero Banner (pageVisual)
            _buildPageVisual(),
            const SizedBox(height: 16),

            // 5-Stage Visual Path Map
            _buildPathMap(),
            const SizedBox(height: 14),

            // Statistics Counter Row
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFD6EBE4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'مشارکت‌های ثبت‌شده',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 11,
                            color: Color(0xFF6B8A7E),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$totalSubmitted پیشنهاد',
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF0F766E),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFD6EBE4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'پذیرفته در بسته نهایی',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 11,
                            color: Color(0xFF6B8A7E),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$totalApproved پیشنهاد',
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF2563EB),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Policy Digest PDF Download CTA
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => _openDigestPdf(data),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFD6EBE4)),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.picture_as_pdf_outlined, color: Color(0xFF08775F), size: 22),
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
                                color: Color(0xFF0F1E19),
                              ),
                            ),
                            Text(
                              'جمع‌بندی مستند شبکه برای ارجاع و بررسی کمیسیون',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 11,
                                color: Color(0xFF6B8A7E),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.download_rounded, color: Color(0xFF08775F), size: 20),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Topics Section (مسائل مرتبط)
            if (_topics.isNotEmpty) ...[
              const Text(
                'مسائل مرتبط',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F1E19),
                ),
              ),
              const SizedBox(height: 8),
              ..._topics.map((t) => _buildTopicCard(t)),
              const SizedBox(height: 14),
            ],

            // Detailed 5-Stage Diagram
            if (steps.isNotEmpty) ...[
              const Text(
                'خط‌سیر اثرگذاری تا صحن و کمیسیون',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F1E19),
                ),
              ),
              const SizedBox(height: 8),
              SharafParliamentPipelineDiagram(steps: steps),
              const SizedBox(height: 20),
            ],

            // Approved Records Included in Packet
            if (approvedRecords.isNotEmpty) ...[
              const Row(
                children: [
                  Icon(Icons.verified_outlined, size: 18, color: Color(0xFF08775F)),
                  SizedBox(width: 8),
                  Text(
                    'پیشنهادها و شواهد تأییدشده کارگروه',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ...approvedRecords.whereType<Map>().map(
                    (rec) => _buildApprovedRecordCard(Map<String, dynamic>.from(rec)),
                  ),
              const SizedBox(height: 14),
            ],

            // Active Packet Status Card
            if (packet != null) ...[
              const Row(
                children: [
                  Icon(Iconsax.document_text_copy, size: 18, color: Color(0xFF2563EB)),
                  SizedBox(width: 8),
                  Text(
                    'بسته سیاستی فعال ارجاع‌شده به مجلس',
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
              SharafPacketStatusCard(packet: packet),
              if (canInquire && packet['id'] != null) ...[
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => _showMpInquiryDialog(packet),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1D4ED8),
                      side: const BorderSide(color: Color(0xFF93C5FD)),
                      backgroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.gavel_rounded, size: 18),
                    label: const Text(
                      'ثبت استعلام نظارتی نماینده',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
            ],

            // Footer note
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F8F5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFD6EBE4)),
              ),
              child: const Text(
                'گفتگوی مستقیم و ملاقات با دفتر، در بخش ارتباطات پارلینک در دسترس است.',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 11.5,
                  color: Color(0xFF0D5C4A),
                ),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildApprovedRecordCard(Map<String, dynamic> rec) {
    final title = rec['title']?.toString().trim().isNotEmpty == true
        ? rec['title'].toString().trim()
        : 'پیشنهاد سیاستی تأییدشده';
    final kindLabel = switch (rec['kind']?.toString()) {
      'field' => 'گزارش میدانی',
      'student' => 'پژوهش دانش‌آموزی',
      'review' => 'مرور کارشناسی',
      _ => 'پیشنهاد سیاستی',
    };
    final statusLabel = rec['status']?.toString() == 'packet_ready' ? 'آماده بسته مجلس' : 'تأیید کارگروه';
    final org = rec['author_org']?.toString().trim() ?? '';
    final name = rec['author_name']?.toString().trim() ?? '';
    final authorDisplay = org.isNotEmpty
        ? org
        : (name.isNotEmpty ? name : 'عضو شبکه شرف');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFD6EBE4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F6F1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  kindLabel,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF08775F),
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  statusLabel,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF059669),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F1E19),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'ارائه‌شده از سوی: $authorDisplay',
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11,
              color: Color(0xFF6B8A7E),
            ),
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

  Widget _buildPageVisual() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF0FAF6), Color(0xFFFFFDF5)],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFD6EBE4), width: 1.2),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'پل دانش و تجربه با مجلس',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0F1E19),
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'مسیر پیشنهادی شرف در دل پارلینک',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    color: Color(0xFF4B635A),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white.withAlpha(200),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0D5C4A).withAlpha(15),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipOval(
              child: Image.asset(
                'assets/images/sharaf/parliament.webp',
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => const Icon(
                  Icons.account_balance_rounded,
                  size: 32,
                  color: Color(0xFFD97706),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPathMap() {
    const steps = [
      {'title': 'مشارکت تخصصی شما', 'desc': 'پژوهش، تجربه، مشاهده یا پرسش', 'icon': Icons.edit_note_rounded},
      {'title': 'گروه موضوع در شرف', 'desc': 'بازبینی و روشن‌کردن شواهد', 'icon': Icons.groups_rounded},
      {'title': 'دبیر شبکه', 'desc': 'جمع‌بندی، منبع و محدودهٔ انتشار', 'icon': Icons.description_rounded},
      {'title': 'دفتر نمایندهٔ مجلس', 'desc': 'بررسی مرتبط با مسئله و پرسش تکمیلی', 'icon': Icons.account_balance_rounded},
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD6EBE4)),
      ),
      child: Column(
        children: [
          Row(
            children: steps.map((s) {
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: const BoxDecoration(
                          color: Color(0xFFE8F6F1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(s['icon'] as IconData, size: 18, color: const Color(0xFF08775F)),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        s['title'] as String,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F1E19),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s['desc'] as String,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 9,
                          color: Color(0xFF88A097),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF7FAF8),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFD6EBE4)),
            ),
            child: const Row(
              children: [
                Icon(Icons.sync_alt_rounded, size: 20, color: Color(0xFF08775F)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'بازخورد به گروه و مشارکت‌کننده: وضعیت، پرسش و نیاز به تکمیل در همان موضوع برمی‌گردد.',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      color: Color(0xFF334E45),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopicCard(Map<String, String> t) {
    final topicId = t['id'] ?? '';
    final isSelected = topicId.isNotEmpty && topicId == _selectedIssueId;
    return GestureDetector(
      onTap: topicId.isEmpty ? null : () => _loadPipeline(topicId),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF3FAF7) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFF08775F) : const Color(0xFFD6EBE4),
            width: isSelected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF9E6),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.description_rounded, size: 20, color: Color(0xFFD97706)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t['title'] ?? '',
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F1E19),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    t['subtitle'] ?? '',
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      color: Color(0xFF6B8A7E),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_back_ios_new_rounded, size: 14, color: Color(0xFF88A097)),
          ],
        ),
      ),
    );
  }
}

class _MpInquirySheet extends StatefulWidget {
  final String packetRef;
  final String initialQuestion;
  final Future<void> Function(String questionText) onSubmit;
  final Future<void> Function() onCompleted;

  const _MpInquirySheet({
    required this.packetRef,
    required this.initialQuestion,
    required this.onSubmit,
    required this.onCompleted,
  });

  @override
  State<_MpInquirySheet> createState() => _MpInquirySheetState();
}

class _MpInquirySheetState extends State<_MpInquirySheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _questionCtrl;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _questionCtrl = TextEditingController(text: widget.initialQuestion);
  }

  @override
  void dispose() {
    _questionCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSubmitting = true);
    try {
      await widget.onSubmit(_questionCtrl.text.trim());
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('استعلام نظارتی نماینده ثبت شد و به دبیرخانه و کارگروه ابلاغ گردید.'),
          backgroundColor: Color(0xFF059669),
        ),
      );
      await widget.onCompleted();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطا در ثبت استعلام نظارتی: $e'),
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
                      color: const Color(0xFF2563EB).withAlpha(25),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.gavel_rounded, color: Color(0xFF1D4ED8), size: 22),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'ثبت استعلام نظارتی نماینده',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        if (widget.packetRef.isNotEmpty)
                          Text(
                            'بسته شماره: ${widget.packetRef}',
                            style: const TextStyle(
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
              const SizedBox(height: 14),
              TextFormField(
                controller: _questionCtrl,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'پرسش و درخواست تکمیلی از کارگروه تخصصی *',
                  filled: true,
                  fillColor: const Color(0xFFF9FAFB),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (v) => (v == null || v.trim().length < 5)
                    ? 'متن پرسش نظارتی را وارد کنید'
                    : null,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1D4ED8),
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
                          'ثبت و ارسال استعلام به دبیرخانه',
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
