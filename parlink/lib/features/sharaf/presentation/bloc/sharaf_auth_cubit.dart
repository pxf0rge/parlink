import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_user_model.dart';
import 'package:parlink/features/sharaf/domain/entities/sharaf_role.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';

sealed class SharafAuthState {
  const SharafAuthState();
}

class SharafAuthInitial extends SharafAuthState {
  const SharafAuthInitial();
}

class SharafAuthLoading extends SharafAuthState {
  final String? message;
  const SharafAuthLoading({this.message});
}

class SharafAuthOtpSent extends SharafAuthState {
  final String phone;
  final String? selectedRoleId;
  const SharafAuthOtpSent({required this.phone, this.selectedRoleId});
}

class SharafAuthNeedsOnboarding extends SharafAuthState {
  final String phone;
  final String selectedRoleId;
  const SharafAuthNeedsOnboarding({required this.phone, required this.selectedRoleId});
}

class SharafAuthenticated extends SharafAuthState {
  final SharafUserModel user;
  final SharafRole role;
  const SharafAuthenticated({required this.user, required this.role});
}

class SharafUnauthenticated extends SharafAuthState {
  final String? preselectedRoleId;
  const SharafUnauthenticated({this.preselectedRoleId});
}

class SharafAuthError extends SharafAuthState {
  final String message;
  const SharafAuthError(this.message);
}

class SharafAuthCubit extends Cubit<SharafAuthState> {
  final SharafRepository _repository;
  String? _pendingRoleId;

  SharafAuthCubit(this._repository)
      : super(const SharafAuthInitial());

  String? get pendingRoleId => _pendingRoleId;

  void selectRole(String roleId) {
    _pendingRoleId = roleId;
    emit(SharafUnauthenticated(preselectedRoleId: roleId));
  }

  Future<void> checkAuth() async {
    emit(const SharafAuthLoading(message: 'در حال بررسی دسترسی...'));
    try {
      // هیچ حالتی نباید در لودینگ باقی بماند؛ حتی اگر شبکه بی‌پاسخ باشد
      await _resolveAuth().timeout(const Duration(seconds: 30));
    } catch (_) {
      emit(SharafUnauthenticated(preselectedRoleId: _pendingRoleId));
    }
  }

  Future<void> _resolveAuth() async {
    final cached = await _repository.getCachedUser();
    if (cached != null) {
      final role = SharafRole.findById(cached.roleId);
      emit(SharafAuthenticated(user: cached, role: role));
      // Background refresh to keep active
      _refreshUserSilently();
      return;
    }

    final liveUser = await _repository.fetchCurrentUser();
    final role = SharafRole.findById(liveUser.roleId);
    emit(SharafAuthenticated(user: liveUser, role: role));
  }

  Future<void> sendOtp(String phone, {String? roleId}) async {
    if (roleId != null) _pendingRoleId = roleId;
    emit(const SharafAuthLoading(message: 'ارسال کد تایید پیامکی...'));
    try {
      await _repository.sendOtp(phone);
      emit(SharafAuthOtpSent(phone: phone, selectedRoleId: _pendingRoleId));
    } catch (e) {
      emit(SharafAuthError(e.toString()));
    }
  }

  Future<void> verifyOtp(String phone, String code, {String? roleId}) async {
    if (roleId != null) _pendingRoleId = roleId;
    emit(const SharafAuthLoading(message: 'بررسی کد یکبار مصرف...'));
    try {
      final result = await _repository.verifyOtp(phone, code);
      if (result.needsOnboarding || result.user == null) {
        final assignedRole = _pendingRoleId ?? 'specialist';
        emit(SharafAuthNeedsOnboarding(phone: phone, selectedRoleId: assignedRole));
      } else {
        final role = SharafRole.findById(result.user!.roleId);
        emit(SharafAuthenticated(user: result.user!, role: role));
      }
    } catch (e) {
      emit(SharafAuthError(e.toString()));
    }
  }

  Future<void> completeOnboard({
    required String fullName,
    required String roleId,
    String? organization,
    String? title,
    String? expertiseArea,
  }) async {
    emit(const SharafAuthLoading(message: 'تکمیل و ثبت پرونده نخبگی...'));
    try {
      final user = await _repository.onboard(
        fullName: fullName,
        roleId: roleId,
        organization: organization,
        title: title,
        expertiseArea: expertiseArea,
      );
      final role = SharafRole.findById(user.roleId);
      emit(SharafAuthenticated(user: user, role: role));
    } catch (e) {
      emit(SharafAuthError(e.toString()));
    }
  }

  Future<void> switchRole(String roleId) async {
    final role = SharafRole.findById(roleId);
    final currentState = state;
    if (currentState is SharafAuthenticated) {
      final updatedUser = currentState.user.copyWith(
        roleId: role.id,
        fullName: role.defaultNameFa.isNotEmpty ? role.defaultNameFa : currentState.user.fullName,
        organization: role.defaultOrgFa.isNotEmpty ? role.defaultOrgFa : currentState.user.organization,
        expertiseArea: role.focusFa.isNotEmpty ? role.focusFa : currentState.user.expertiseArea,
      );
      emit(SharafAuthenticated(user: updatedUser, role: role));
    } else {
      final sampleUser = SharafUserModel(
        id: 1,
        fullName: role.defaultNameFa.isNotEmpty ? role.defaultNameFa : 'دکتر آناهیتا مهر',
        phone: '09120000000',
        roleId: role.id,
        organization: role.defaultOrgFa.isNotEmpty ? role.defaultOrgFa : 'دانشگاه نمونه',
        title: role.jobFa,
        expertiseArea: role.focusFa.isNotEmpty ? role.focusFa : 'حکمرانی آب',
        impactScore: 10,
      );
      emit(SharafAuthenticated(user: sampleUser, role: role));
    }
  }

  Future<void> logout() async {
    await _repository.logout();
    _pendingRoleId = null;
    emit(const SharafUnauthenticated());
  }

  Future<void> _refreshUserSilently() async {
    try {
      final fresh = await _repository.fetchCurrentUser();
      final role = SharafRole.findById(fresh.roleId);
      emit(SharafAuthenticated(user: fresh, role: role));
    } catch (_) {}
  }
}
