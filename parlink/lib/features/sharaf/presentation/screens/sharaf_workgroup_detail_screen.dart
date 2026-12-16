import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_workgroup_management_models.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_workgroup_model.dart';
import 'package:parlink/features/sharaf/data/repositories/sharaf_repository_impl.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_workgroup_cubit.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_back_header.dart';

class SharafWorkgroupDetailScreen extends StatefulWidget {
  final int workgroupId;
  final SharafRepository? repository;
  final SharafWorkgroupCubit? cubit;

  const SharafWorkgroupDetailScreen({
    super.key,
    required this.workgroupId,
    this.repository,
    this.cubit,
  });

  @override
  State<SharafWorkgroupDetailScreen> createState() =>
      _SharafWorkgroupDetailScreenState();
}

class _SharafWorkgroupDetailScreenState
    extends State<SharafWorkgroupDetailScreen> {
  late final SharafWorkgroupCubit _cubit;
  late final bool _ownsCubit;
  String _memberFilter = 'active';

  @override
  void initState() {
    super.initState();
    _ownsCubit = widget.cubit == null;
    _cubit =
        widget.cubit ??
        SharafWorkgroupCubit(widget.repository ?? SharafRepositoryImpl());
    _cubit.loadWorkgroupDetail(widget.workgroupId);
  }

  @override
  void dispose() {
    if (_ownsCubit) {
      _cubit.close();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: const Color(0xFFF6F8F7),
          body: SafeArea(
            child: BlocConsumer<SharafWorkgroupCubit, SharafWorkgroupState>(
              listener: (context, state) {
                if (state.detailError != null &&
                    state.detailError!.isNotEmpty &&
                    state.selectedWorkgroup != null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(state.detailError!),
                      backgroundColor: const Color(0xFFB91C1C),
                    ),
                  );
                }
              },
              builder: (context, state) {
                final wg = state.selectedWorkgroup;
                return Column(
                  children: [
                    SharafBackHeader(
                      title: wg?.nameFa ?? 'جزئیات کارگروه',
                      onBack: () => Navigator.of(context).maybePop(),
                    ),
                    if (state.isMutating)
                      const LinearProgressIndicator(
                        minHeight: 2,
                        color: Color(0xFF0A6856),
                      ),
                    Expanded(
                      child: state.isDetailLoading && wg == null
                          ? const Center(child: CircularProgressIndicator())
                          : (state.detailError != null && wg == null)
                          ? Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    state.detailError!,
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 12),
                                  ElevatedButton(
                                    onPressed: () => _cubit.loadWorkgroupDetail(
                                      widget.workgroupId,
                                    ),
                                    child: const Text('تلاش مجدد'),
                                  ),
                                ],
                              ),
                            )
                          : wg == null
                          ? const SizedBox.shrink()
                          : _buildContent(wg, state),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(SharafWorkgroupModel wg, SharafWorkgroupState state) {
    final canLeave = wg.isMemberActive && wg.myWorkgroupRole != 'lead';
    final canManage = state.canManageSelected;

    return DefaultTabController(
      length: canManage ? 4 : 2,
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'سرگروه فعلی: ${wg.leadName}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: wg.isActive
                            ? const Color(0xFFD1FAE5)
                            : const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        wg.isActive ? 'فعال' : 'بایگانی‌شده',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: wg.isActive
                              ? const Color(0xFF065F46)
                              : const Color(0xFF475569),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${wg.activeMembersCount} عضو فعال · وضعیت شما: ${_membershipLabel(wg.myMembershipStatus)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (canLeave)
                      OutlinedButton.icon(
                        onPressed: state.isMutating
                            ? null
                            : () => _confirmLeave(wg),
                        icon: const Icon(
                          Iconsax.logout,
                          size: 16,
                          color: Color(0xFFB91C1C),
                        ),
                        label: const Text(
                          'خروج از کارگروه',
                          style: TextStyle(color: Color(0xFFB91C1C)),
                        ),
                      ),
                    if (canManage) ...[
                      OutlinedButton.icon(
                        onPressed: state.isMutating
                            ? null
                            : () => _showEditWorkgroupDialog(wg),
                        icon: const Icon(Iconsax.edit_2, size: 16),
                        label: const Text('ویرایش مشخصات'),
                      ),
                      OutlinedButton.icon(
                        onPressed: state.isMutating
                            ? null
                            : () => _showTransferLeadershipDialog(
                                wg,
                                state.members,
                              ),
                        icon: const Icon(Iconsax.user_tick, size: 16),
                        label: const Text('انتقال سرگروهی'),
                      ),
                      OutlinedButton.icon(
                        onPressed: state.isMutating
                            ? null
                            : () => _confirmLifecycleToggle(wg),
                        icon: Icon(
                          wg.isActive ? Iconsax.archive : Iconsax.refresh,
                          size: 16,
                        ),
                        label: Text(
                          wg.isActive ? 'بایگانی کارگروه' : 'فعال‌سازی مجدد',
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          TabBar(
            labelColor: const Color(0xFF0A6856),
            unselectedLabelColor: const Color(0xFF64748B),
            indicatorColor: const Color(0xFF0A6856),
            isScrollable: true,
            tabs: [
              Tab(text: 'اعضا (${state.members.length})'),
              if (canManage)
                Tab(text: 'درخواست‌ها (${state.workgroupApplications.length})'),
              if (canManage)
                Tab(
                  text: 'دعوت‌نامه‌ها (${state.workgroupInvitations.length})',
                ),
              Tab(text: 'تاریخچه (${state.activity.length})'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                _buildMembersTab(wg, state),
                if (canManage) _buildApplicationsTab(wg, state),
                if (canManage) _buildInvitationsTab(wg, state),
                _buildActivityTab(wg, state),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityTab(
    SharafWorkgroupModel wg,
    SharafWorkgroupState state,
  ) {
    if (state.activity.isEmpty) {
      return const Center(
        child: Text(
          'هنوز رویدادی برای این کارگروه ثبت نشده یا دسترسی به تاریخچه فقط برای اعضای فعال مجاز است.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: state.activity.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, idx) {
        final item = state.activity[idx];
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              const Icon(Iconsax.clock, size: 18, color: Color(0xFF0A6856)),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.eventLabel,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'انجام‌دهنده: ${item.actorName ?? 'سیستم'}'
                      '${item.targetName != null ? ' · کاربر هدف: ${item.targetName}' : ''}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF475569),
                      ),
                    ),
                    if (item.createdAt.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        item.createdAt,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMembersTab(SharafWorkgroupModel wg, SharafWorkgroupState state) {
    return Column(
      children: [
        if (state.canManageSelected)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                const Text('فیلتر وضعیت:', style: TextStyle(fontSize: 12)),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: _memberFilter,
                  items: const [
                    DropdownMenuItem(value: 'active', child: Text('فعال')),
                    DropdownMenuItem(
                      value: 'suspended',
                      child: Text('تعلیق‌شده'),
                    ),
                    DropdownMenuItem(value: 'removed', child: Text('حذف‌شده')),
                    DropdownMenuItem(value: 'left', child: Text('خارج‌شده')),
                    DropdownMenuItem(value: 'all', child: Text('همه')),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => _memberFilter = v);
                    _cubit.loadWorkgroupDetail(
                      widget.workgroupId,
                      memberStatus: v,
                    );
                  },
                ),
              ],
            ),
          ),
        Expanded(
          child: state.members.isEmpty
              ? const Center(
                  child: Text(
                    'عضوی با این وضعیت وجود ندارد یا دسترسی مشاهده ندارید.',
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.members.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, idx) =>
                      _buildMemberCard(wg, state.members[idx], state),
                ),
        ),
      ],
    );
  }

  Widget _buildMemberCard(
    SharafWorkgroupModel wg,
    SharafWorkgroupMemberModel m,
    SharafWorkgroupState state,
  ) {
    final canActOnMember =
        state.canManageSelected && !m.isLead && m.userId != wg.leadUserId;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  m.displayName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'نقش: ${_roleLabel(m.workgroupRole)} · وضعیت: ${_membershipLabel(m.status)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          if (canActOnMember)
            PopupMenuButton<String>(
              enabled: !state.isMutating,
              onSelected: (action) => _handleMemberAction(wg, m, action),
              itemBuilder: (_) => [
                if (m.isActive) ...[
                  const PopupMenuItem(
                    value: 'role_reviewer',
                    child: Text('تغییر نقش به داور'),
                  ),
                  const PopupMenuItem(
                    value: 'role_member',
                    child: Text('تغییر نقش به عضو'),
                  ),
                  const PopupMenuItem(
                    value: 'role_observer',
                    child: Text('تغییر نقش به ناظر'),
                  ),
                  const PopupMenuItem(
                    value: 'suspend',
                    child: Text('تعلیق عضو'),
                  ),
                  const PopupMenuItem(
                    value: 'remove',
                    child: Text('حذف از کارگروه'),
                  ),
                ],
                if (m.isSuspended) ...[
                  const PopupMenuItem(
                    value: 'restore',
                    child: Text('رفع تعلیق'),
                  ),
                  const PopupMenuItem(
                    value: 'remove',
                    child: Text('حذف از کارگروه'),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildApplicationsTab(
    SharafWorkgroupModel wg,
    SharafWorkgroupState state,
  ) {
    if (state.workgroupApplications.isEmpty) {
      return const Center(child: Text('درخواست در انتظار بررسی وجود ندارد.'));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: state.workgroupApplications.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, idx) {
        final app = state.workgroupApplications[idx];
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                app.fullName ?? 'کاربر #${app.userId}',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (app.message != null && app.message!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  app.message!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
              if (app.isPending) ...[
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: state.isMutating
                          ? null
                          : () => _showRejectDialog(wg.id, app.id),
                      child: const Text('رد'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: state.isMutating
                          ? null
                          : () => _cubit.approveApplication(wg.id, app.id),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0A6856),
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('تایید عضویت'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildInvitationsTab(
    SharafWorkgroupModel wg,
    SharafWorkgroupState state,
  ) {
    return Column(
      children: [
        if (wg.isActive)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ElevatedButton.icon(
                onPressed: state.isMutating
                    ? null
                    : () => _showCreateInvitationDialog(wg),
                icon: const Icon(Iconsax.user_add, size: 16),
                label: const Text('ارسال دعوت‌نامه جدید'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0A6856),
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ),
        Expanded(
          child: state.workgroupInvitations.isEmpty
              ? const Center(child: Text('دعوت‌نامه‌ای ثبت نشده است.'))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.workgroupInvitations.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, idx) {
                    final inv = state.workgroupInvitations[idx];
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  inv.targetName ??
                                      'کاربر #${inv.targetUserId}',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'نقش: ${_roleLabel(inv.targetRole)} · انقضا: ${inv.expiresAt}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (inv.isPending)
                            TextButton(
                              onPressed: state.isMutating
                                  ? null
                                  : () =>
                                        _cubit.revokeInvitation(wg.id, inv.id),
                              child: const Text(
                                'لغو',
                                style: TextStyle(color: Color(0xFFB91C1C)),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _handleMemberAction(
    SharafWorkgroupModel wg,
    SharafWorkgroupMemberModel m,
    String action,
  ) async {
    switch (action) {
      case 'role_reviewer':
        await _cubit.changeMemberRole(wg.id, m.userId, 'reviewer');
        break;
      case 'role_member':
        await _cubit.changeMemberRole(wg.id, m.userId, 'member');
        break;
      case 'role_observer':
        await _cubit.changeMemberRole(wg.id, m.userId, 'observer');
        break;
      case 'suspend':
        await _cubit.suspendMember(wg.id, m.userId);
        break;
      case 'restore':
        await _cubit.restoreMember(wg.id, m.userId);
        break;
      case 'remove':
        final ok = await _confirmDialog(
          'حذف عضو',
          'آیا از حذف ${m.displayName} از کارگروه اطمینان دارید؟',
        );
        if (ok) {
          await _cubit.removeMember(wg.id, m.userId);
        }
        break;
    }
  }

  Future<void> _confirmLeave(SharafWorkgroupModel wg) async {
    final ok = await _confirmDialog(
      'خروج از کارگروه',
      'آیا از خروج داوطلبانه از ${wg.nameFa} اطمینان دارید؟',
    );
    if (ok) {
      await _cubit.leaveWorkgroup(wg.id);
    }
  }

  Future<void> _confirmLifecycleToggle(SharafWorkgroupModel wg) async {
    final title = wg.isActive ? 'بایگانی کارگروه' : 'فعال‌سازی مجدد کارگروه';
    final msg = wg.isActive
        ? 'پس از بایگانی، امکان ثبت درخواست یا ارسال دعوت‌نامه جدید وجود نخواهد داشت.'
        : 'آیا مایل به فعال‌سازی مجدد این کارگروه هستید؟';
    final ok = await _confirmDialog(title, msg);
    if (ok) {
      if (wg.isActive) {
        await _cubit.archiveWorkgroup(wg.id);
      } else {
        await _cubit.reactivateWorkgroup(wg.id);
      }
    }
  }

  Future<void> _showEditWorkgroupDialog(SharafWorkgroupModel wg) async {
    final nameCtrl = TextEditingController(text: wg.nameFa);
    final roleCtrl = TextEditingController(text: wg.targetRole ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('ویرایش مشخصات کارگروه'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'نام کارگروه'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: roleCtrl,
                decoration: const InputDecoration(
                  labelText: 'نقش هدف (اختیاری)',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('انصراف'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      await _cubit.updateWorkgroup(
        wg.id,
        nameFa: nameCtrl.text.trim(),
        targetRole: roleCtrl.text.trim(),
      );
    }
    nameCtrl.dispose();
    roleCtrl.dispose();
  }

  Future<void> _showRejectDialog(int workgroupId, int applicationId) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('رد درخواست عضویت'),
          content: TextField(
            controller: ctrl,
            maxLines: 2,
            decoration: const InputDecoration(labelText: 'دلیل رد (اختیاری)'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('انصراف'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('تایید رد'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await _cubit.rejectApplication(
        workgroupId,
        applicationId,
        reason: ctrl.text,
      );
    }
    ctrl.dispose();
  }

  Future<void> _showCreateInvitationDialog(SharafWorkgroupModel wg) async {
    final userIdCtrl = TextEditingController();
    final msgCtrl = TextEditingController();
    String selectedRole = 'member';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('ارسال دعوت‌نامه هدفمند'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: userIdCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'شناسه کاربر شرف (target_user_id)',
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: selectedRole,
                  items: const [
                    DropdownMenuItem(value: 'member', child: Text('عضو')),
                    DropdownMenuItem(
                      value: 'reviewer',
                      child: Text('داور تخصصی'),
                    ),
                    DropdownMenuItem(value: 'observer', child: Text('ناظر')),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedRole = v);
                  },
                  decoration: const InputDecoration(
                    labelText: 'نقش در کارگروه',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: msgCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'پیام دعوت (اختیاری)',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('انصراف'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('ارسال'),
              ),
            ],
          ),
        ),
      ),
    );
    final uid = int.tryParse(userIdCtrl.text.trim()) ?? 0;
    if (ok == true && uid > 0) {
      await _cubit.createInvitation(
        wg.id,
        targetUserId: uid,
        targetRole: selectedRole,
        message: msgCtrl.text,
      );
    }
    userIdCtrl.dispose();
    msgCtrl.dispose();
  }

  Future<void> _showTransferLeadershipDialog(
    SharafWorkgroupModel wg,
    List<SharafWorkgroupMemberModel> members,
  ) async {
    final candidates = members
        .where((m) => m.isActive && !m.isLead && m.userId != wg.leadUserId)
        .toList();
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('عضو فعال واجد شرایطی برای انتقال سرگروهی یافت نشد.'),
        ),
      );
      return;
    }
    int selectedUserId = candidates.first.userId;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('انتقال سرگروهی کارگروه'),
            content: DropdownButtonFormField<int>(
              initialValue: selectedUserId,
              items: candidates
                  .map(
                    (c) => DropdownMenuItem<int>(
                      value: c.userId,
                      child: Text(c.displayName),
                    ),
                  )
                  .toList(),
              onChanged: (v) {
                if (v != null) setModalState(() => selectedUserId = v);
              },
              decoration: const InputDecoration(labelText: 'سرگروه جدید'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('انصراف'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('انتقال سرگروهی'),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok == true) {
      await _cubit.transferLeadership(wg.id, selectedUserId);
    }
  }

  Future<bool> _confirmDialog(String title, String message) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('انصراف'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('تایید'),
            ),
          ],
        ),
      ),
    );
    return res == true;
  }

  String _roleLabel(String role) => switch (role) {
    'lead' => 'سرگروه',
    'reviewer' => 'داور تخصصی',
    'observer' => 'ناظر',
    _ => 'عضو',
  };

  String _membershipLabel(String status) => switch (status) {
    'active' => 'عضو فعال',
    'suspended' => 'تعلیق‌شده',
    'removed' => 'حذف‌شده',
    'left' => 'خارج‌شده',
    _ => 'غیرعضو',
  };
}
