import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_record_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_workgroup_model.dart';
import 'package:parlink/features/sharaf/data/repositories/sharaf_repository_impl.dart';
import 'package:parlink/features/sharaf/domain/entities/sharaf_role.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_auth_cubit.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_collaborations_screen.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_form_screen.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_back_header.dart';

/// فضای همکاری تخصصی یک مسئله و کارگروه (متصل به نمای کلی، اعضا، گفت‌وگو و خروجی‌ها)
class SharafWorkspaceScreen extends StatefulWidget {
  final String issueId;
  final SharafRepository? repository;
  final bool isJoined;

  const SharafWorkspaceScreen({
    super.key,
    this.issueId = 'water',
    this.repository,
    this.isJoined = true,
  });

  @override
  State<SharafWorkspaceScreen> createState() => _SharafWorkspaceScreenState();
}

class _SharafWorkspaceScreenState extends State<SharafWorkspaceScreen> {
  late final SharafRepository _repo;
  final TextEditingController _msgController = TextEditingController();

  late bool _joined;
  bool _isLoading = true;
  List<SharafRecordModel> _records = const [];
  List<SharafWorkgroupModel> _workgroups = const [];
  int _selectedWorkgroupIndex = 0;

  String _issueTitle = 'کارگروه همکاری تخصصی';
  String _commissionName = '';
  String _leadName = 'دبیر کارگروه';

  List<Map<String, dynamic>> _members = const [];
  List<Map<String, dynamic>> _groupOutputs = const [];
  int _acceptedMembersCount = 0;
  int _totalOutputsCount = 0;

  // Live messages list
  final List<Map<String, String>> _messages = [];
  Timer? _pollTimer;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _joined = widget.isJoined;
    _repo = widget.repository ?? SharafRepositoryImpl();
    _loadData();
    _startPolling();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _msgController.dispose();
    super.dispose();
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(milliseconds: 3500), (_) {
      if (mounted && _joined) {
        _silentPollMessages();
      }
    });
  }

  Future<void> _silentPollMessages() async {
    try {
      final msgs = await _repo.getWorkspaceMessages(widget.issueId);
      if (!mounted) return;
      final newMessages = msgs.map(_normalizeMessage).toList();

      if (_hasMessageDifference(newMessages, _messages)) {
        setState(() {
          _messages.clear();
          _messages.addAll(newMessages);
        });
      }
    } catch (_) {
      // اختلال موقت در همگام‌سازی پس‌زمینه مزاحم کار کاربر نمی‌شود
    }
  }

  Map<String, String> _normalizeMessage(Map<String, dynamic> m) {
    return {
      'id': m['id']?.toString() ?? '',
      'user_id': m['user_id']?.toString() ?? '',
      'author': m['author_name']?.toString() ?? 'همکار',
      'role': m['author_role']?.toString() ?? '',
      'text': m['message_text']?.toString() ?? '',
      'time': m['time']?.toString() ?? '',
      'status': 'delivered',
    };
  }

  bool _hasMessageDifference(
    List<Map<String, String>> a,
    List<Map<String, String>> b,
  ) {
    if (a.length != b.length) return true;
    for (int i = 0; i < a.length; i++) {
      if (a[i]['text'] != b[i]['text'] ||
          a[i]['time'] != b[i]['time'] ||
          a[i]['id'] != b[i]['id'] ||
          a[i]['author'] != b[i]['author']) {
        return true;
      }
    }
    return false;
  }

  Future<void> _loadData() async {
    if (mounted) {
      setState(() => _isLoading = true);
    }

    List<SharafRecordModel> myRecords = _records;
    String issueTitle = _issueTitle;
    String commissionName = _commissionName;
    List<SharafWorkgroupModel> workgroups = _workgroups;
    String? userJoinStatus;
    List<Map<String, dynamic>> members = _members;
    List<Map<String, dynamic>> groupOutputs = _groupOutputs;
    int acceptedMembersCount = _acceptedMembersCount;
    int totalOutputsCount = _totalOutputsCount;
    List<Map<String, String>> fetchedMsgs = List<Map<String, String>>.from(_messages);

    await Future.wait([
      () async {
        try {
          final list = await _repo.getMyRecords();
          myRecords = list.where((r) => r.issueId == widget.issueId).toList();
        } catch (_) {}
      }(),
      () async {
        try {
          final detail = await _repo.getIssueDetail(widget.issueId);
          if (detail.issue.titleFa.isNotEmpty) {
            issueTitle = detail.issue.titleFa;
          }
          if (detail.issue.commissionName.isNotEmpty) {
            commissionName = detail.issue.commissionName;
          }
          if (detail.workgroups.isNotEmpty) {
            workgroups = detail.workgroups;
          }
          userJoinStatus = detail.userJoinStatus;
        } catch (_) {}
      }(),
      () async {
        try {
          final overview = await _repo.getWorkspaceOverview(widget.issueId);
          final ovIssue = overview['issue'];
          if (ovIssue is Map) {
            final t = ovIssue['title_fa']?.toString().trim() ?? '';
            if (t.isNotEmpty) issueTitle = t;
            final c = ovIssue['commission_name']?.toString().trim() ?? '';
            if (c.isNotEmpty) commissionName = c;
          }
          final rawWgs = overview['workgroups'];
          if (workgroups.isEmpty && rawWgs is List) {
            workgroups = rawWgs
                .whereType<Map>()
                .map((w) => SharafWorkgroupModel.fromJson(Map<String, dynamic>.from(w)))
                .toList();
          }
          final rawMembers = overview['members'];
          if (rawMembers is List) {
            members = rawMembers
                .whereType<Map>()
                .map((m) => Map<String, dynamic>.from(m))
                .toList();
          }
          final rawOutputs = overview['recent_outputs'];
          if (rawOutputs is List) {
            groupOutputs = rawOutputs
                .whereType<Map>()
                .map((o) => Map<String, dynamic>.from(o))
                .toList();
          }
          final stats = overview['stats'];
          if (stats is Map) {
            acceptedMembersCount = int.tryParse(
                  stats['accepted_members_count']?.toString() ?? '0',
                ) ??
                members.where((m) => m['join_status'] == 'accepted').length;
            totalOutputsCount = int.tryParse(
                  stats['total_outputs_count']?.toString() ?? '0',
                ) ??
                groupOutputs.length;
          } else {
            acceptedMembersCount =
                members.where((m) => m['join_status'] == 'accepted').length;
            totalOutputsCount = groupOutputs.length;
          }
        } catch (_) {
          // سازگاری با مخازن تست که هنوز overview را شبیه‌سازی نکرده‌اند
        }
      }(),
      () async {
        try {
          final msgs = await _repo.getWorkspaceMessages(widget.issueId);
          fetchedMsgs = msgs.map(_normalizeMessage).toList();
        } catch (_) {}
      }(),
    ]);

    if (!mounted) return;

    final resolvedJoined = widget.isJoined ||
        userJoinStatus == 'accepted' ||
        userJoinStatus == 'pending';

    final safeWgIdx = workgroups.isNotEmpty
        ? _selectedWorkgroupIndex.clamp(0, workgroups.length - 1)
        : 0;
    final activeLead = workgroups.isNotEmpty
        ? workgroups[safeWgIdx].leadName
        : 'دبیر کارگروه';

    setState(() {
      _joined = resolvedJoined;
      _records = myRecords;
      _issueTitle = issueTitle;
      _commissionName = commissionName;
      _workgroups = workgroups;
      _selectedWorkgroupIndex = safeWgIdx;
      _leadName = activeLead;
      _members = members;
      _groupOutputs = groupOutputs;
      _acceptedMembersCount = acceptedMembersCount;
      _totalOutputsCount = totalOutputsCount;
      _messages
        ..clear()
        ..addAll(fetchedMsgs);
      _isLoading = false;
    });
  }

  Future<void> _sendMessage() async {
    final text = _msgController.text.trim();
    if (text.isEmpty || _isSending) return;

    final now = DateTime.now();
    final timeStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    setState(() {
      _isSending = true;
      _messages.add({
        'id': 'pending_${now.millisecondsSinceEpoch}',
        'author': 'من',
        'role': 'عضو کارگروه',
        'text': text,
        'time': timeStr,
        'status': 'sending',
        'is_mine': 'true',
      });
      _msgController.clear();
    });

    try {
      await _repo.sendWorkspaceMessage(widget.issueId, text);
      if (mounted) {
        setState(() {
          final idx = _messages.indexWhere(
            (m) => m['text'] == text && m['status'] == 'sending',
          );
          if (idx != -1) {
            _messages[idx]['status'] = 'delivered';
          }
          _isSending = false;
        });
      }
      await _silentPollMessages();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('پیام شما با موفقیت در فضای همکاری ثبت شد.'),
            backgroundColor: Color(0xFF00A898),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.removeWhere(
          (m) => m['text'] == text && m['status'] == 'sending',
        );
        _msgController.text = text;
        _isSending = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('ارسال پیام با خطا مواجه شد: $e'),
          backgroundColor: const Color(0xFFB91C1C),
        ),
      );
    }
  }

  String _getRoleTask(String roleId) {
    final role = SharafRole.findById(roleId);
    if (role.taskFa.isNotEmpty) {
      return role.taskFa;
    }
    switch (role.id) {
      case 'university_prof':
        return 'ارائهٔ یافته‌های پژوهشی مرتبط، نقد شواهد و پیشنهاد گزینه‌های سیاستی.';
      case 'young_innovator':
        return 'پیشنهاد راهکار فناورانه یا اجرای آزمایشی محدود برای سنجش اثر در شرایط واقعی.';
      case 'specialist':
        return 'ثبت تجربه‌های کاربردی، موانع اجرایی و پیشنهاد اصلاح فرایندها.';
      case 'civic_lead':
        return 'گزارش مشاهده‌های میدانی، دغدغه‌های محلی و تسهیل گفتگوی عمومی.';
      case 'student':
        return 'خلاصه‌سازی اسناد، مقایسهٔ رویکردها و طرح پرسش‌های دقیق دربارهٔ شواهد.';
      case 'press_rep':
        return 'تنظیم گزارش‌های مستند، پرسشگری و ارزیابی شواهد برای اطلاع‌رسانی عمومی.';
      case 'mp_rep':
        return 'جمع‌بندی یافته‌های کارگروه، طرح استعلام نظارتی و پیگیری تلفیق قانون‌گذاری.';
      default:
        return 'همکاری تخصصی در تحلیل مسئله، ارائهٔ راهکار و بازبینی خروجی‌ها.';
    }
  }

  @override
  Widget build(BuildContext context) {
    String roleId = 'university_prof';
    String fullName = 'کاربر متخصص';
    int currentUserId = 0;

    try {
      final authCubit = BlocProvider.of<SharafAuthCubit>(context, listen: false);
      if (authCubit.state is SharafAuthenticated) {
        final authUser = (authCubit.state as SharafAuthenticated).user;
        roleId = authUser.roleId;
        currentUserId = authUser.id;
        if (authUser.fullName.isNotEmpty) {
          fullName = authUser.fullName;
        }
      }
    } catch (_) {}

    final taskText = _getRoleTask(roleId);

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
                  onRefresh: _loadData,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildBackHeader(context, 'فضای همکاری'),
                        const SizedBox(height: 8),

                        if (!_joined)
                          _buildNotJoinedCard()
                        else ...[
                          _buildMainGroupCard(taskText),
                          const SizedBox(height: 20),

                          _buildSectionTitle('اعضای کارگروه'),
                          const SizedBox(height: 8),
                          _buildMembersCard(),
                          const SizedBox(height: 20),

                          _buildSectionTitle('گفتگوی این همکاری'),
                          const SizedBox(height: 8),
                          _buildDiscussionCard(fullName, currentUserId),
                          const SizedBox(height: 20),

                          _buildSectionTitle('خروجی‌های من'),
                          const SizedBox(height: 8),
                          _buildOutputsCard(),

                          if (_groupOutputs.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            _buildSectionTitle('برون‌دادهای ثبت‌شده کارگروه'),
                            const SizedBox(height: 8),
                            _buildGroupOutputsCard(),
                          ],
                        ],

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

  Widget _buildNotJoinedCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFD6EBE4)),
      ),
      child: Column(
        children: [
          const Icon(Icons.group_outlined, size: 48, color: Color(0xFF8A939C)),
          const SizedBox(height: 12),
          const Text(
            'ابتدا به همکاری بپیوندید',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F1E19),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'دعوت را بپذیرید یا برای مسئله اعلام آمادگی کنید.',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              color: Color(0xFF4B635A),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              SharafNav.push(
                context,
                SharafCollaborationsScreen(repository: _repo),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00A898),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text(
              'دیدن دعوت',
              style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainGroupCard(String taskText) {
    final activeWg = _workgroups.isNotEmpty
        ? _workgroups[_selectedWorkgroupIndex.clamp(0, _workgroups.length - 1)]
        : null;
    final activeLead = activeWg?.leadName ?? _leadName;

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
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F6F1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'گروه محدود به اعضای پذیرفته‌شده',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0D5C4A),
                  ),
                ),
              ),
              if (_commissionName.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _commissionName,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 11,
                      color: Color(0xFF374151),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            _issueTitle,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 19,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0F1E19),
            ),
          ),
          if (activeWg != null) ...[
            const SizedBox(height: 4),
            Text(
              activeWg.nameFa,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Color(0xFF00A898),
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            'مسئول پیگیری: $activeLead · $_acceptedMembersCount عضو پذیرفته‌شده · $_totalOutputsCount خروجی ثبت‌شده',
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              color: Color(0xFF5A6570),
            ),
          ),
          if (_workgroups.length > 1) ...[
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(_workgroups.length, (i) {
                  final wg = _workgroups[i];
                  final isSel = i == _selectedWorkgroupIndex;
                  return Padding(
                    padding: EdgeInsets.only(left: i == _workgroups.length - 1 ? 0 : 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () {
                        setState(() {
                          _selectedWorkgroupIndex = i;
                          if (wg.leadName.isNotEmpty) {
                            _leadName = wg.leadName;
                          }
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                        decoration: BoxDecoration(
                          color: isSel ? const Color(0xFF00A898) : const Color(0xFFF6FAF8),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isSel ? const Color(0xFF00A898) : const Color(0xFFD6EBE4),
                          ),
                        ),
                        child: Text(
                          wg.nameFa,
                          style: TextStyle(
                            fontFamily: 'Vazirmatn',
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: isSel ? Colors.white : const Color(0xFF1A1A1A),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(color: Color(0xFFE5EFEA), height: 1),
          ),
          const Text(
            'فعالیت شما',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F1E19),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            taskText,
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              height: 1.55,
              color: Color(0xFF334E45),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () {
                SharafNav.push(
                  context,
                  SharafFormScreen(
                    kind: 'output',
                    issueId: widget.issueId,
                    issueTitle: _issueTitle,
                    repository: _repo,
                  ),
                ).then((_) => _loadData());
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00A898),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text(
                'آماده‌کردن و ارسال نتیجه',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Center(
            child: Text(
              'نتیجه ابتدا توسط مسئول گروه بررسی می‌شود.',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11.5,
                color: Color(0xFF8A939C),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontFamily: 'Vazirmatn',
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: Color(0xFF0F1E19),
      ),
    );
  }

  Widget _buildMembersCard() {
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
          Row(
            children: [
              const Icon(Iconsax.teacher_copy, size: 18, color: Color(0xFF00A898)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '$_leadName · مسئول و دبیر کارگروه',
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F1E19),
                  ),
                ),
              ),
            ],
          ),
          if (_members.isEmpty) ...[
            const SizedBox(height: 8),
            const Text(
              'همکاران پذیرفته‌شده این کارگروه پس از تأیید عضویت توسط دبیر در این بخش نمایش داده می‌شوند.',
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11.5,
                height: 1.55,
                color: Color(0xFF8A939C),
              ),
            ),
          ] else ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(color: Color(0xFFE5EFEA), height: 1),
            ),
            ..._members.map((m) {
              final name = m['full_name']?.toString() ?? 'همکار';
              final roleTitle = m['role_title']?.toString() ?? '';
              final org = m['organization']?.toString() ?? '';
              final isAccepted = m['join_status'] == 'accepted';
              final isMe = m['is_me'] == true;
              final metaParts = <String>[
                if (roleTitle.isNotEmpty) roleTitle,
                if (org.isNotEmpty) org,
              ];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: isAccepted
                          ? const Color(0xFFE8F6F1)
                          : const Color(0xFFFEF3C7),
                      child: Text(
                        name.trim().isNotEmpty
                            ? String.fromCharCode(name.trim().runes.first)
                            : '؟',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: isAccepted
                              ? const Color(0xFF0D5C4A)
                              : const Color(0xFF92400E),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  isMe ? '$name (شما)' : name,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0F1E19),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (metaParts.isNotEmpty)
                            Text(
                              metaParts.join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 11,
                                color: Color(0xFF5A6570),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isAccepted
                            ? const Color(0xFFE8F6F1)
                            : const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isAccepted ? 'عضو فعال' : 'در انتظار تأیید',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: isAccepted
                              ? const Color(0xFF0D5C4A)
                              : const Color(0xFF92400E),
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

  Widget _buildDiscussionCard(String userName, int currentUserId) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFD6EBE4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Text(
                  'پیام‌های کارگروه',
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F1E19),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F6F1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFBCE1D4)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Color(0xFF00A898),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Text(
                      'زنده • همگام‌سازی لحظه‌ای',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF00A898),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          if (_messages.isEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF6FAF8),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFD6EBE4)),
              ),
              child: Text(
                'هنوز پیامی در گفتگوی «$_issueTitle» ثبت نشده است. نخستین دیدگاه یا هماهنگی کارگروه را ثبت کنید.',
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 12,
                  color: Color(0xFF527066),
                  height: 1.55,
                ),
              ),
            )
          else
            ..._messages.map((m) {
              final msgUid = int.tryParse(m['user_id'] ?? '') ?? 0;
              final isMine = (currentUserId > 0 && msgUid == currentUserId) ||
                  m['author'] == 'من' ||
                  m['author'] == userName ||
                  m['is_mine'] == 'true';
              final author = isMine
                  ? 'من'
                  : (m['author']?.isNotEmpty == true ? m['author']! : 'همکار');
              final role = m['role']?.isNotEmpty == true ? ' (${m['role']})' : '';
              final time = m['time']?.isNotEmpty == true ? m['time']! : '';
              final isDelivered = m['status'] != 'sending';

              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isMine
                        ? const Color(0xFFF0FDF8)
                        : const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isMine
                          ? const Color(0xFFC7EBDD)
                          : const Color(0xFFE5E7EB),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              '$author$role',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Vazirmatn',
                                fontSize: 11,
                                fontWeight:
                                    isMine ? FontWeight.w800 : FontWeight.w600,
                                color: isMine
                                    ? const Color(0xFF00A898)
                                    : const Color(0xFF6B7280),
                              ),
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (time.isNotEmpty) ...[
                                Text(
                                  time,
                                  style: const TextStyle(
                                    fontFamily: 'Vazirmatn',
                                    fontSize: 10.5,
                                    color: Color(0xFF9CA3AF),
                                  ),
                                ),
                                const SizedBox(width: 4),
                              ],
                              if (isMine)
                                Icon(
                                  isDelivered
                                      ? Icons.done_all_rounded
                                      : Icons.access_time_rounded,
                                  size: 14,
                                  color: isDelivered
                                      ? const Color(0xFF00A898)
                                      : const Color(0xFF9CA3AF),
                                ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        m['text'] ?? '',
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 12.5,
                          color: Color(0xFF1F2937),
                          height: 1.45,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),

          const SizedBox(height: 8),
          const Text(
            'پیام به گروه',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF4B635A),
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _msgController,
            maxLines: 2,
            style: const TextStyle(fontFamily: 'Vazirmatn', fontSize: 13),
            decoration: InputDecoration(
              hintText: 'پیامی برای اعضای گروه بنویسید...',
              hintStyle: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 12.5,
                color: Color(0xFF9CA3AF),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              filled: true,
              fillColor: const Color(0xFFFAFAFA),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFD6EBE4)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Color(0xFFD6EBE4)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    const BorderSide(color: Color(0xFF00A898), width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: _isSending ? null : _sendMessage,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF00A898),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            child: _isSending
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Text(
                    'ارسال پیام به کارگروه',
                    style: TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildOutputsCard() {
    if (_records.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFD6EBE4)),
        ),
        child: const Center(
          child: Text(
            'هنوز نتیجه‌ای برای این مسئله ارسال نکرده‌اید.',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 12.5,
              color: Color(0xFF5A6570),
            ),
          ),
        ),
      );
    }

    return Column(
      children: _records.map((r) {
        final statusLabel = r.isDraft
            ? 'پیش‌نویس (ارسال‌نشده)'
            : r.isApproved
                ? 'مشارکت تأییدشده'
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
                kind: r.kind,
                editingRecord: r,
                issueId: widget.issueId,
                issueTitle: r.issueTitle ?? _issueTitle,
                repository: _repo,
              ),
            ).then((_) => _loadData());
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
                        'نسخهٔ ${r.version} · $statusLabel',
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
                            const Icon(
                              Icons.attach_file_rounded,
                              size: 14,
                              color: Color(0xFF00A898),
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                r.attachmentName ?? 'سند پیوست',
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
                const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 14,
                  color: Color(0xFF8A939C),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildGroupOutputsCard() {
    return Column(
      children: _groupOutputs.map((out) {
        final title = out['title']?.toString() ?? '';
        final author = out['author_label']?.toString() ?? 'عضو کارگروه';
        final status = out['status']?.toString() ?? 'submitted';
        final version = out['version']?.toString() ?? '1';
        final statusFa = switch (status) {
          'packet_ready' => 'تلفیق‌شده در بسته مجلس',
          'approved' => 'تأیید کارگروه',
          'reviewing' => 'در حال داوری',
          _ => 'ارسال‌شده',
        };
        final isReady = status == 'approved' || status == 'packet_ready';

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isReady ? const Color(0xFFA7F3D0) : const Color(0xFFD6EBE4),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F1E19),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$author · نسخهٔ $version',
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        fontSize: 11,
                        color: Color(0xFF5A6570),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isReady ? const Color(0xFFE8F6F1) : const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  statusFa,
                  style: TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: isReady
                        ? const Color(0xFF0D5C4A)
                        : const Color(0xFF1D4ED8),
                  ),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
