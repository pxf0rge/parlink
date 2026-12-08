import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_issue_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_notice_model.dart';
import 'package:parlink/features/sharaf/data/models/sharaf_record_model.dart';
import 'package:parlink/features/sharaf/domain/repositories/sharaf_repository.dart';

class SharafHomeState {
  final int currentTab;
  final bool isLoading;
  final String? errorMessage;
  final List<SharafNoticeModel> notices;
  final List<SharafIssueModel> issues;
  final Map<String, dynamic> gamification;
  final Map<String, dynamic> homeOverview;
  final List<Map<String, dynamic>> events;
  final List<SharafRecordModel> myRecords;

  const SharafHomeState({
    this.currentTab = 0,
    this.isLoading = false,
    this.errorMessage,
    this.notices = const [],
    this.issues = const [],
    this.gamification = const {},
    this.homeOverview = const {},
    this.events = const [],
    this.myRecords = const [],
  });

  Map<String, dynamic> get continueWork =>
      homeOverview['continue_work'] is Map
          ? Map<String, dynamic>.from(homeOverview['continue_work'] as Map)
          : const {};

  int? get unreadInvitationsCount {
    final raw = homeOverview['unread_invitations_count'];
    if (raw is num) return raw.toInt();
    if (raw != null) return int.tryParse(raw.toString());
    return null;
  }

  double? get profileCompletion {
    final rawUser = homeOverview['user'];
    if (rawUser is Map && rawUser['profile_completion'] != null) {
      return double.tryParse(rawUser['profile_completion'].toString());
    }
    return null;
  }

  SharafHomeState copyWith({
    int? currentTab,
    bool? isLoading,
    String? errorMessage,
    List<SharafNoticeModel>? notices,
    List<SharafIssueModel>? issues,
    Map<String, dynamic>? gamification,
    Map<String, dynamic>? homeOverview,
    List<Map<String, dynamic>>? events,
    List<SharafRecordModel>? myRecords,
  }) {
    return SharafHomeState(
      currentTab: currentTab ?? this.currentTab,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
      notices: notices ?? this.notices,
      issues: issues ?? this.issues,
      gamification: gamification ?? this.gamification,
      homeOverview: homeOverview ?? this.homeOverview,
      events: events ?? this.events,
      myRecords: myRecords ?? this.myRecords,
    );
  }
}

class SharafHomeCubit extends Cubit<SharafHomeState> {
  final SharafRepository _repository;

  SharafHomeCubit(this._repository) : super(const SharafHomeState());

  void setTab(int index) {
    emit(state.copyWith(currentTab: index));
  }

  Future<void> loadDashboardData() async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      late List<SharafNoticeModel> notices;
      late List<SharafIssueModel> issues;
      late Map<String, dynamic> gamification;
      Map<String, dynamic> homeOverview = const {};
      List<Map<String, dynamic>> events = const [];
      List<SharafRecordModel> myRecords = const [];

      await Future.wait([
        () async {
          notices = await _repository.getNotices();
        }(),
        () async {
          issues = await _repository.getStrategicIssues();
        }(),
        () async {
          gamification = await _repository.getGamificationOverview();
        }(),
        () async {
          try {
            homeOverview = await _repository.getHomeOverview();
          } catch (_) {
            homeOverview = const {};
          }
        }(),
        () async {
          try {
            events = await _repository.getEvents();
          } catch (_) {
            events = const [];
          }
        }(),
      ]);

      final ovGamification = homeOverview['gamification'] is Map
          ? Map<String, dynamic>.from(homeOverview['gamification'] as Map)
          : const <String, dynamic>{};
      final resolvedGamification =
          (gamification['quests'] is List && (gamification['quests'] as List).isNotEmpty)
              ? gamification
              : (ovGamification.isNotEmpty ? ovGamification : gamification);

      final ovEvents = homeOverview['events'] is List
          ? (homeOverview['events'] as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList()
          : const <Map<String, dynamic>>[];
      final resolvedEvents = events.isNotEmpty ? events : ovEvents;

      if (homeOverview['continue_work'] == null) {
        try {
          myRecords = await _repository.getMyRecords();
        } catch (_) {
          myRecords = const [];
        }
      }

      emit(state.copyWith(
        isLoading: false,
        notices: notices,
        issues: issues,
        gamification: resolvedGamification,
        homeOverview: homeOverview,
        events: resolvedEvents,
        myRecords: myRecords,
      ));
    } catch (e) {
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
    }
  }

  Future<void> refresh() async {
    await loadDashboardData();
  }
}
