import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/network/server_connectivity.dart';
import 'package:parlink/core/utils/app_initializer.dart';
import 'package:parlink/features/auth/data/auth_repository.dart';
import 'package:parlink/features/home/data/home_cache.dart';
import 'package:parlink/features/home/data/home_repository.dart';
import 'package:parlink/features/onboarding/data/repositories/onboarding_repository.dart';
import 'package:parlink/features/splash/presentation/bloc/splash_state.dart';
import 'package:parlink_representatives/core/api/rep_auth_api.dart' as rep_api;
import 'package:parlink_representatives/core/prefs/app_prefs.dart' as rep_prefs;
import 'package:parlink_representatives/domain/session_role.dart' as rep_role;
import 'package:parlink_representatives/domain/store/mock_store.dart' as rep_store;

class SplashCubit extends Cubit<SplashState> {
  SplashCubit({
    AuthRepository? authRepository,
    ServerConnectivity? serverConnectivity,
    HomeRepository? homeRepository,
  })  : _authRepository = authRepository ?? AuthRepository(),
        _serverConnectivity = serverConnectivity ?? ServerConnectivity(),
        _homeRepository = homeRepository ?? HomeRepository(),
        super(const SplashInitial());

  final AuthRepository _authRepository;
  final ServerConnectivity _serverConnectivity;
  final HomeRepository _homeRepository;

  Future<void> initialize() async {
    if (state is SplashLoading || state is SplashCompleted) {
      return;
    }

    if (isClosed) return;
    emit(const SplashLoading());

    try {
      await _serverConnectivity.ensureConnected();
      await AppInitializer.initialize();

      // ۱. اگر نشست فعال نماینده / مسئول دفتر وجود دارد، مستقیماً وارد خانه نمایندگان می‌شود
      if (await rep_prefs.AppPrefs.hasAccessToken()) {
        try {
          final restored = await rep_api.RepAuthApi.tryRestoreSession();
          final repUser = restored ?? await rep_prefs.AppPrefs.sessionUser();
          if (repUser != null) {
            final role = rep_role.SessionRole.fromApi(repUser.role);
            if (role != null) {
              rep_store.MockStore.instance.signIn(
                role: role,
                phone: repUser.phone,
                fullName: repUser.fullName,
                avatarUrl: repUser.avatarUrl,
                electoralDistrict: repUser.electoralDistrict,
                representationPeriod: repUser.representationPeriod,
                province: repUser.province,
                cityName: repUser.cityName,
                supervisorFullName: repUser.supervisorFullName,
                email: repUser.email,
                bio: repUser.bio,
                cityId: repUser.cityId,
              );
              if (isClosed) return;
              emit(const SplashCompleted(nextRoute: '/home'));
              return;
            }
          }
        } catch (_) {
          // در صورت بروز خطا در بازیابی آنلاین، ادامه به بررسی نشست شهروندی یا آفلاین
        }
      }

      // ۲. در غیر این صورت، بررسی نشست شهروند
      final hasSession = await _authRepository.hasValidSession();
      if (hasSession) {
        final cached = await _authRepository.cachedUser();
        if (cached != null && cached.isOfficial) {
          final role = rep_role.SessionRole.fromApi(cached.role ?? '') ??
              rep_role.SessionRole.representative;
          rep_store.MockStore.instance.signIn(
            role: role,
            phone: cached.phoneNumber ?? '',
            fullName: cached.fullName,
            avatarUrl: cached.avatarUrl,
            electoralDistrict: cached.electoralDistrict,
            representationPeriod: cached.representationPeriod,
            province: cached.province,
            cityName: cached.cityName,
            supervisorFullName: cached.supervisorFullName,
            email: cached.email,
            bio: cached.bio,
            cityId: cached.cityId,
          );
        }
        await _prefetchHomeFeed();
        if (isClosed) return;
        emit(const SplashCompleted(nextRoute: '/home'));
        return;
      }

      HomeCache.clear();

      final hasCompletedOnboarding =
          await OnboardingRepository.hasCompletedOnboarding();
      if (isClosed) return;
      emit(
        SplashCompleted(
          nextRoute: hasCompletedOnboarding ? '/login' : '/onboarding',
        ),
      );
    } on ServerConnectionException catch (error) {
      if (isClosed) return;
      emit(SplashFailed(error.message));
    } on Object catch (error) {
      if (isClosed) return;
      emit(SplashFailed(error.toString()));
    }
  }

  Future<void> retry() async {
    if (state is! SplashFailed) {
      return;
    }
    await initialize();
  }

  Future<void> _prefetchHomeFeed() async {
    try {
      final home = await _homeRepository.fetchHome();
      HomeCache.save(home);
    } on ApiException catch (error) {
      if (error.code == 'UNAUTHORIZED') {
        HomeCache.clear();
      }
    } on Object {
      HomeCache.clear();
    }
  }
}
