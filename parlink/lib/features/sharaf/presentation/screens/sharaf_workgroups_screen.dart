import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_workgroup_management_models.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_workgroup_model.dart';
import 'package:parlink/features/sharaf/data/repositories/sharaf_repository_impl.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';
import 'package:parlink/features/sharaf/presentation/bloc/sharaf_workgroup_cubit.dart';
import 'package:parlink/features/sharaf/presentation/screens/sharaf_workgroup_detail_screen.dart';
import 'package:parlink/features/sharaf/presentation/widgets/sharaf_back_header.dart';

class SharafWorkgroupsScreen extends StatefulWidget {
  final SharafRepository? repository;
  final SharafWorkgroupCubit? cubit;

  const SharafWorkgroupsScreen({super.key, this.repository, this.cubit});

  @override
  State<SharafWorkgroupsScreen> createState() => _SharafWorkgroupsScreenState();
}

class _SharafWorkgroupsScreenState extends State<SharafWorkgroupsScreen>
    with SingleTickerProviderStateMixin {
  late final SharafRepository _repo;
  late final SharafWorkgroupCubit _cubit;
  late final bool _ownsCubit;
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _repo = widget.repository ?? SharafRepositoryImpl();
    _ownsCubit = widget.cubit == null;
    _cubit = widget.cubit ?? SharafWorkgroupCubit(_repo);
    _tabController = TabController(length: 3, vsync: this);
    _cubit.loadDirectory();
  }

  @override
  void dispose() {
    _tabController.dispose();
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
                if (state.actionMessage != null &&
                    state.actionMessage!.isNotEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(state.actionMessage!),
                      backgroundColor: const Color(0xFF0A6856),
                    ),
                  );
                } else if (state.errorMessage != null &&
                    state.errorMessage!.isNotEmpty &&
                    state.workgroups.isNotEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(state.errorMessage!),
                      backgroundColor: const Color(0xFFB91C1C),
                    ),
                  );
                }
              },
              builder: (context, state) {
                return Column(
                  children: [
                    SharafBackHeader(
                      title: 'مدیریت کارگروه‌های تخصصی',
                      onBack: () => Navigator.of(context).maybePop(),
                    ),
                    Container(
                      color: Colors.white,
                      child: TabBar(
                        controller: _tabController,
                        labelColor: const Color(0xFF0A6856),
                        unselectedLabelColor: const Color(0xFF64748B),
                        indicatorColor: const Color(0xFF0A6856),
                        tabs: [
                          Tab(text: 'کارگروه‌ها (${state.workgroups.length})'),
                          Tab(
                            text: 'درخواست‌ها (${state.myApplications.length})',
                          ),
                          Tab(
                            text:
                                'دعوت‌نامه‌ها (${state.myInvitations.length})',
                          ),
                        ],
                      ),
                    ),
                    if (state.isMutating)
                      const LinearProgressIndicator(
                        minHeight: 2,
                        color: Color(0xFF0A6856),
                      ),
                    Expanded(
                      child: state.isLoading && state.workgroups.isEmpty
                          ? const Center(child: CircularProgressIndicator())
                          : (state.errorMessage != null &&
                                state.workgroups.isEmpty)
                          ? _buildErrorState(state.errorMessage!)
                          : TabBarView(
                              controller: _tabController,
                              children: [
                                _buildWorkgroupsTab(state),
                                _buildMyApplicationsTab(state),
                                _buildMyInvitationsTab(state),
                              ],
                            ),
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

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Iconsax.warning_2, size: 40, color: Color(0xFFB91C1C)),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Color(0xFF334155)),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _cubit.loadDirectory,
              icon: const Icon(Iconsax.refresh, size: 18),
              label: const Text('تلاش مجدد'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWorkgroupsTab(SharafWorkgroupState state) {
    if (state.workgroups.isEmpty) {
      return const Center(child: Text('کارگروه فعالی یافت نشد.'));
    }
    return RefreshIndicator(
      onRefresh: _cubit.loadDirectory,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: state.workgroups.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final wg = state.workgroups[index];
          return _buildWorkgroupCard(wg, state.isMutating);
        },
      ),
    );
  }

  Widget _buildWorkgroupCard(SharafWorkgroupModel wg, bool isBusy) {
    final canApply =
        wg.isActive &&
        !wg.isMemberActive &&
        !wg.isMemberSuspended &&
        !wg.hasPendingApplication;

    return Container(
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
                  wg.nameFa,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              _statusChip(
                wg.isActive ? 'فعال' : 'بایگانی',
                wg.isActive ? const Color(0xFFD1FAE5) : const Color(0xFFF1F5F9),
                wg.isActive ? const Color(0xFF065F46) : const Color(0xFF475569),
              ),
            ],
          ),
          if (wg.issueTitle != null && wg.issueTitle!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'مسئله: ${wg.issueTitle}',
              style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            'سرگروه: ${wg.leadName} · ${wg.activeMembersCount} عضو فعال',
            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (wg.isMemberActive)
                _statusChip(
                  'عضو فعال',
                  const Color(0xFFE0F2FE),
                  const Color(0xFF0369A1),
                )
              else if (wg.isMemberSuspended)
                _statusChip(
                  'تعلیق‌شده',
                  const Color(0xFFFEE2E2),
                  const Color(0xFFB91C1C),
                )
              else if (wg.hasPendingApplication)
                _statusChip(
                  'در انتظار تایید',
                  const Color(0xFFFEF3C7),
                  const Color(0xFFB45309),
                ),
              const Spacer(),
              if (canApply)
                OutlinedButton(
                  onPressed: isBusy ? null : () => _showApplyDialog(wg),
                  child: const Text('درخواست عضویت'),
                ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => _openDetail(wg.id),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0A6856),
                  foregroundColor: Colors.white,
                ),
                child: const Text('جزئیات'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMyApplicationsTab(SharafWorkgroupState state) {
    if (state.myApplications.isEmpty) {
      return const Center(child: Text('هنوز درخواست عضویتی ثبت نکرده‌اید.'));
    }
    return RefreshIndicator(
      onRefresh: _cubit.loadDirectory,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: state.myApplications.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final app = state.myApplications[index];
          return _buildApplicationCard(app, state.isMutating);
        },
      ),
    );
  }

  Widget _buildApplicationCard(
    SharafWorkgroupApplicationModel app,
    bool isBusy,
  ) {
    final (label, bg, fg) = switch (app.status) {
      'approved' => (
        'تاییدشده',
        const Color(0xFFD1FAE5),
        const Color(0xFF065F46),
      ),
      'rejected' => ('ردشده', const Color(0xFFFEE2E2), const Color(0xFFB91C1C)),
      'cancelled' => (
        'لغوشده',
        const Color(0xFFF1F5F9),
        const Color(0xFF475569),
      ),
      _ => (
        'در انتظار بررسی',
        const Color(0xFFFEF3C7),
        const Color(0xFFB45309),
      ),
    };

    return Container(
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
                  app.workgroupName ?? 'کارگروه #${app.workgroupId}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _statusChip(label, bg, fg),
            ],
          ),
          if (app.message != null && app.message!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              app.message!,
              style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
            ),
          ],
          if (app.rejectionReason != null &&
              app.rejectionReason!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'دلیل رد: ${app.rejectionReason}',
              style: const TextStyle(fontSize: 12, color: Color(0xFFB91C1C)),
            ),
          ],
          if (app.isPending) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: isBusy ? null : () => _confirmCancelApplication(app),
                child: const Text(
                  'لغو درخواست',
                  style: TextStyle(color: Color(0xFFB91C1C)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMyInvitationsTab(SharafWorkgroupState state) {
    if (state.myInvitations.isEmpty) {
      return const Center(
        child: Text('دعوت‌نامه اختصاصی برای شما ثبت نشده است.'),
      );
    }
    return RefreshIndicator(
      onRefresh: _cubit.loadDirectory,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: state.myInvitations.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final inv = state.myInvitations[index];
          return _buildInvitationCard(inv, state.isMutating);
        },
      ),
    );
  }

  Widget _buildInvitationCard(SharafWorkgroupInvitationModel inv, bool isBusy) {
    final (label, bg, fg) = switch (inv.status) {
      'accepted' => (
        'پذیرفته‌شده',
        const Color(0xFFD1FAE5),
        const Color(0xFF065F46),
      ),
      'declined' => ('ردشده', const Color(0xFFFEE2E2), const Color(0xFFB91C1C)),
      'expired' => (
        'منقضی‌شده',
        const Color(0xFFF1F5F9),
        const Color(0xFF475569),
      ),
      'revoked' => ('لغوشده', const Color(0xFFF1F5F9), const Color(0xFF475569)),
      _ => ('در انتظار پاسخ', const Color(0xFFE0F2FE), const Color(0xFF0369A1)),
    };

    return Container(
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
                  inv.workgroupName ?? 'کارگروه #${inv.workgroupId}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _statusChip(label, bg, fg),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'دعوت‌کننده: ${inv.inviterName ?? '-'} · نقش: ${_roleLabel(inv.targetRole)}',
            style: const TextStyle(fontSize: 12, color: Color(0xFF475569)),
          ),
          if (inv.expiresAt.isNotEmpty)
            Text(
              'انقضا: ${inv.expiresAt}',
              style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
            ),
          if (inv.message != null && inv.message!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              inv.message!,
              style: const TextStyle(fontSize: 12, color: Color(0xFF334155)),
            ),
          ],
          if (inv.isPending) ...[
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: isBusy
                      ? null
                      : () => _cubit.declineInvitation(inv.id),
                  child: const Text('رد دعوت'),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: isBusy
                      ? null
                      : () => _cubit.acceptInvitation(inv.id),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0A6856),
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('پذیرش دعوت'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _showApplyDialog(SharafWorkgroupModel wg) async {
    final controller = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: Text('درخواست عضویت در ${wg.nameFa}'),
          content: TextField(
            controller: controller,
            maxLines: 3,
            maxLength: 1000,
            decoration: const InputDecoration(
              labelText: 'توضیح یا انگیزه همکاری (اختیاری)',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('انصراف'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('ارسال درخواست'),
            ),
          ],
        ),
      ),
    );
    if (submitted == true) {
      await _cubit.applyToWorkgroup(wg.id, message: controller.text);
    }
    controller.dispose();
  }

  Future<void> _confirmCancelApplication(
    SharafWorkgroupApplicationModel app,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('لغو درخواست عضویت'),
          content: const Text('آیا از لغو این درخواست عضویت اطمینان دارید؟'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('خیر'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('بله، لغو شود'),
            ),
          ],
        ),
      ),
    );
    if (ok == true) {
      await _cubit.cancelApplication(app.id);
    }
  }

  void _openDetail(int workgroupId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SharafWorkgroupDetailScreen(
          workgroupId: workgroupId,
          repository: _repo,
          cubit: _cubit,
        ),
      ),
    );
  }

  Widget _statusChip(String text, Color bg, Color fg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }

  String _roleLabel(String role) => switch (role) {
    'lead' => 'سرگروه',
    'reviewer' => 'داور تخصصی',
    'observer' => 'ناظر',
    _ => 'عضو',
  };
}
