import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:parlink/core/router/app_shell_nav.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_invitation_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_record_model.dart';
import 'package:parlink/features/sharaf/data/repositories/sharaf_repository_impl.dart';
import 'package:parlink/features/sharaf/domain/entities/sharaf_role.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_auth_cubit.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_home_cubit.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_form_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_issue_detail_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_workgroups_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_issues_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_workspace_screen.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_attachment_tile.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_back_header.dart';

/// صفحهٔ «همکاری‌های من» در پارلینک شرف
/// متصل به همکاری‌های فعال/در انتظار، دعوت‌نامه‌های رسمی، ارسال‌های من و فرم درخواست همکاری/شتاب‌دهی
class SharafCollaborationsScreen extends StatefulWidget {
  final SharafRepository? repository;
  final bool useSafeArea;

  const SharafCollaborationsScreen({
    super.key,
    this.repository,
    this.useSafeArea = true,
  });

  @override
  State<SharafCollaborationsScreen> createState() => _SharafCollaborationsScreenState();
}

class _SharafCollaborationsScreenState extends State<SharafCollaborationsScreen> {
  late final SharafRepository _repo;
  final GlobalKey _invitationsSectionKey = GlobalKey();

  List<Map<String, dynamic>> _collaborations = [];
  List<SharafInvitationModel> _invitations = [];
  List<SharafRecordModel> _records = [];
  final Set<int> _respondingIds = {};

  bool _isLoading = true;
  String? _recordsError;
  String? _invitationsError;
  String _recordFilter = 'all'; // 'all', 'draft', 'revise', 'pending', 'approved'

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? SharafRepositoryImpl();
    _loadState();
  }

  Future<void> _loadState() async {
    setState(() {
      _isLoading = true;
      _recordsError = null;
      _invitationsError = null;
    });

    List<SharafRecordModel> loadedRecords = [];
    List<SharafInvitationModel> loadedInvitations = [];
    List<Map<String, dynamic>> loadedCollabs = [];
    String? recErr;
    String? invErr;

    final repo = _repo;

    final recordsFuture = repo.getMyRecords().then((list) {
      loadedRecords = list;
    }).catchError((_) {
      recErr = 'امکان دریافت سوابق ارسال از سرور فراهم نشد.';
    });

    Future<void> invitationsFuture = Future.value();
    Future<void> collabsFuture = Future.value();

    if (repo is SharafRepositoryImpl) {
      invitationsFuture = repo.fetchMyInvitations().then((list) {
        loadedInvitations = list;
      }).catchError((_) {
        invErr = 'امکان دریافت دعوت‌نامه‌های نقش شما فراهم نشد.';
      });

      collabsFuture = repo.fetchMyCollaborations().then((list) {
        loadedCollabs = list;
      }).catchError((_) async {
        // Fallback: استخراج همکاری‌ها از لیست مسائل در دسترس
        try {
          final issues = await repo.getStrategicIssues();
          loadedCollabs = issues
              .where((i) => i.userJoinStatus == 'accepted' || i.userJoinStatus == 'pending')
              .map((i) => <String, dynamic>{
                    'issue_id': i.id,
                    'issue_title': i.titleFa,
                    'commission_name': i.commissionName,
                    'join_status': i.userJoinStatus,
                    'user_records_count': i.recordsCount,
                  })
              .toList();
        } catch (_) {}
      });
    } else {
      collabsFuture = repo.getStrategicIssues().then((issues) {
        loadedCollabs = issues
            .where((i) => i.userJoinStatus == 'accepted' || i.userJoinStatus == 'pending')
            .map((i) => <String, dynamic>{
                  'issue_id': i.id,
                  'issue_title': i.titleFa,
                  'commission_name': i.commissionName,
                  'join_status': i.userJoinStatus,
                  'user_records_count': i.recordsCount,
                })
            .toList();
      }).catchError((_) {});
    }

    await Future.wait([recordsFuture, invitationsFuture, collabsFuture]);

    if (!mounted) return;
    setState(() {
      _records = loadedRecords;
      _invitations = loadedInvitations;
      _collaborations = loadedCollabs;
      _recordsError = recErr;
      _invitationsError = invErr;
      _isLoading = false;
    });
  }

  List<Map<String, dynamic>> get _activeCollaborations =>
      _collaborations.where((c) => c['join_status']?.toString() == 'accepted').toList();

  List<Map<String, dynamic>> get _pendingCollaborations =>
      _collaborations.where((c) => c['join_status']?.toString() == 'pending').toList();

  List<SharafRecordModel> get _filteredRecords {
    switch (_recordFilter) {
      case 'draft':
        return _records.where((r) => r.status == 'draft').toList();
      case 'revise':
        return _records
            .where((r) => r.status == 'revise' || r.status == 'revise_requested')
            .toList();
      case 'pending':
        return _records
            .where((r) => r.status == 'submitted' || r.status == 'reviewing')
            .toList();
      case 'approved':
        return _records
            .where((r) => r.status == 'approved' || r.status == 'packet_ready')
            .toList();
      default:
        return _records;
    }
  }

  Future<void> _respondToInvitation(SharafInvitationModel inv, String action) async {
    if (_respondingIds.contains(inv.id)) return;
    setState(() => _respondingIds.add(inv.id));

    try {
      await _repo.respondInvitation(inv.id, action);
      AppShellNav.notifyProfileUpdated();

      if (!mounted) return;
      final msg = switch (action) {
        'accept' => 'دعوت پذیرفته شد و عضویت در کارگروه فعال گردید.',
        'reopen' => 'دعوت برای تصمیم‌گیری دوباره بازگشایی شد.',
        _ => 'پاسخ شما ثبت شد. نپذیرفتن دعوت، امتیاز منفی ندارد.',
      };
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(msg, style: const TextStyle(fontFamily: 'Vazirmatn')),
          backgroundColor: action == 'accept' ? const Color(0xFF00A898) : const Color(0xFF374151),
          duration: const Duration(seconds: 2),
        ),
      );

      await _loadState();

      if (action == 'accept' && mounted && inv.issueId.isNotEmpty) {
        await SharafNav.push(
          context,
          SharafWorkspaceScreen(
            issueId: inv.issueId,
            isJoined: true,
            repository: _repo,
          ),
        );
        if (mounted) {
          await _loadState();
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطا در ثبت پاسخ دعوت: $e', style: const TextStyle(fontFamily: 'Vazirmatn')),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _respondingIds.remove(inv.id));
      }
    }
  }

  Future<void> _openSupportForm() async {
    final primaryCollab = _activeCollaborations.isNotEmpty
        ? _activeCollaborations.first
        : (_collaborations.isNotEmpty ? _collaborations.first : null);
    final issueId = primaryCollab?['issue_id']?.toString() ??
        (_invitations.isNotEmpty ? _invitations.first.issueId : 'general');
    final issueTitle = primaryCollab?['issue_title']?.toString() ?? 'همکاری و شتاب‌دهی تخصصی';

    final changed = await SharafNav.push<bool>(
      context,
      SharafFormScreen(
        kind: 'support',
        issueId: issueId,
        issueTitle: issueTitle,
        returnToPreviousOnSubmit: true,
        repository: _repo,
      ),
    );
    if (changed == true && mounted) {
      await _loadState();
    }
  }

  void _scrollToInvitationsOrIssues() {
    if (_invitations.isNotEmpty && _invitationsSectionKey.currentContext != null) {
      Scrollable.ensureVisible(
        _invitationsSectionKey.currentContext!,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
      );
      return;
    }
    SharafNav.push(context, SharafIssuesScreen(repository: _repo)).then((_) {
      if (mounted) _loadState();
    });
  }

  String _kindLabel(String kind) {
    return switch (kind) {
      'research' => 'معرفی پژوهش',
      'pilot' => 'اجرای آزمایشی',
      'lesson' => 'تجربه اجرایی',
      'field' => 'گزارش میدانی',
      'question' => 'پرسش رسانه‌ای',
      'issue' => 'پیشنهاد مسئله',
      'support' => 'درخواست همکاری یا شتاب‌دهی',
      'output' => 'نتیجهٔ همکاری',
      'mission' => 'مأموریت دانش‌آموزی',
      'assignment' || 'student' => 'فعالیت دانشجویی',
      _ => 'مشارکت تخصصی',
    };
  }

  List<({String label, String value})> _extractDisplayFields(SharafRecordModel r) {
    const labelMap = {
      'requestType': 'نوع درخواست',
      'category': 'حوزه / کمیسیون مرتبط',
      'area': 'محل یا حوزهٔ کلی',
      'location_province': 'منطقه / استان',
      'summary': 'شرح و یافتهٔ اصلی',
      'approach_comparison': 'یافته و تحقیق',
      'methodology': 'روش‌شناسی و تحلیل',
      'observations': 'مشاهده‌های میدانی',
      'tech_solution': 'راهکار فناورانه',
      'target_scale': 'مقیاس و پیش‌نیاز اجرا',
      'executive_experience': 'تجربهٔ اجرایی',
      'obstacles_encountered': 'موانع و محدودیت‌ها',
      'press_angle': 'زاویهٔ پرسش رسانه‌ای',
      'evidence_summary': 'شواهد و مبنای پرسش',
      'evidence': 'شواهد و مستندات',
      'key_evidence': 'شواهد کلیدی',
      'use': 'کاربرد در تصمیم‌سازی',
      'policy_recommendation': 'پیشنهاد سیاستی',
      'needs': 'پیش‌نیازها و مخاطرات',
      'measure': 'معیار ارزیابی موفقیت',
      'lesson': 'درس اجرایی کلیدی',
      'limit': 'محدودیت تعمیم',
      'source': 'بخش مبنا',
      'output': 'خروجی مورد انتظار',
      'capacity': 'توانمندی یا خروجی اولیه',
      'question': 'پرسش یا نکتهٔ قابل بررسی',
      'observation_choice': 'مشاهده انتخاب‌شده',
      'idea_text': 'ایده پیشنهادی',
    };

    const hiddenKeys = {
      'title',
      'attachment_url',
      'attachment_name',
      'attachment_size',
      'student_task_id',
      'proposal_mode',
      'safe_anon_check',
      'published_issue_id',
    };

    final out = <({String label, String value})>[];
    final seenValues = <String>{};
    for (final entry in labelMap.entries) {
      final raw = r.fieldsData[entry.key]?.toString().trim() ?? '';
      if (raw.isEmpty || seenValues.contains(raw)) continue;
      seenValues.add(raw);
      out.add((label: entry.value, value: raw));
    }

    r.fieldsData.forEach((k, v) {
      if (hiddenKeys.contains(k) || labelMap.containsKey(k)) return;
      final raw = v?.toString().trim() ?? '';
      if (raw.isNotEmpty && !seenValues.contains(raw)) {
        seenValues.add(raw);
        out.add((label: k, value: raw));
      }
    });

    return out;
  }

  void _showRecordDetailDialog(SharafRecordModel r) {
    final fieldsToShow = _extractDisplayFields(r);
    final bool isJoinedForIssue =
        _activeCollaborations.any((c) => c['issue_id']?.toString() == r.issueId);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        final isApproved = r.isApproved || r.status == 'approved' || r.status == 'packet_ready';
        final isRevise = r.isReviseRequested || r.status == 'revise';
        final latestFeedback = r.feedbacks.isNotEmpty ? r.feedbacks.last : null;

        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.88,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCE8EF),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    _buildStatusBadge(r.status),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        _kindLabel(r.kind),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF00A898),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                Text(
                  r.title,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'نسخهٔ ${r.version}${r.issueTitle != null && r.issueTitle!.isNotEmpty ? ' · ${r.issueTitle}' : ' · ثبت‌شده در سوابق'}',
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11,
                    color: Color(0xFF5A6570),
                  ),
                ),
                const SizedBox(height: 14),

                if (fieldsToShow.isEmpty) ...[
                  const Text(
                    'شرح و یافتهٔ اصلی:',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE5EDE8)),
                    ),
                    child: const Text(
                      'بدون متن تکمیلی',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12,
                        color: Color(0xFF5A6570),
                      ),
                    ),
                  ),
                ] else ...[
                  ...fieldsToShow.map((item) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${item.label}:',
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1A1A1A),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF9FAFB),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: const Color(0xFFE5EDE8)),
                              ),
                              child: Text(
                                item.value,
                                style: const TextStyle(
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 12,
                                  color: Color(0xFF2D4D54),
                                  height: 1.6,
                                ),
                              ),
                            ),
                          ],
                        ),
                      )),
                ],

                if (r.hasAttachment) ...[
                  const SizedBox(height: 4),
                  const Text(
                    'فایل پیوست:',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 6),
                  SharafAttachmentTile(
                    attachmentUrl: r.attachmentUrl,
                    attachmentName: r.attachmentName,
                    attachmentSize: r.attachmentSize,
                    compact: true,
                  ),
                ],

                if (r.feedbacks.isNotEmpty || isApproved || isRevise) ...[
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isApproved
                          ? const Color(0xFFEDF4EE)
                          : (isRevise ? const Color(0xFFFFF0EB) : const Color(0xFFF3F6FF)),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isApproved
                            ? const Color(0xFFCCDCD0)
                            : (isRevise ? const Color(0xFFEDCBC4) : const Color(0xFFDBEAFE)),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isApproved
                              ? 'بازخورد ${latestFeedback?.authorName ?? 'مسئول بررسی'}: تأیید شده'
                              : (isRevise
                                  ? 'بازخورد ${latestFeedback?.authorName ?? 'مسئول بررسی'}: نیازمند اصلاح'
                                  : 'بازخورد ${latestFeedback?.authorName ?? 'مسئول بررسی'}'),
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: isApproved
                                ? const Color(0xFF00A898)
                                : (isRevise ? const Color(0xFFB91C1C) : const Color(0xFF1D4ED8)),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          latestFeedback != null && latestFeedback.feedbackText.isNotEmpty
                              ? latestFeedback.feedbackText
                              : (isApproved
                                  ? 'این مرحلهٔ مشارکت تأیید شد. نتیجه برای جمع‌بندی کارگروه قابل‌استفاده است.'
                                  : 'لطفاً شواهد، محدودیت‌ها و اقدام بعدی را با جزئیات بیشتر در متن مشخص کنید.'),
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 11,
                            height: 1.5,
                            color: isApproved ? const Color(0xFF42624F) : const Color(0xFF334E45),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                if (r.issueId.isNotEmpty && r.kind != 'issue' && r.kind != 'support') ...[
                  SizedBox(
                    width: double.infinity,
                    height: 42,
                    child: OutlinedButton(
                      onPressed: () {
                        final outerContext = context;
                        Navigator.pop(ctx);
                        SharafNav.push(
                          outerContext,
                          isJoinedForIssue
                              ? SharafWorkspaceScreen(issueId: r.issueId, isJoined: true, repository: _repo)
                              : SharafIssueDetailScreen(issueId: r.issueId, repository: _repo),
                        ).then((_) {
                          if (mounted) _loadState();
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF00A898),
                        side: const BorderSide(color: Color(0xFFCCDCD0)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        isJoinedForIssue ? 'ورود به کارگروه مسئله' : 'مشاهدهٔ مسئله مرتبط',
                        style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                if (r.canEdit) ...[
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton(
                      onPressed: () async {
                        final outerContext = context;
                        Navigator.pop(ctx);
                        await SharafNav.push(
                          outerContext,
                          SharafFormScreen(
                            editingRecord: r,
                            issueId: r.issueId,
                            issueTitle: r.issueTitle ?? 'مسئله مرتبط',
                            kind: r.kind,
                            returnToPreviousOnSubmit: true,
                            repository: _repo,
                          ),
                        );
                        if (mounted) {
                          await _loadState();
                          AppShellNav.notifyProfileUpdated();
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isRevise
                            ? const Color(0xFFD97706)
                            : const Color(0xFF00A898),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        isRevise ? 'اصلاح و ارسال دوباره' : 'ویرایش پیش‌نویس و ارسال',
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF3F6F5),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFDDE8E4)),
                    ),
                    child: const Text(
                      'این ارسال پس از ثبت در گروه قفل شده است و تنها در صورت ارسال درخواست اصلاح از سوی گروه مربوطه امکان ویرایش خواهد داشت.',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11,
                        height: 1.5,
                        color: Color(0xFF5D7777),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusBadge(String status) {
    String label;
    Color bg;
    Color text;

    if (status == 'draft') {
      label = 'پیش‌نویس · ارسال‌نشده';
      bg = const Color(0xFFF3F4F6);
      text = const Color(0xFF4B5563);
    } else if (status == 'approved' || status == 'packet_ready') {
      label = status == 'packet_ready' ? 'در بسته مجلس' : 'مشارکت تأییدشده';
      bg = const Color(0xFFEDF4EE);
      text = const Color(0xFF42624F);
    } else if (status == 'revise' || status == 'revise_requested') {
      label = 'نیازمند اصلاح';
      bg = const Color(0xFFFFF0EB);
      text = const Color(0xFF923F29);
    } else if (status == 'reviewing') {
      label = 'در حال بررسی';
      bg = const Color(0xFFF3E8FF);
      text = const Color(0xFF7C3AED);
    } else if (status == 'archived') {
      label = 'بایگانی‌شده';
      bg = const Color(0xFFF3F4F6);
      text = const Color(0xFF6B7280);
    } else {
      label = 'در انتظار بررسی';
      bg = const Color(0xFFFFF2CD);
      text = const Color(0xFF75550B);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Vazirmatn',
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: text,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool hasAuthProvider = true;
    try {
      context.read<SharafAuthCubit>();
    } catch (_) {
      hasAuthProvider = false;
    }

    if (hasAuthProvider) {
      return _buildScreen(context);
    }

    return BlocProvider(
      create: (_) => SharafAuthCubit(_repo)..checkAuth(),
      child: Builder(builder: _buildScreen),
    );
  }

  Widget _buildScreen(BuildContext context) {
    final authState = context.watch<SharafAuthCubit>().state;
    final SharafRole role =
        authState is SharafAuthenticated ? authState.role : SharafRole.officialRoles.first;
    final isSchoolRole = role.id == 'school_student' || role.id == 'school';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFECF6F5),
        body: SafeArea(
          top: widget.useSafeArea,
          bottom: false,
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF00A898)))
              : RefreshIndicator(
                  onRefresh: _loadState,
                  color: const Color(0xFF00A898),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SharafBackHeader(
                          title: 'همکاری‌های من',
                          onBack: () {
                            if (Navigator.of(context).canPop()) {
                              Navigator.of(context).pop();
                            } else {
                              try {
                                context.read<SharafHomeCubit>().setTab(0);
                              } catch (_) {}
                            }
                          },
                        ),
                        const SizedBox(height: 16),

                        // الف) همکاری‌های فعال و درخواست‌های منتظر تأیید
                        _buildCollaborationsSection(isSchoolRole),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => SharafWorkgroupsScreen(repository: _repo),
                              ),
                            ),
                            icon: const Icon(Icons.groups_outlined, size: 18),
                            label: const Text('مدیریت کارگروه‌های تخصصی و دعوت‌نامه‌ها'),
                          ),
                        ),

                        const SizedBox(height: 18),

                        // ب) دعوت‌نامه‌های همکاری واقعی متناسب با نقش کاربر
                        if (_invitations.isNotEmpty || _invitationsError != null) ...[
                          _buildInvitationsSection(isSchoolRole),
                          const SizedBox(height: 20),
                        ],

                        // ج) ارسال‌های من (همه انواع مشارکت + درخواست همکاری/شتاب‌دهی)
                        _buildSubmissionsSection(),

                        // د) بخش پایین مطابق اسکرین‌شات: به همراهی بیشتری نیاز دارید؟
                        const SizedBox(height: 20),
                        const Text(
                          'به همراهی بیشتری نیاز دارید؟',
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1A1A1A),
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: OutlinedButton(
                            onPressed: _openSupportForm,
                            style: OutlinedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: const Color(0xFF00A898),
                              side: const BorderSide(color: Color(0xFFCCDCD0)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              elevation: 0,
                            ),
                            child: const Text(
                              'درخواست همکاری یا شتاب‌دهی',
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF00A898),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildCollaborationsSection(bool isSchoolRole) {
    final active = _activeCollaborations;
    final pending = _pendingCollaborations;

    if (active.isEmpty && pending.isEmpty) {
      final hasOpenInvites =
          _invitations.any((inv) => inv.userJoinStatus == null || inv.userJoinStatus == 'none');
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFDCE8EF)),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.description_outlined,
              size: 40,
              color: Color(0xFF72947B),
            ),
            const SizedBox(height: 10),
            const Text(
              'هنوز همکاری فعالی ندارید',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'با پذیرش دعوت یا اعلام آمادگی برای یک مسئله شروع کنید.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12,
                color: Color(0xFF5A6570),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: ElevatedButton(
                onPressed: _scrollToInvitationsOrIssues,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00A898),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  hasOpenInvites ? 'دیدن دعوت‌های همکاری' : 'دیدن مسائل مرتبط',
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...active.map((col) {
          final issueId = col['issue_id']?.toString() ?? 'water';
          final issueTitle = col['issue_title']?.toString() ?? 'کارگروه همکاری';
          final commission = col['commission_name']?.toString();
          final wgs = col['workgroups'] as List<dynamic>? ?? [];
          final leadName = wgs.isNotEmpty && wgs.first is Map
              ? (wgs.first as Map)['lead_name']?.toString()
              : col['owner_name_fa']?.toString();

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: () {
                SharafNav.push(
                  context,
                  SharafWorkspaceScreen(
                    issueId: issueId,
                    isJoined: true,
                    repository: _repo,
                  ),
                ).then((_) {
                  if (mounted) _loadState();
                });
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFDDE3E6)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x06000000),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Image.asset(
                      'assets/images/sharaf/users.webp',
                      width: 38,
                      height: 38,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.groups_rounded,
                        size: 32,
                        color: Color(0xFF00A898),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (commission != null && commission.isNotEmpty)
                            Text(
                              commission,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF00A898),
                              ),
                            ),
                          Text(
                            issueTitle,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isSchoolRole
                                ? 'فعال · فعالیت و بازخورد تسهیلگر'
                                : (leadName != null && leadName.isNotEmpty
                                    ? 'فعال · دبیر کارگروه: $leadName'
                                    : 'فعال · فضای گفتگو و ثبت نتیجه در دسترس است'),
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 11,
                              color: Color(0xFF5A6570),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_left, size: 20, color: Color(0xFF8DA3A6)),
                  ],
                ),
              ),
            ),
          );
        }),

        ...pending.map((col) {
          final issueId = col['issue_id']?.toString() ?? 'water';
          final issueTitle = col['issue_title']?.toString() ?? 'مسئله مرتبط';

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            child: InkWell(
              onTap: () {
                SharafNav.push(
                  context,
                  SharafIssueDetailScreen(issueId: issueId, repository: _repo),
                ).then((_) {
                  if (mounted) _loadState();
                });
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBF0),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.hourglass_top_rounded, size: 24, color: Color(0xFF92400E)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            issueTitle,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'اعلام آمادگی ثبت شده و در انتظار تأیید مسئول کارگروه است.',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 11,
                              color: Color(0xFF92400E),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_left, size: 20, color: Color(0xFF92400E)),
                  ],
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildInvitationsSection(bool isSchoolRole) {
    return Container(
      key: _invitationsSectionKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'دعوت‌های همکاری برای نقش شما',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              if (_invitations.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF2CD),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    '${_invitations.length} دعوت',
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF75550B),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (_invitationsError != null && _invitations.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFEDCBC4)),
              ),
              child: Column(
                children: [
                  Text(
                    _invitationsError!,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 12,
                      color: Color(0xFF923F29),
                    ),
                  ),
                  TextButton(
                    onPressed: _loadState,
                    child: const Text('تلاش مجدد', style: TextStyle(fontFamily: 'Vazirmatn')),
                  ),
                ],
              ),
            )
          else
            ..._invitations.map((inv) => _buildInvitationCard(inv, isSchoolRole)),
        ],
      ),
    );
  }

  Widget _buildInvitationCard(SharafInvitationModel inv, bool isSchoolRole) {
    final joinStatus = inv.userJoinStatus ?? 'none';
    final isBusy = _respondingIds.contains(inv.id);
    final skillTags = inv.requiredSkills
        .split(RegExp(r'[،,]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFDDE3E6)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x06000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF2CD),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    inv.commissionName?.isNotEmpty == true
                        ? inv.commissionName!
                        : (inv.issueTitle ?? 'فراخوان کارگروه'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF75550B),
                    ),
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  SharafNav.push(
                    context,
                    SharafIssueDetailScreen(issueId: inv.issueId, repository: _repo),
                  ).then((_) {
                    if (mounted) _loadState();
                  });
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'مشاهدهٔ مسئله',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF00A898),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            inv.titleFa,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1A1A1A),
            ),
          ),
          if (inv.issueTitle != null && inv.issueTitle!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'موضوع مرتبط: ${inv.issueTitle!}',
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF42624F),
              ),
            ),
          ],
          const SizedBox(height: 10),
          const Text(
            'نقش پیشنهادی شما',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF1A1A1A),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            inv.taskDescriptionFa,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              color: Color(0xFF2D4D54),
              height: 1.5,
            ),
          ),
          if (skillTags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: skillTags
                  .map((s) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F6F3),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE5EDE8)),
                        ),
                        child: Text(
                          s,
                          style: const TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 10.5,
                            color: Color(0xFF42624F),
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ],
          if (inv.timeframeFa != null && inv.timeframeFa!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'بازهٔ همکاری: ${inv.timeframeFa!}',
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11,
                color: Color(0xFF5A6570),
              ),
            ),
          ],
          const Divider(color: Color(0xFFE5EDE8), height: 22),

          if (joinStatus == 'accepted') ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFEDF4EE),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFCCDCD0)),
              ),
              child: const Text(
                'دعوت را پذیرفته‌اید و همکاری فعال شده است.',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF42624F),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: () {
                  SharafNav.push(
                    context,
                    SharafWorkspaceScreen(
                      issueId: inv.issueId,
                      isJoined: true,
                      repository: _repo,
                    ),
                  ).then((_) {
                    if (mounted) _loadState();
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00A898),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                ),
                child: Text(
                  isSchoolRole ? 'رفتن به مأموریت' : 'ورود به فضای همکاری',
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ] else if (joinStatus == 'declined') ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFE5EDE8)),
              ),
              child: const Text(
                'پاسخ شما ثبت شد. نپذیرفتن دعوت، امتیاز منفی ندارد.',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 11.5,
                  color: Color(0xFF5A6570),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton(
                onPressed: isBusy ? null : () => _respondToInvitation(inv, 'reopen'),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFCCDCD0)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                ),
                child: const Text(
                  'بررسی دوبارهٔ دعوت',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF00A898),
                  ),
                ),
              ),
            ),
          ] else if (joinStatus == 'pending') ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF9E6),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFFDE68A)),
              ),
              child: const Text(
                'درخواست همکاری شما ثبت شده و در انتظار تأیید مسئول است. در صورت تمایل می‌توانید دعوت را مستقیماً بپذیرید.',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 11,
                  color: Color(0xFF92400E),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: isBusy ? null : () => _respondToInvitation(inv, 'accept'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00A898),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                ),
                child: isBusy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text(
                        'دعوت را می‌پذیرم',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ] else ...[
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: isBusy ? null : () => _respondToInvitation(inv, 'accept'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00A898),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                ),
                child: isBusy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Text(
                        'دعوت را می‌پذیرم',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton(
                onPressed: isBusy ? null : () => _respondToInvitation(inv, 'decline'),
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Color(0xFFCCDCD0)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                ),
                child: const Text(
                  'این بار امکان همکاری ندارم',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF00A898),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSubmissionsSection() {
    final visibleRecords = _filteredRecords;
    const filterItems = [
      ('all', 'همه'),
      ('draft', 'پیش‌نویس'),
      ('revise', 'نیازمند اصلاح'),
      ('pending', 'منتظر بررسی'),
      ('approved', 'تأییدشده'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'ارسال‌های من',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1A1A1A),
              ),
            ),
            if (_records.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDF4EE),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  '${_records.length} مشارکت',
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF00A898),
                  ),
                ),
              ),
          ],
        ),
        if (_records.length > 1) ...[
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: filterItems.map((it) {
                final selected = _recordFilter == it.$1;
                return Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: ChoiceChip(
                    label: Text(
                      it.$2,
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? Colors.white : const Color(0xFF1A1A1A),
                      ),
                    ),
                    selected: selected,
                    selectedColor: const Color(0xFF00A898),
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: selected ? const Color(0xFF00A898) : const Color(0xFFDDE3E6),
                    ),
                    onSelected: (_) => setState(() => _recordFilter = it.$1),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
        const SizedBox(height: 10),

        if (_recordsError != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFEDCBC4)),
            ),
            child: Column(
              children: [
                const Icon(Icons.cloud_off_rounded, size: 32, color: Color(0xFFB91C1C)),
                const SizedBox(height: 8),
                Text(
                  _recordsError!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF923F29),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _loadState,
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('تلاش مجدد', style: TextStyle(fontFamily: 'Vazirmatn', fontSize: 12)),
                ),
              ],
            ),
          ),
        ] else if (visibleRecords.isEmpty) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFDCE8EF)),
            ),
            child: Column(
              children: [
                const Icon(Icons.description_outlined, size: 36, color: Color(0xFF72947B)),
                const SizedBox(height: 8),
                Text(
                  _records.isEmpty ? 'هنوز چیزی ارسال نکرده‌اید' : 'موردی در این وضعیت یافت نشد',
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _records.isEmpty
                      ? 'نتیجهٔ هر فعالیت و پاسخ آن در اینجا ثبت می‌شود.'
                      : 'فیلتر «همه» را انتخاب کنید.',
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11.5,
                    color: Color(0xFF5A6570),
                  ),
                ),
              ],
            ),
          ),
        ] else ...[
          Column(
            children: visibleRecords.map((r) {
              return InkWell(
                onTap: () => _showRecordDetailDialog(r),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 9),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFDDE3E6)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x05000000),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.description_outlined, size: 22, color: Color(0xFF00A898)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              r.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1A1A1A),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  _kindLabel(r.kind),
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 10.5,
                                    color: Color(0xFF5A6570),
                                  ),
                                ),
                                _buildStatusBadge(r.status),
                                if (r.hasAttachment)
                                  const Icon(Icons.attach_file_rounded, size: 13, color: Color(0xFF00A898)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_left, size: 18, color: Color(0xFF8DA3A6)),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }
}
