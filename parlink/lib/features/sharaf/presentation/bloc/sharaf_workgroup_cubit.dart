import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:parlink/features/sharaf/data/datasources/sharaf_api_client.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_workgroup_management_models.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_workgroup_model.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';

class SharafWorkgroupState {
  final bool isLoading;
  final bool isDetailLoading;
  final bool isMutating;
  final String? errorMessage;
  final String? detailError;
  final String? actionMessage;
  final List<SharafWorkgroupModel> workgroups;
  final List<SharafWorkgroupApplicationModel> myApplications;
  final List<SharafWorkgroupInvitationModel> myInvitations;
  final SharafWorkgroupModel? selectedWorkgroup;
  final List<SharafWorkgroupMemberModel> members;
  final List<SharafWorkgroupApplicationModel> workgroupApplications;
  final List<SharafWorkgroupInvitationModel> workgroupInvitations;
  final List<SharafWorkgroupActivityModel> activity;
  final bool canManageSelected;

  const SharafWorkgroupState({
    this.isLoading = false,
    this.isDetailLoading = false,
    this.isMutating = false,
    this.errorMessage,
    this.detailError,
    this.actionMessage,
    this.workgroups = const [],
    this.myApplications = const [],
    this.myInvitations = const [],
    this.selectedWorkgroup,
    this.members = const [],
    this.workgroupApplications = const [],
    this.workgroupInvitations = const [],
    this.activity = const [],
    this.canManageSelected = false,
  });

  SharafWorkgroupState copyWith({
    bool? isLoading,
    bool? isDetailLoading,
    bool? isMutating,
    String? errorMessage,
    bool clearError = false,
    String? detailError,
    bool clearDetailError = false,
    String? actionMessage,
    bool clearActionMessage = false,
    List<SharafWorkgroupModel>? workgroups,
    List<SharafWorkgroupApplicationModel>? myApplications,
    List<SharafWorkgroupInvitationModel>? myInvitations,
    SharafWorkgroupModel? selectedWorkgroup,
    bool clearSelected = false,
    List<SharafWorkgroupMemberModel>? members,
    List<SharafWorkgroupApplicationModel>? workgroupApplications,
    List<SharafWorkgroupInvitationModel>? workgroupInvitations,
    List<SharafWorkgroupActivityModel>? activity,
    bool? canManageSelected,
  }) {
    return SharafWorkgroupState(
      isLoading: isLoading ?? this.isLoading,
      isDetailLoading: isDetailLoading ?? this.isDetailLoading,
      isMutating: isMutating ?? this.isMutating,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      detailError: clearDetailError ? null : (detailError ?? this.detailError),
      actionMessage: clearActionMessage
          ? null
          : (actionMessage ?? this.actionMessage),
      workgroups: workgroups ?? this.workgroups,
      myApplications: myApplications ?? this.myApplications,
      myInvitations: myInvitations ?? this.myInvitations,
      selectedWorkgroup: clearSelected
          ? null
          : (selectedWorkgroup ?? this.selectedWorkgroup),
      members: members ?? this.members,
      workgroupApplications:
          workgroupApplications ?? this.workgroupApplications,
      workgroupInvitations: workgroupInvitations ?? this.workgroupInvitations,
      activity: activity ?? this.activity,
      canManageSelected: canManageSelected ?? this.canManageSelected,
    );
  }
}

class SharafWorkgroupCubit extends Cubit<SharafWorkgroupState> {
  final SharafRepository _repo;

  SharafWorkgroupCubit(this._repo) : super(const SharafWorkgroupState());

  Future<void> loadDirectory() async {
    emit(
      state.copyWith(
        isLoading: true,
        clearError: true,
        clearActionMessage: true,
      ),
    );
    try {
      final results = await Future.wait([
        _repo.getWorkgroups(),
        _repo.getMyWorkgroupApplications(),
        _repo.getMyWorkgroupInvitations(),
      ]);
      emit(
        state.copyWith(
          isLoading: false,
          workgroups: results[0] as List<SharafWorkgroupModel>,
          myApplications: results[1] as List<SharafWorkgroupApplicationModel>,
          myInvitations: results[2] as List<SharafWorkgroupInvitationModel>,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: _formatError(e)));
    }
  }

  Future<void> loadWorkgroupDetail(
    int workgroupId, {
    String memberStatus = 'active',
    String applicationStatus = 'pending',
    String invitationStatus = 'pending',
  }) async {
    emit(
      state.copyWith(
        isDetailLoading: true,
        clearError: true,
        clearDetailError: true,
        clearActionMessage: true,
      ),
    );
    try {
      final detail = await _repo.getWorkgroupDetail(workgroupId);

      var members = <SharafWorkgroupMemberModel>[];
      var apps = <SharafWorkgroupApplicationModel>[];
      var invs = <SharafWorkgroupInvitationModel>[];
      var activity = <SharafWorkgroupActivityModel>[];
      var canManage = false;

      try {
        members = await _repo.getWorkgroupMembers(
          workgroupId,
          status: memberStatus,
        );
      } on SharafApiException catch (e) {
        if (e.statusCode != 403 && e.statusCode != 401) rethrow;
      }

      try {
        activity = await _repo.getWorkgroupActivity(workgroupId);
      } on SharafApiException catch (e) {
        if (e.statusCode != 403 && e.statusCode != 401) rethrow;
      }

      try {
        apps = await _repo.getWorkgroupApplications(
          workgroupId,
          status: applicationStatus,
        );
        invs = await _repo.getWorkgroupInvitations(
          workgroupId,
          status: invitationStatus,
        );
        canManage = true;
      } on SharafApiException catch (e) {
        if (e.statusCode == 403 || e.statusCode == 401) {
          canManage = false;
        } else {
          rethrow;
        }
      }

      emit(
        state.copyWith(
          isDetailLoading: false,
          clearError: true,
          clearDetailError: true,
          clearActionMessage: true,
          selectedWorkgroup: detail,
          members: members,
          workgroupApplications: apps,
          workgroupInvitations: invs,
          activity: activity,
          canManageSelected: canManage,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(isDetailLoading: false, detailError: _formatError(e)),
      );
    }
  }

  Future<bool> applyToWorkgroup(int workgroupId, {String? message}) {
    return _runMutation(
      () => _repo.applyToWorkgroup(workgroupId, message: message),
      successMessage: 'درخواست عضویت شما با موفقیت ثبت شد.',
      refreshDirectory: true,
      refreshDetailId: state.selectedWorkgroup?.id == workgroupId
          ? workgroupId
          : null,
    );
  }

  Future<bool> cancelApplication(int applicationId) {
    return _runMutation(
      () => _repo.cancelWorkgroupApplication(applicationId),
      successMessage: 'درخواست عضویت لغو شد.',
      refreshDirectory: true,
    );
  }

  Future<bool> approveApplication(int workgroupId, int applicationId) {
    return _runMutation(
      () => _repo.approveWorkgroupApplication(applicationId),
      successMessage: 'درخواست عضویت تایید و عضو به کارگروه اضافه شد.',
      refreshDirectory: true,
      refreshDetailId: workgroupId,
    );
  }

  Future<bool> rejectApplication(
    int workgroupId,
    int applicationId, {
    String? reason,
  }) {
    return _runMutation(
      () => _repo.rejectWorkgroupApplication(
        applicationId,
        rejectionReason: reason,
      ),
      successMessage: 'درخواست عضویت رد شد.',
      refreshDirectory: true,
      refreshDetailId: workgroupId,
    );
  }

  Future<bool> createInvitation(
    int workgroupId, {
    required int targetUserId,
    String targetRole = 'member',
    String? message,
    int expiresInDays = 7,
  }) {
    return _runMutation(
      () => _repo.createWorkgroupInvitation(
        workgroupId,
        targetUserId: targetUserId,
        targetRole: targetRole,
        message: message,
        expiresInDays: expiresInDays,
      ),
      successMessage: 'دعوت‌نامه با موفقیت ارسال شد.',
      refreshDetailId: workgroupId,
    );
  }

  Future<bool> acceptInvitation(int invitationId) {
    return _runMutation(
      () => _repo.acceptWorkgroupInvitation(invitationId),
      successMessage: 'دعوت‌نامه پذیرفته شد و عضویت شما فعال گردید.',
      refreshDirectory: true,
    );
  }

  Future<bool> declineInvitation(int invitationId) {
    return _runMutation(
      () => _repo.declineWorkgroupInvitation(invitationId),
      successMessage: 'دعوت‌نامه رد شد.',
      refreshDirectory: true,
    );
  }

  Future<bool> revokeInvitation(int workgroupId, int invitationId) {
    return _runMutation(
      () => _repo.revokeWorkgroupInvitation(invitationId),
      successMessage: 'دعوت‌نامه لغو شد.',
      refreshDetailId: workgroupId,
    );
  }

  Future<bool> changeMemberRole(int workgroupId, int userId, String role) {
    return _runMutation(
      () => _repo.changeWorkgroupMemberRole(workgroupId, userId, role),
      successMessage: 'نقش عضو در کارگروه به‌روزرسانی شد.',
      refreshDetailId: workgroupId,
    );
  }

  Future<bool> suspendMember(int workgroupId, int userId, {String? reason}) {
    return _runMutation(
      () => _repo.suspendWorkgroupMember(workgroupId, userId, reason: reason),
      successMessage: 'عضویت کاربر تعلیق شد.',
      refreshDetailId: workgroupId,
    );
  }

  Future<bool> restoreMember(int workgroupId, int userId) {
    return _runMutation(
      () => _repo.restoreWorkgroupMember(workgroupId, userId),
      successMessage: 'عضویت کاربر مجدداً فعال شد.',
      refreshDetailId: workgroupId,
    );
  }

  Future<bool> removeMember(int workgroupId, int userId, {String? reason}) {
    return _runMutation(
      () => _repo.removeWorkgroupMember(workgroupId, userId, reason: reason),
      successMessage: 'عضو از کارگروه حذف شد.',
      refreshDetailId: workgroupId,
    );
  }

  Future<bool> leaveWorkgroup(int workgroupId) {
    return _runMutation(
      () => _repo.leaveWorkgroup(workgroupId),
      successMessage: 'شما از کارگروه خارج شدید.',
      refreshDirectory: true,
      refreshDetailId: workgroupId,
    );
  }

  Future<bool> transferLeadership(int workgroupId, int targetUserId) {
    return _runMutation(
      () => _repo.transferWorkgroupLeadership(workgroupId, targetUserId),
      successMessage: 'سرگروهی کارگروه با موفقیت منتقل شد.',
      refreshDirectory: true,
      refreshDetailId: workgroupId,
    );
  }

  Future<bool> updateWorkgroup(
    int workgroupId, {
    String? nameFa,
    String? targetRole,
  }) {
    return _runMutation(
      () => _repo.updateWorkgroup(
        workgroupId,
        nameFa: nameFa,
        targetRole: targetRole,
      ),
      successMessage: 'مشخصات کارگروه به‌روزرسانی شد.',
      refreshDirectory: true,
      refreshDetailId: workgroupId,
    );
  }

  Future<bool> archiveWorkgroup(int workgroupId) {
    return _runMutation(
      () => _repo.archiveWorkgroup(workgroupId),
      successMessage: 'کارگروه بایگانی شد.',
      refreshDirectory: true,
      refreshDetailId: workgroupId,
    );
  }

  Future<bool> reactivateWorkgroup(int workgroupId) {
    return _runMutation(
      () => _repo.reactivateWorkgroup(workgroupId),
      successMessage: 'کارگروه مجدداً فعال شد.',
      refreshDirectory: true,
      refreshDetailId: workgroupId,
    );
  }

  Future<bool> _runMutation(
    Future<dynamic> Function() action, {
    required String successMessage,
    bool refreshDirectory = false,
    int? refreshDetailId,
  }) async {
    if (state.isMutating) return false;
    emit(
      state.copyWith(
        isMutating: true,
        clearError: true,
        clearDetailError: true,
        clearActionMessage: true,
      ),
    );
    try {
      await action();
      emit(state.copyWith(isMutating: false, actionMessage: successMessage));
      if (refreshDirectory) {
        await loadDirectory();
      }
      if (refreshDetailId != null) {
        await loadWorkgroupDetail(refreshDetailId);
      }
      return true;
    } catch (e) {
      emit(
        state.copyWith(
          isMutating: false,
          errorMessage: _formatError(e),
          detailError: _formatError(e),
        ),
      );
      return false;
    }
  }

  String _formatError(Object e) {
    if (e is SharafApiException) {
      return e.message;
    }
    return e.toString().replaceFirst('Exception: ', '');
  }
}
