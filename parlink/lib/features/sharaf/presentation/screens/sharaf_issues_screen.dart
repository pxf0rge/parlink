import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_issue_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_record_model.dart';
import 'package:parlink/features/sharaf/data/repositories/sharaf_repository_impl.dart';
import 'package:parlink/features/sharaf/domain/entities/sharaf_role.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_auth_cubit.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_home_cubit.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_form_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_issue_detail_screen.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_back_header.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_issue_card.dart';

/// صفحهٔ مسائل مرتبط در پارلینک شرف
/// متصل به اندپوینت‌های واقعی مسائل راهبردی، پیشنهاد مسئله و وضعیت همکاری کاربر
class SharafIssuesScreen extends StatefulWidget {
  final SharafRepository? repository;
  final bool useSafeArea;

  const SharafIssuesScreen({
    super.key,
    this.repository,
    this.useSafeArea = true,
  });

  @override
  State<SharafIssuesScreen> createState() => _SharafIssuesScreenState();
}

class _SharafIssuesScreenState extends State<SharafIssuesScreen> {
  late final SharafRepository _repo;
  final TextEditingController _searchController = TextEditingController();
  List<SharafIssueModel> _issues = [];
  List<SharafRecordModel> _myProposals = [];
  bool _isLoading = true;
  String? _error;
  String _searchQuery = '';
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? SharafRepositoryImpl();
    _loadData();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData({bool serverSearch = false}) async {
    if (!serverSearch) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }

    try {
      final repo = _repo;
      final List<SharafIssueModel> list;
      if (repo is SharafRepositoryImpl && _searchQuery.isNotEmpty && serverSearch) {
        list = await repo.fetchStrategicIssues(search: _searchQuery);
      } else {
        list = await repo.getStrategicIssues();
      }

      List<SharafRecordModel> proposals = const [];
      try {
        if (repo is SharafRepositoryImpl) {
          proposals = await repo.fetchMyIssueProposals();
        } else {
          final records = await repo.getMyRecords();
          proposals = records.where((r) => r.kind == 'issue').toList();
        }
      } catch (_) {
        // در حالت مهمان یا خطای غیرحیاتی، لیست مسائل اصلی همچنان نمایش داده می‌شود
      }

      if (mounted) {
        setState(() {
          _issues = list;
          _myProposals = proposals;
          _isLoading = false;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'خطا در دریافت مسائل مرتبط از سرور: $e';
          _isLoading = false;
        });
      }
    }
  }

  void _onSearchChanged(String val) {
    final trimmed = val.trim();
    setState(() => _searchQuery = trimmed);

    _searchDebounce?.cancel();
    if (_repo is SharafRepositoryImpl) {
      _searchDebounce = Timer(const Duration(milliseconds: 350), () {
        if (mounted) {
          _loadData(serverSearch: trimmed.isNotEmpty);
        }
      });
    }
  }

  List<SharafIssueModel> get _filteredIssues {
    if (_searchQuery.isEmpty) return _issues;
    return _issues.where((i) {
      return i.titleFa.contains(_searchQuery) ||
          i.commissionName.contains(_searchQuery) ||
          (i.summaryFa?.contains(_searchQuery) ?? false) ||
          (i.descriptionFa?.contains(_searchQuery) ?? false) ||
          i.skills.any((s) => s.contains(_searchQuery));
    }).toList();
  }

  String _getRoleReason(String roleId) {
    return switch (roleId) {
      'university_prof' || 'academia' => 'پژوهش و شواهد لازم برای تصمیم',
      'young_innovator' || 'innovation' => 'فرصت سنجش راهکار در مقیاس محدود',
      'specialist' || 'expert' => 'تجربهٔ اجرایی و شناخت موانع',
      'civic_lead' || 'ngo' => 'مشاهده و شناخت نیازهای محلی',
      'student' || 'school' => 'فعالیت کوتاه با خروجی روشن',
      'press_rep' || 'media' => 'پرسش دربارهٔ منابع و مسئولیت‌ها',
      'mp_rep' || 'mp_office' => 'پیگیری نظارتی و تلفیق قانون‌گذاری',
      _ => 'پژوهش و شواهد لازم برای تصمیم',
    };
  }

  Future<void> _openProposeIssueForm() async {
    final anchorIssueId = _issues.isNotEmpty ? _issues.first.id : 'water';
    final changed = await SharafNav.push<bool>(
      context,
      SharafFormScreen(
        kind: 'issue',
        issueId: anchorIssueId,
        issueTitle: 'پیشنهاد یک مسئله',
        returnToPreviousOnSubmit: true,
        repository: _repo,
      ),
    );
    if (changed == true && mounted) {
      await _loadData();
    }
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
    final SharafRole role = authState is SharafAuthenticated ? authState.role : SharafRole.officialRoles.first;

    final roleReason = _getRoleReason(role.id);

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFECF6F5),
        body: SafeArea(
          top: widget.useSafeArea,
          bottom: false,
          child: RefreshIndicator(
            onRefresh: () => _loadData(serverSearch: _searchQuery.isNotEmpty),
            color: const Color(0xFF00A898),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // بخش خط بازگشت (عنوان راست و فلش چپ)
                  SharafBackHeader(
                    title: 'مسائل مرتبط',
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
                  const SizedBox(height: 14),

                  // فیلد جستجو در موضوع‌ها
                  TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 13,
                      color: Color(0xFF1A1A1A),
                    ),
                    decoration: InputDecoration(
                      hintText: 'جستجو در موضوع‌ها...',
                      hintStyle: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 12.5,
                        color: Color(0xFF8F9F9C),
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                _onSearchChanged('');
                              },
                              icon: const Icon(Icons.close_rounded, size: 18, color: Color(0xFF5A6570)),
                            )
                          : null,
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFDDE3E6)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFFDDE3E6)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: Color(0xFF00A898), width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // کارت‌های مسائل مرتبط
                  if (_isLoading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: CircularProgressIndicator(color: Color(0xFF00A898)),
                      ),
                    )
                  else if (_error != null && _issues.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFFECACA)),
                      ),
                      child: Column(
                        children: [
                          const Icon(Icons.cloud_off_rounded, size: 36, color: Color(0xFFDC2626)),
                          const SizedBox(height: 8),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 12.5,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () => _loadData(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF00A898),
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('تلاش مجدد', style: TextStyle(fontFamily: 'Vazirmatn')),
                          ),
                        ],
                      ),
                    )
                  else if (_filteredIssues.isEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 36),
                      alignment: Alignment.center,
                      child: const Column(
                        children: [
                          Text(
                            'موضوعی پیدا نشد',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A1A1A),
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'عبارت کوتاه‌تری جستجو کنید.',
                            style: TextStyle(
                              fontFamily: 'Vazirmatn',
                              fontSize: 11.5,
                              color: Color(0xFF5A6570),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ..._filteredIssues.map((issue) {
                      return SharafIssueCard(
                        issue: issue,
                        roleReason: roleReason,
                        onTap: () async {
                          await SharafNav.push(
                            context,
                            SharafIssueDetailScreen(
                              issueId: issue.id,
                              initialIssue: issue,
                              repository: _repo,
                            ),
                          );
                          if (mounted) {
                            _loadData(serverSearch: _searchQuery.isNotEmpty);
                          }
                        },
                      );
                    }),

                  // پیشنهادهای مسئله ثبت‌شده توسط خود کاربر (در صورت وجود)
                  if (!_isLoading && _myProposals.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    const Text(
                      'پیشنهادهای مسئلهٔ من',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._myProposals.map(_buildProposalCard),
                  ],

                  // بخش پایین مطابق پارلینک شرف: موضوعی برای طرح در شبکه دارید؟ + پیشنهاد یک مسئله
                  const SizedBox(height: 14),
                  const Text(
                    'موضوعی برای طرح در شبکه دارید؟',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton(
                      onPressed: _openProposeIssueForm,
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
                        'پیشنهاد یک مسئله',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF00A898),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProposalCard(SharafRecordModel rec) {
    final category = rec.fieldsData['category']?.toString().trim();
    final publishedIssueId = rec.fieldsData['published_issue_id']?.toString().trim();
    final latestFeedback = rec.feedbacks.isNotEmpty ? rec.feedbacks.last.feedbackText : null;
    final (statusLabel, bgColor, fgColor) = switch (rec.status) {
      'draft' => ('پیش‌نویس', const Color(0xFFF3F4F6), const Color(0xFF4B5563)),
      'revise_requested' => ('نیازمند اصلاح', const Color(0xFFFEF2F2), const Color(0xFFB91C1C)),
      'approved' || 'packet_ready' => (
          publishedIssueId != null && publishedIssueId.isNotEmpty ? 'منتشرشده در شبکه' : 'تأییدشده',
          const Color(0xFFE6F4F0),
          const Color(0xFF00A898),
        ),
      'archived' => ('بایگانی‌شده', const Color(0xFFF3F4F6), const Color(0xFF6B7280)),
      _ => ('در انتظار بررسی', const Color(0xFFFFF8E6), const Color(0xFF92400E)),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDCECE3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  rec.title,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Text(
                  statusLabel,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: fgColor,
                  ),
                ),
              ),
            ],
          ),
          if (category != null && category.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'حوزه: $category',
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11,
                color: Color(0xFF6A807B),
              ),
            ),
          ],
          if (latestFeedback != null && latestFeedback.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'بازخورد دبیرخانه: $latestFeedback',
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11.5,
                color: Color(0xFF334E45),
              ),
            ),
          ],
          if (rec.canEdit) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () async {
                  final updated = await SharafNav.push<bool>(
                    context,
                    SharafFormScreen(
                      kind: 'issue',
                      issueId: rec.issueId,
                      editingRecord: rec,
                      returnToPreviousOnSubmit: true,
                      repository: _repo,
                    ),
                  );
                  if (updated == true && mounted) {
                    _loadData();
                  }
                },
                child: Text(
                  rec.isDraft ? 'ادامه و ارسال پیشنهاد' : 'ویرایش و ارسال نسخه جدید',
                  style: const TextStyle(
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
}
