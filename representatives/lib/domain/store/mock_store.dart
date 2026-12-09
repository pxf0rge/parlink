import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:parlink_representatives/core/api/rep_network_api.dart';
import 'package:parlink_representatives/domain/models/network_models.dart';
import 'package:parlink_representatives/core/api/executive_agencies_api.dart';
import 'package:parlink_representatives/core/api/media_interview_api.dart';
import 'package:parlink_representatives/core/api/notifications_api.dart';
import 'package:parlink_representatives/core/api/office_cases_api.dart';
import 'package:parlink_representatives/core/api/office_citizen_api.dart';
import 'package:parlink_representatives/core/api/office_training_api.dart';
import 'package:parlink_representatives/core/api/popular_suggestions_api.dart';
import 'package:parlink_representatives/core/api/rep_field_api.dart';
import 'package:parlink_representatives/core/api/rep_posts_api.dart';
import 'package:parlink_representatives/core/api/rep_promises_api.dart';
import 'package:parlink_representatives/core/api/rep_space_api.dart';
import 'package:parlink_representatives/core/api/research_feedback_api.dart';
import 'package:parlink_representatives/core/api/support_desk_api.dart';
import 'package:parlink_representatives/core/prefs/app_prefs.dart';
import 'package:parlink_representatives/core/utils/jalali.dart';
import 'package:parlink_representatives/core/utils/persian_digits.dart';
import 'package:parlink_representatives/domain/enums.dart';
import 'package:parlink_representatives/domain/models/activity.dart';
import 'package:parlink_representatives/domain/models/app_notification.dart';
import 'package:parlink_representatives/domain/models/citizen_request.dart';
import 'package:parlink_representatives/domain/models/citizens.dart';
import 'package:parlink_representatives/domain/models/executive_agency.dart';
import 'package:parlink_representatives/domain/models/law_explorer.dart';
import 'package:parlink_representatives/domain/models/media_interview.dart';
import 'package:parlink_representatives/domain/models/message.dart';
import 'package:parlink_representatives/domain/models/office_training.dart';
import 'package:parlink_representatives/domain/models/promise.dart';
import 'package:parlink_representatives/domain/models/rep_contact_request.dart';
import 'package:parlink_representatives/domain/models/rep_field.dart';
import 'package:parlink_representatives/domain/models/rep_network.dart';
import 'package:parlink_representatives/domain/models/rep_public_page.dart';
import 'package:parlink_representatives/domain/models/rep_space.dart';
import 'package:parlink_representatives/domain/models/representative.dart';
import 'package:parlink_representatives/domain/models/suggestion.dart';
import 'package:parlink_representatives/domain/models/support_desk.dart';
import 'package:parlink_representatives/domain/mock/mock_contact_requests.dart';
import 'package:parlink_representatives/domain/mock/mock_data.dart';
import 'package:parlink_representatives/domain/mock/rep_workspace_data.dart';
import 'package:parlink_representatives/domain/session_role.dart';

/// مخزن درون‌حافظه‌ای اپ نمایندگان.
///
/// در اجرای واقعی بدون دادهٔ ساختگی شروع می‌شود.
/// دادهٔ SEED فقط در تست‌ها (FLUTTER_TEST) بارگذاری می‌شود.
class MockStore extends ChangeNotifier {
  MockStore._();

  static final MockStore instance = MockStore._();

  Representative _representative = const Representative(
    fullName: '',
    position: 'نماینده مجلس شورای اسلامی',
    district: '',
    province: '',
    period: '',
    committees: [],
  );
  SessionRole _sessionRole = SessionRole.representative;
  String _sessionPhone = '';
  List<CitizenRequest> _requests = [];
  List<RepContactRequest> _contactRequests = [];
  List<Suggestion> _suggestions = [];
  List<Conversation> _conversations = [];
  List<Activity> _activities = [];
  List<Promise> _promises = [];
  List<AppNotification> _notifications = [];

  // فضای کار نماینده (بخش‌های جدید کارفرما)
  List<RepExperience> _experiences = [];
  List<HotTopic> _hotTopics = [];
  List<LawEntry> _laws = [];
  final Map<String, LawHistory> _lawHistories = {};
  List<RepPagePost> _publicPosts = [];
  List<HousingResource> _housingResources = [];
  List<SupportDeskRequest> _supportRequests = [];
  List<MediaInterviewIncoming> _mediaInterviews = [];
  List<OfficeTrainingModule> _trainings = [];
  List<RepNetworkRoom> _networkRooms = [];
  List<RepNetworkMessage> _networkMessages = [];
  List<ExecutiveAgency> _executiveAgencies = [];
  List<ResearchCenterFeedback> _researchFeedback = [];
  List<ResearchReport> _fieldReports = [];
  List<FieldNewsItem> _fieldNews = [];
  RepFieldDomain _selectedDomain = RepFieldDomain.energy;
  int _nextWorkspaceSeq = 100;
  int? _cityId;

  bool _seeded = false;
  bool _popularSyncStarted = false;
  bool _officeCitizenSyncStarted = false;
  bool _supportSyncStarted = false;
  bool _activitiesSyncStarted = false;
  bool _fieldSyncStarted = false;
  bool _repSpaceSyncStarted = false;
  bool _mediaSyncStarted = false;
  bool _casesSyncStarted = false;
  bool _trainingsSyncStarted = false;
  bool _agenciesSyncStarted = false;
  bool _notificationsSyncStarted = false;
  bool _appSettingsSyncStarted = false;
  bool _promisesSyncStarted = false;
  bool _repNetworkSyncStarted = false;
  Timer? _repNetworkPollTimer;

  /// همگام‌سازی با بک‌اند فقط در اجرای واقعی فعال می‌شود (از main() برنامه) تا
  /// تست‌ها و دموی آفلاین همیشه قطعی بمانند.
  static bool remoteEnabled = false;

  // ---------------------------------------------------------------------------
  // Seed / reset
  // ---------------------------------------------------------------------------
  void ensureSeeded() {
    if (_seeded) return;
    _seeded = true;
    _clearAllLocalData();
  }

  /// پاک‌کردن همه داده‌های محلی (بدون SEED ساختگی).
  void clearLocalData() {
    _seeded = true;
    _clearAllLocalData();
    notifyListeners();
  }

  /// پاک‌سازی محلی — دیگر دادهٔ نمایشی بارگذاری نمی‌کند.
  void resetDemo() => clearLocalData();

  /// بارگذاری داده‌های نمایشی برای حالت دمو و پیش‌نمایش در اپ یکپارچه.
  void seedDemo() {
    _seeded = true;
    _loadDemoSeed();
    notifyListeners();
  }

  /// فقط برای تست‌های واحد: بارگذاری دادهٔ SEED ساختگی.
  @visibleForTesting
  void seedDemoForTests() {
    _seeded = true;
    _loadDemoSeed();
    notifyListeners();
  }

  void _clearAllLocalData() {
    _representative = const Representative(
      fullName: '',
      position: 'نماینده مجلس شورای اسلامی',
      district: '',
      province: '',
      period: '',
      committees: [],
    );
    _requests = [];
    _contactRequests = [];
    _suggestions = [];
    _conversations = [];
    _activities = [];
    _promises = [];
    _notifications = [];
    _experiences = [];
    _hotTopics = [];
    _laws = [];
    _lawHistories.clear();
    _publicPosts = [];
    _housingResources = [];
    _supportRequests = [];
    _mediaInterviews = [];
    _trainings = [];
    _networkRooms = [];
    _networkMessages = [];
    _executiveAgencies = [];
    _researchFeedback = [];
    _fieldReports = [];
    _fieldNews = [];
    _selectedDomain = RepFieldDomain.energy;
    _nextWorkspaceSeq = 100;
    _cityId = null;
    _activitiesSyncStarted = false;
    _fieldSyncStarted = false;
    _repSpaceSyncStarted = false;
    _mediaSyncStarted = false;
    _casesSyncStarted = false;
    _trainingsSyncStarted = false;
    _agenciesSyncStarted = false;
    _notificationsSyncStarted = false;
    _appSettingsSyncStarted = false;
    _promisesSyncStarted = false;
    _officeCitizenSyncStarted = false;
    _supportSyncStarted = false;
    _popularSyncStarted = false;
    _repNetworkSyncStarted = false;
    _repNetworkPollTimer?.cancel();
    _repNetworkPollTimer = null;
  }

  void _loadDemoSeed() {
    _representative = MockData.representative;
    _requests = MockData.requests();
    _contactRequests = MockContactRequests.items();
    _suggestions = MockData.suggestions();
    _conversations = MockData.conversations();
    _activities = MockData.activities();
    _promises = MockData.promises();
    _notifications = MockData.notifications();
    _experiences = List.of(RepWorkspaceData.experiences());
    _hotTopics = List.of(RepWorkspaceData.hotTopics());
    _laws = List.of(RepWorkspaceData.laws());
    _lawHistories.clear();
    for (final law in _laws) {
      _lawHistories[law.id] = RepWorkspaceData.lawHistory(law);
    }
    _publicPosts = List.of(RepWorkspaceData.publicPosts());
    _housingResources = List.of(RepWorkspaceData.housingResources());
    _supportRequests = List.of(RepWorkspaceData.supportRequests());
    _mediaInterviews = List.of(RepWorkspaceData.mediaInterviews());
    _trainings = List.of(RepWorkspaceData.trainings());
    final district = _representative.district.trim().isEmpty
        ? 'حوزه من'
        : _representative.district;
    final province = _representative.province.trim().isEmpty
        ? 'استان من'
        : _representative.province;
    if (!remoteEnabled) {
      _networkRooms = List.of(
        RepWorkspaceData.networkRooms(district: district, province: province),
      );
      _networkMessages = List.of(
        RepWorkspaceData.networkMessages(
          district: district,
          province: province,
        ),
      );
    }
    _executiveAgencies = List<ExecutiveAgency>.of(
      RepWorkspaceData.executiveAgencies(),
    );
    _researchFeedback = List.of(RepWorkspaceData.researchFeedback());
    _selectedDomain = RepFieldDomain.energy;
    _nextWorkspaceSeq = 100;
  }

  // ---------------------------------------------------------------------------
  // Read access
  // ---------------------------------------------------------------------------
  Representative get representative => _representative;

  SessionRole get sessionRole => _sessionRole;

  bool get isOfficeChief => _sessionRole == SessionRole.officeChief;

  bool get isCouncilMember => _sessionRole == SessionRole.councilMember;

  bool get isRepresentative => _sessionRole == SessionRole.representative;

  String get sessionPhone => _sessionPhone;

  int? get cityId => _cityId;

  bool canAccess(String featureKey) =>
      DashboardFeature.isAllowed(_sessionRole, featureKey);

  /// ورود نشست — نقش از سرور یا نگاشت نمایشی شماره موبایل.
  void signIn({
    required SessionRole role,
    required String phone,
    String? fullName,
    String? avatarUrl,
    String? electoralDistrict,
    String? representationPeriod,
    String? province,
    String? cityName,
    String? supervisorFullName,
    String? email,
    String? bio,
    int? cityId,
  }) {
    ensureSeeded();
    _sessionRole = role;
    _sessionPhone = phone;
    if (cityId != null && cityId > 0) {
      _cityId = cityId;
    }
    final resolvedAvatar = avatarUrl?.trim();
    final district = electoralDistrict?.trim();
    final period = representationPeriod?.trim();
    final resolvedProvince = province?.trim();
    final resolvedCity = cityName?.trim();
    final supervisor = supervisorFullName?.trim();
    final resolvedEmail = email?.trim();
    final resolvedBio = bio?.trim();

    Representative applyLocation(Representative base) {
      return base.copyWith(
        district: (district != null && district.isNotEmpty)
            ? district
            : base.district,
        period: (period != null && period.isNotEmpty) ? period : base.period,
        province: (resolvedProvince != null && resolvedProvince.isNotEmpty)
            ? resolvedProvince
            : base.province,
        city: (resolvedCity != null && resolvedCity.isNotEmpty)
            ? resolvedCity
            : base.city,
        email: (resolvedEmail != null && resolvedEmail.isNotEmpty)
            ? resolvedEmail
            : base.email,
        bio: (resolvedBio != null && resolvedBio.isNotEmpty)
            ? resolvedBio
            : base.bio,
        avatarUrl: (resolvedAvatar != null && resolvedAvatar.isNotEmpty)
            ? resolvedAvatar
            : null,
        clearAvatarUrl: resolvedAvatar == null || resolvedAvatar.isEmpty,
        supervisorFullName:
            (supervisor != null && supervisor.isNotEmpty) ? supervisor : null,
        clearSupervisorFullName: supervisor == null || supervisor.isEmpty,
      );
    }

    final String defaultPosition = switch (role) {
      SessionRole.officeChief => 'مسئول دفتر نماینده',
      SessionRole.councilMember => 'عضو شورای اسلامی شهر',
      SessionRole.representative => 'نماینده مجلس شورای اسلامی',
    };

    if (fullName != null && fullName.trim().isNotEmpty) {
      _representative = applyLocation(
        _representative.copyWith(
          fullName: fullName.trim(),
          phone: phone,
          position: defaultPosition,
        ),
      );
    } else if (role == SessionRole.officeChief) {
      _representative = applyLocation(
        _representative.copyWith(
          fullName: 'مسئول دفتر',
          phone: phone,
          position: defaultPosition,
        ),
      );
    } else if (role == SessionRole.councilMember) {
      _representative = applyLocation(
        _representative.copyWith(
          fullName: 'عضو شورای شهر',
          phone: phone,
          position: defaultPosition,
        ),
      );
    } else {
      _representative = applyLocation(
        _representative.copyWith(phone: phone),
      ).copyWith(clearSupervisorFullName: true);
    }
    notifyListeners();
  }

  void signOut() {
    _sessionRole = SessionRole.representative;
    _sessionPhone = '';
    _representative = const Representative(
      fullName: '',
      position: 'نماینده مجلس شورای اسلامی',
      district: '',
      province: '',
      period: '',
      committees: [],
    );
    // پاک‌کردن توکن و کش نشست — fire-and-forget
    AppPrefs.clearSession();
    notifyListeners();
  }

  /// نگاشت نمایشی وقتی سرور در دسترس نیست.
  /// 09159876543 → مسئول دفتر ؛ سایر شماره‌ها → نماینده.
  static SessionRole demoRoleForPhone(String phone) {
    final digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits == '09159876543' || digits.endsWith('9876543')) {
      return SessionRole.officeChief;
    }
    return SessionRole.representative;
  }

  List<CitizenRequest> get requests {
    ensureSeeded();
    ensureCitizenCasesSynced();
    final list = List<CitizenRequest>.of(_requests)..sort(_compareCitizenRequests);
    return list;
  }

  void ensureCitizenCasesSynced() {
    ensureSeeded();
    if (!remoteEnabled || _casesSyncStarted) return;
    _casesSyncStarted = true;
    refreshCitizenCasesFromServer();
  }

  Future<void> refreshCitizenCasesFromServer() async {
    if (!remoteEnabled) return;
    _casesSyncStarted = true;
    try {
      final cases = await OfficeCasesApi.fetchInbox();
      _requests = cases;
      notifyListeners();
    } on Object {
      // آفلاین: لیست محلی کافی است.
    }
  }

  /// همگام‌سازی درخواست‌های ارتباط + پیام‌های مردم از سرور.
  Future<void> refreshOfficeCitizenFromServer() async {
    if (!remoteEnabled) return;
    _officeCitizenSyncStarted = true;
    try {
      final contacts = await OfficeCitizenApi.fetchContactInbox();
      final chats = await OfficeCitizenApi.fetchChatInbox();
      _contactRequests = contacts;
      final prevMsgs = {
        for (final c in _conversations)
          if (c.messages.isNotEmpty) c.id: c.messages,
      };
      _conversations = chats.map((c) {
        final msgs = prevMsgs[c.id];
        if (msgs == null) return c;
        return c.copyWith(messages: msgs);
      }).toList();
      notifyListeners();
    } on Object {
      // آفلاین: دادهٔ محلی کافی است.
    }
  }

  void ensureOfficeCitizenSynced() {
    ensureSeeded();
    if (!remoteEnabled || _officeCitizenSyncStarted) return;
    _officeCitizenSyncStarted = true;
    refreshOfficeCitizenFromServer();
  }

  /// درخواست‌های ارتباط — بازها و در انتظار بررسی اول، سپس بر اساس اولویت و جدیدترین‌ها.
  List<RepContactRequest> get contactRequests {
    ensureSeeded();
    ensureOfficeCitizenSynced();
    final list = List<RepContactRequest>.of(_contactRequests)
      ..sort(_compareContactRequests);
    return list;
  }

  int get openContactRequestCount =>
      _contactRequests.where((c) => c.status.isOpen).length;

  List<Suggestion> get suggestions {
    ensureSeeded();
    ensurePopularSynced();
    final list = List<Suggestion>.of(_suggestions)..sort(_compareSuggestions);
    return list;
  }

  List<Conversation> get conversations {
    ensureSeeded();
    ensureOfficeCitizenSynced();
    final list = List<Conversation>.of(_conversations)
      ..sort(_compareConversations);
    return list;
  }

  static int _compareCitizenRequests(CitizenRequest a, CitizenRequest b) {
    int statusWeight(RequestStatus s) => switch (s) {
      RequestStatus.pending => 0,     // جدید
      RequestStatus.reviewing => 1,   // در حال بررسی
      RequestStatus.following => 2,   // در حال پیگیری
      RequestStatus.responded => 3,   // پاسخ داده شده
      RequestStatus.closed => 4,      // بسته شده
    };
    final byStatus = statusWeight(a.status).compareTo(statusWeight(b.status));
    if (byStatus != 0) return byStatus;

    final byDate = b.dateLabel.compareTo(a.dateLabel);
    if (byDate != 0) return byDate;

    return b.id.compareTo(a.id);
  }

  static int _compareContactRequests(RepContactRequest a, RepContactRequest b) {
    final aOpen = a.status.isOpen ? 0 : 1;
    final bOpen = b.status.isOpen ? 0 : 1;
    if (aOpen != bOpen) return aOpen.compareTo(bOpen);

    final byPriority = a.priority.sortOrder.compareTo(b.priority.sortOrder);
    if (byPriority != 0) return byPriority;

    final byDate = b.dateLabel.compareTo(a.dateLabel);
    if (byDate != 0) return byDate;

    return b.id.compareTo(a.id);
  }

  static int _compareSuggestions(Suggestion a, Suggestion b) {
    int statusWeight(SuggestionStatus s) => switch (s) {
      SuggestionStatus.fresh => 0,      // جدید
      SuggestionStatus.reviewing => 1,  // در حال بررسی
      SuggestionStatus.accepted => 2,   // پذیرفته شده
      SuggestionStatus.done => 3,       // اجرا شده
      SuggestionStatus.rejected => 4,   // رد شده
    };
    final byStatus = statusWeight(a.status).compareTo(statusWeight(b.status));
    if (byStatus != 0) return byStatus;

    final byDate = b.dateLabel.compareTo(a.dateLabel);
    if (byDate != 0) return byDate;

    return b.id.compareTo(a.id);
  }

  static int _compareConversations(Conversation a, Conversation b) {
    // ۱. خوانده‌نشده‌ها اول بیایند
    final aUnread = a.unread > 0 ? 0 : 1;
    final bUnread = b.unread > 0 ? 0 : 1;
    if (aUnread != bUnread) return aUnread.compareTo(bUnread);

    // ۲. در میان خوانده‌نشده‌ها، تعداد پیام‌های بیشتر بالاتر
    if (a.unread != b.unread) return b.unread.compareTo(a.unread);

    // ۳. بر اساس زمان و تازگی پیام
    final aScore = _conversationTimeScore(a.timeLabel);
    final bScore = _conversationTimeScore(b.timeLabel);
    if (aScore != bScore) return aScore.compareTo(bScore);

    final byDate = b.timeLabel.compareTo(a.timeLabel);
    if (byDate != 0) return byDate;

    return b.id.compareTo(a.id);
  }

  static int _conversationTimeScore(String label) {
    final s = label.trim();
    if (s.isEmpty) return 99;
    if (s.contains('امروز') ||
        s.contains('لحظاتی') ||
        s.contains('دقیقه') ||
        s.contains('ساعت')) {
      return 0;
    }
    if (s.contains('دیروز')) return 1;
    if (s.contains('پریروز')) return 2;
    if (s.contains('شنبه') ||
        s.contains('یکشنبه') ||
        s.contains('دوشنبه') ||
        s.contains('سه‌شنبه') ||
        s.contains('چهارشنبه') ||
        s.contains('پنج‌شنبه') ||
        s.contains('جمعه')) {
      return 3;
    }
    if (s.contains('هفته')) return 4;
    if (s.contains('ماه')) return 5;
    return 6;
  }

  List<Activity> get activities {
    ensureSeeded();
    ensureActivitiesSynced();
    return List.unmodifiable(_activities);
  }
  List<Promise> get promises {
    ensureSeeded();
    ensurePromisesSynced();
    return List.unmodifiable(_promises);
  }

  List<AppNotification> get notifications {
    ensureSeeded();
    ensureNotificationsSynced();
    return List.unmodifiable(_notifications);
  }

  // --- آمار داشبورد ---------------------------------------------------------
  int get newRequestCount =>
      _requests.where((r) => r.status == RequestStatus.pending).length;

  int get newSuggestionCount =>
      _suggestions.where((s) => s.status == SuggestionStatus.fresh).length;

  int get unreadMessageCount => _conversations.fold(0, (sum, c) => sum + c.unread);

  /// «در انتظار پاسخ» = درخواست‌های باز نشده/در حال بررسی
  int get pendingResponseCount =>
      _requests.where((r) => r.status.isPending).length;

  int get totalRequestCount => _requests.length;

  int get handledRequestCount =>
      _requests.where((r) => r.status.isHandled).length;

  int get followingRequestCount =>
      _requests.where((r) => r.status == RequestStatus.following).length;

  int get totalSuggestionCount => _suggestions.length;

  int get unreadNotificationCount {
    ensureSeeded();
    ensureNotificationsSynced();
    return _notifications.where((n) => !n.read).length;
  }

  int get activityCount => _activities.length;

  int get totalVotesOnSuggestions =>
      _suggestions.fold(0, (sum, s) => sum + s.votes);

  /// پرمخاطب‌ترین پیشنهادها (برای بخش «پیشنهادهای مورد توجه مردم»).
  List<Suggestion> get popularSuggestions {
    ensureSeeded();
    final list = List<Suggestion>.of(_suggestions)
      ..sort((a, b) => b.votes.compareTo(a.votes));
    return list.take(4).toList();
  }

  /// شروع همگام‌سازی پیشنهادهای مردمی از بک‌اند — فقط یک‌بار در هر اجرا.
  bool startPopularRefreshIfNeeded() {
    ensureSeeded();
    if (!remoteEnabled || _popularSyncStarted) return false;
    _popularSyncStarted = true;
    refreshPopularSuggestionsFromServer();
    return true;
  }

  void ensurePopularSynced() {
    ensureSeeded();
    if (!remoteEnabled || _popularSyncStarted) return;
    _popularSyncStarted = true;
    refreshPopularSuggestionsFromServer();
  }

  Future<void> refreshSuggestionsFromServer() => refreshPopularSuggestionsFromServer();

  /// همگام‌سازی شمار حمایت‌ها از بک‌اند پارلینک (فهرست عمومی).
  ///
  /// پیشنهادهای هم‌عنوان با داده‌ی محلی ادغام می‌شوند؛ موارد جدیدِ ثبت‌شده توسط
  /// شهروندان هم اضافه می‌شوند. هر خطا یعنی آفلاین هستیم و داده‌ی محلی کافی است.
  Future<void> refreshPopularSuggestionsFromServer() async {
    try {
      final remote = await PopularSuggestionsApi.fetchPopular();
      if (remote.isEmpty) return;

      final byTitle = {for (final s in _suggestions) s.title: s};
      final merged = <Suggestion>[];
      final mergedTitles = <String>{};
      for (final item in remote) {
        final title = (item['title'] ?? '').toString();
        final local = byTitle[title];
        if (local != null) {
          final votes = (item['supportCount'] as num?)?.toInt();
          merged.add(local.copyWith(votes: votes ?? local.votes));
        } else {
          merged.add(_suggestionFromRemote(item));
        }
        mergedTitles.add(title);
      }
      merged.addAll(_suggestions.where((s) => !mergedTitles.contains(s.title)));
      _suggestions = merged;
      notifyListeners();
    } catch (_) {
      // آفلاین — داده‌ی نمایشی محلی.
    }
  }

  Suggestion _suggestionFromRemote(Map<String, dynamic> item) {
    final serverId = (item['id'] as num?)?.toInt();
    final authorName = (item['authorName'] ?? '').toString();
    final authorCity = (item['authorCity'] ?? '').toString();
    final createdAt = DateTime.tryParse(
      (item['createdAt'] ?? '').toString().replaceFirst(' ', 'T'),
    );
    final repStatusKey = (item['repStatus'] ?? item['rep_status'] ?? '')
        .toString()
        .trim();
    final status = switch (repStatusKey) {
      'reviewing' => SuggestionStatus.reviewing,
      'accepted' => SuggestionStatus.accepted,
      'rejected' => SuggestionStatus.rejected,
      'done' => SuggestionStatus.done,
      'fresh' => SuggestionStatus.fresh,
      _ => switch ((item['status'] ?? 'published').toString()) {
          'rejected' => SuggestionStatus.rejected,
          'closed' || 'archived' => SuggestionStatus.done,
          'under_review' => SuggestionStatus.reviewing,
          'pending' => SuggestionStatus.fresh,
          _ => SuggestionStatus.fresh,
        },
    };
    final timelineRaw = item['timeline'] is List ? (item['timeline'] as List) : const [];
    final timeline = timelineRaw.whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();

    return Suggestion(
      id: 'SVR-$serverId',
      citizen: Citizen(
        id: 'c-svr-$serverId',
        fullName: authorName.isEmpty ? 'شهروند' : authorName,
        city: authorCity,
      ),
      title: (item['title'] ?? '').toString(),
      description: (item['description'] ?? '').toString(),
      category: (item['suggestionType'] ?? '').toString(),
      dateLabel: createdAt != null ? JalaliDates.formatDate(createdAt) : '—',
      timeAgo: _timeAgo(createdAt),
      votes: (item['supportCount'] as num?)?.toInt() ?? 0,
      status: status,
      attachmentUrl: (item['attachment_url'] ?? item['attachmentUrl'])?.toString(),
      attachmentName: (item['attachment_name'] ?? item['attachmentName'])?.toString(),
      attachmentSize: (item['attachment_size'] ?? item['attachmentSize'] as num?)?.toInt(),
      attachmentMime: (item['attachment_mime'] ?? item['attachmentMime'])?.toString(),
      officialResponse: (item['official_response'] ?? item['officialResponse'])?.toString(),
      officialResponseAt: (item['official_response_at'] ?? item['officialResponseAt'])?.toString(),
      clarificationAnswer: (item['clarification_answer'] ?? item['clarificationAnswer'])?.toString(),
      clarificationAttachmentUrl: (item['clarification_attachment_url'] ?? item['clarificationAttachmentUrl'])?.toString(),
      timeline: timeline,
    );
  }

  static String _timeAgo(DateTime? date) {
    if (date == null) return '';
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return 'چند لحظه پیش';
    if (diff.inHours < 24) return '${toPersianNumber(diff.inHours)} ساعت پیش';
    if (diff.inDays < 30) return '${toPersianNumber(diff.inDays)} روز پیش';
    if (diff.inDays < 365) return '${toPersianNumber(diff.inDays ~/ 30)} ماه پیش';
    return '${toPersianNumber(diff.inDays ~/ 365)} سال پیش';
  }

  // --- جست‌وجوی مستقیم -----------------------------------------------------
  RepContactRequest? contactRequestById(String id) {
    ensureSeeded();
    for (final c in _contactRequests) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// به‌روزرسانی وضعیت یک درخواست ارتباط (پذیرش/رد/اطلاعات بیشتر/تعیین زمان).
  Future<void> updateContactRequest(
    String id, {
    ContactActionStatus? status,
    String? scheduledTimeLabel,
    String? note,
  }) async {
    final index = _contactRequests.indexWhere((c) => c.id == id);
    if (index == -1) return;
    final current = _contactRequests[index];
    final nextStatus = status ?? current.status;

    if (remoteEnabled) {
      final updated = await OfficeCitizenApi.reviewContact(
        id: id,
        status: OfficeCitizenApi.statusToApi(nextStatus),
        note: note,
        scheduledLabel: scheduledTimeLabel,
      );
      if (updated != null) {
        _contactRequests[index] = updated;
        notifyListeners();
        return;
      }
    }

    _contactRequests[index] = current.copyWith(
      status: nextStatus,
      scheduledTimeLabel: scheduledTimeLabel ?? current.scheduledTimeLabel,
      notes: note == null || note.trim().isEmpty
          ? current.notes
          : [...current.notes, note.trim()],
    );
    notifyListeners();
  }

  CitizenRequest? requestById(String id) {
    for (final r in _requests) {
      if (r.id == id) return r;
    }
    return null;
  }

  Suggestion? suggestionById(String id) {
    for (final s in _suggestions) {
      if (s.id == id) return s;
    }
    return null;
  }

  Conversation? conversationById(String id) {
    for (final c in _conversations) {
      if (c.id == id) return c;
    }
    return null;
  }

  Activity? activityById(String id) {
    for (final a in _activities) {
      if (a.id == id) return a;
    }
    return null;
  }

  Promise? promiseById(String id) {
    for (final p in _promises) {
      if (p.id == id) return p;
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Profile
  // ---------------------------------------------------------------------------
  void updateRepresentative(Representative updated) {
    _representative = updated;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // درخواست‌ها
  // ---------------------------------------------------------------------------
  void _replaceRequest(CitizenRequest updated) {
    final index = _requests.indexWhere((r) => r.id == updated.id);
    if (index == -1) return;
    _requests[index] = updated;
    notifyListeners();
  }

  Future<bool> updateRequestStatus(String id, RequestStatus status) async {
    final request = requestById(id);
    if (request == null) return false;

    if (remoteEnabled) {
      final remote = await OfficeCasesApi.setStatus(id: id, status: status);
      if (remote != null) {
        _replaceRequest(remote);
        return true;
      }
      return false;
    }

    _replaceRequest(
      request.copyWith(
        status: status,
        timeline: [
          ...request.timeline,
          TimelineEvent(
            title: 'تغییر وضعیت به «${status.label}»',
            dateLabel: JalaliDates.nowLabel(),
            kind: TimelineKind.status,
          ),
        ],
      ),
    );
    return true;
  }

  Future<bool> respondToRequest(String id, String text) async {
    final request = requestById(id);
    if (request == null) return false;

    if (remoteEnabled) {
      final remote = await OfficeCasesApi.respond(id: id, text: text);
      if (remote != null) {
        _replaceRequest(remote);
        return true;
      }
      return false;
    }

    final now = JalaliDates.nowLabel();
    _replaceRequest(
      request.copyWith(
        status: RequestStatus.responded,
        responses: [
          ...request.responses,
          ResponseEntry(
            text: text,
            dateLabel: now,
            author: _representative.greetingName.isEmpty
                ? 'دفتر نماینده'
                : _representative.greetingName,
          ),
        ],
        timeline: [
          ...request.timeline,
          TimelineEvent(
            title: 'ارسال پاسخ به شهروند',
            dateLabel: now,
            kind: TimelineKind.response,
          ),
        ],
      ),
    );
    return true;
  }

  Future<bool> addRequestNote(String id, String text) async {
    final request = requestById(id);
    if (request == null) return false;

    if (remoteEnabled) {
      final remote = await OfficeCasesApi.addNote(id: id, text: text);
      if (remote != null) {
        _replaceRequest(remote);
        return true;
      }
      return false;
    }

    final now = JalaliDates.nowLabel();
    _replaceRequest(
      request.copyWith(
        notes: [...request.notes, NoteEntry(text: text, dateLabel: now)],
        timeline: [
          ...request.timeline,
          TimelineEvent(
            title: 'ثبت یادداشت داخلی',
            dateLabel: now,
            kind: TimelineKind.note,
          ),
        ],
      ),
    );
    return true;
  }

  Future<bool> referRequest(String id, String organization) async {
    final request = requestById(id);
    if (request == null) return false;

    if (remoteEnabled) {
      final remote =
          await OfficeCasesApi.refer(id: id, organization: organization);
      if (remote != null) {
        _replaceRequest(remote);
        return true;
      }
      return false;
    }

    final now = JalaliDates.nowLabel();
    _replaceRequest(
      request.copyWith(
        status: RequestStatus.following,
        referredTo: organization,
        timeline: [
          ...request.timeline,
          TimelineEvent(
            title: 'ارجاع به $organization',
            dateLabel: now,
            kind: TimelineKind.referral,
          ),
        ],
      ),
    );
    return true;
  }

  // ---------------------------------------------------------------------------
  // پیشنهادها
  // ---------------------------------------------------------------------------
  Future<bool> updateSuggestionStatus(String id, SuggestionStatus status) async {
    final suggestion = suggestionById(id);
    if (suggestion == null) return false;
    final index = _suggestions.indexWhere((s) => s.id == id);

    final remoteId = int.tryParse(id.replaceFirst(RegExp(r'^SVR-'), ''));
    if (remoteEnabled && remoteId != null && remoteId > 0) {
      final remote = await PopularSuggestionsApi.reviewStatus(
        suggestionId: remoteId,
        status: status.name,
      );
      if (remote != null) {
        _suggestions[index] = _suggestionFromRemote(remote);
        notifyListeners();
        return true;
      }
    }

    _suggestions[index] = suggestion.copyWith(status: status);
    notifyListeners();
    return remoteEnabled == false;
  }

  // ---------------------------------------------------------------------------
  // فعالیت‌ها (از صفحه عمومی نماینده)
  // ---------------------------------------------------------------------------
  void ensureActivitiesSynced() {
    ensureSeeded();
    if (!remoteEnabled || _activitiesSyncStarted) return;
    _activitiesSyncStarted = true;
    refreshActivitiesFromServer();
  }

  Future<void> refreshActivitiesFromServer() async {
    if (!remoteEnabled) return;
    _activitiesSyncStarted = true;
    try {
      final posts = await RepPostsApi.fetchMyActivityReports();
      _activities = posts.map(_activityFromPost).toList(growable: false);
      notifyListeners();
    } on Object {
      // آفلاین — لیست محلی حفظ می‌شود.
    }
  }

  Activity _activityFromPost(RepApiPost post) {
    final created = DateTime.tryParse(
      (post.createdAt ?? '').replaceFirst(' ', 'T'),
    );
    final plain = post.body
        .replaceAll(RegExp(r'!\[.*?\]\(.*?\)'), '')
        .replaceAll(RegExp(r'\[([^\]]+)\]\([^)]+\)'), r'$1')
        .replaceAll(RegExp(r'[#>*_`-]'), '')
        .trim();
    final title = (post.title ?? '').trim().isNotEmpty
        ? post.title!.trim()
        : (plain.isEmpty
            ? (post.channel == 'report' ? 'گزارش' : 'فعالیت')
            : (plain.length > 48 ? '${plain.substring(0, 48)}…' : plain));
    return Activity(
      id: 'act-${post.id}',
      category: _categoryFromTopic(post.topic, post.channel),
      title: title,
      dateLabel: created != null ? JalaliDates.formatDate(created) : '—',
      description: plain,
      location: (post.topic ?? '').trim(),
      timeLabel: created != null
          ? '${created.hour.toString().padLeft(2, '0')}:${created.minute.toString().padLeft(2, '0')}'
          : '',
      imageCount: RegExp(r'!\[.*?\]\(.*?\)').allMatches(post.body).length,
    );
  }

  static ActivityCategory _categoryFromTopic(String? topic, String channel) {
    final t = (topic ?? '').trim();
    if (t.contains('پارلمان') || t.contains('مجلس')) {
      return ActivityCategory.parliamentary;
    }
    if (t.contains('جلسه')) return ActivityCategory.sessions;
    if (t.contains('بازدید')) return ActivityCategory.visits;
    if (t.contains('سخنرانی')) return ActivityCategory.speeches;
    if (t.contains('ملاقات')) return ActivityCategory.meetings;
    if (channel == 'report') return ActivityCategory.constituency;
    return ActivityCategory.constituency;
  }

  // ---------------------------------------------------------------------------
  // پیام‌ها
  // ---------------------------------------------------------------------------
  void markConversationRead(String id) {
    final conversation = conversationById(id);
    if (conversation == null) return;
    final index = _conversations.indexWhere((c) => c.id == id);
    if (index == -1) return;

    final updatedMessages = conversation.messages.map((m) {
      if (!m.fromRep && !m.isSeen) {
        return m.copyWith(isSeen: true, seenAt: DateTime.now());
      }
      return m;
    }).toList();

    _conversations[index] = conversation.copyWith(
      unread: 0,
      messages: updatedMessages,
    );
    notifyListeners();

    if (remoteEnabled) {
      final citizenId = int.tryParse(conversation.citizen.id) ?? 0;
      if (citizenId > 0) {
        OfficeCitizenApi.markChatRead(citizenId);
      }
    }
  }

  Future<void> loadConversationMessages(String conversationId) async {
    final conversation = conversationById(conversationId);
    if (conversation == null) return;
    final citizenId = int.tryParse(conversation.citizen.id) ?? 0;
    if (!remoteEnabled || citizenId <= 0) return;
    final msgs = await OfficeCitizenApi.fetchMessages(citizenId);
    final index = _conversations.indexWhere((c) => c.id == conversationId);
    if (index == -1) return;
    final lastPreview = msgs.isEmpty
        ? conversation.lastMessage
        : (msgs.last.text.trim().isNotEmpty
            ? msgs.last.text
            : (msgs.last.hasAttachment
                ? (msgs.last.isImageAttachment
                    ? 'عکس'
                    : 'فایل: ${msgs.last.attachmentName ?? 'پیوست'}')
                : conversation.lastMessage));
    _conversations[index] = conversation.copyWith(
      messages: msgs,
      unread: 0,
      lastMessage: lastPreview,
      lastMessageFromRep: msgs.isNotEmpty ? msgs.last.fromRep : conversation.lastMessageFromRep,
      lastMessageSeen: msgs.isNotEmpty ? msgs.last.isSeen : conversation.lastMessageSeen,
    );
    notifyListeners();
  }

  Future<void> sendMessage(String conversationId, String text) async {
    final conversation = conversationById(conversationId);
    if (conversation == null || text.trim().isEmpty) return;
    final index = _conversations.indexWhere((c) => c.id == conversationId);
    final trimmed = text.trim();

    if (remoteEnabled) {
      final citizenId = int.tryParse(conversation.citizen.id) ?? 0;
      if (citizenId > 0) {
        final sent = await OfficeCitizenApi.sendMessage(
          citizenUserId: citizenId,
          body: trimmed,
        );
        if (sent != null) {
          _conversations[index] = conversation.copyWith(
            unread: 0,
            lastMessage: trimmed,
            lastMessageFromRep: true,
            lastMessageSeen: false,
            timeLabel: sent.timeLabel,
            messages: [...conversation.messages, sent],
          );
          notifyListeners();
          return;
        }
      }
    }

    _conversations[index] = conversation.copyWith(
      unread: 0,
      lastMessage: trimmed,
      lastMessageFromRep: true,
      lastMessageSeen: false,
      timeLabel: 'لحظاتی پیش',
      messages: [
        ...conversation.messages,
        ChatMessage(
          text: trimmed,
          timeLabel: JalaliDates.formatTime(DateTime.now()),
          fromRep: true,
          isSeen: false,
        ),
      ],
    );
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // فعالیت‌ها
  // ---------------------------------------------------------------------------
  void addActivity(Activity activity) {
    _activities.insert(0, activity);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // وعده‌ها
  // ---------------------------------------------------------------------------
  void ensurePromisesSynced() {
    ensureSeeded();
    if (!remoteEnabled || _promisesSyncStarted) return;
    _promisesSyncStarted = true;
    refreshPromisesFromServer();
  }

  Future<void> refreshPromisesFromServer() async {
    if (!remoteEnabled) return;
    _promisesSyncStarted = true;
    try {
      final items = await RepPromisesApi.fetchAll();
      _promises = items;
      notifyListeners();
    } on Object {
      // آفلاین: لیست محلی کافی است.
    }
  }

  Future<bool> addPromiseProgress(
    String id, {
    required String title,
    required String description,
    required int progress,
  }) async {
    final promise = promiseById(id);
    if (promise == null) return false;
    final clamped = progress.clamp(0, 100);

    if (remoteEnabled) {
      final remote = await RepPromisesApi.addProgress(
        id: id,
        title: title,
        description: description,
        progress: clamped,
      );
      if (remote != null) {
        final index = _promises.indexWhere((p) => p.id == id);
        if (index != -1) {
          _promises[index] = remote;
          notifyListeners();
        }
        return true;
      }
      return false;
    }

    final status = switch (clamped) {
      100 => PromiseStatus.done,
      0 => PromiseStatus.planned,
      _ => PromiseStatus.inProgress,
    };
    final index = _promises.indexWhere((p) => p.id == id);
    _promises[index] = promise.copyWith(
      progress: clamped,
      status: status,
      updates: [
        ...promise.updates,
        ProgressUpdate(
          title: title.trim(),
          description: description.trim(),
          dateLabel: JalaliDates.nowLabel(),
          progressAfter: clamped,
        ),
      ],
    );
    notifyListeners();
    return true;
  }

  Future<Promise?> createPromise({
    required String title,
    required String description,
    String category = 'عمومی',
    String madeDateLabel = '',
    String dueDateLabel = '',
  }) async {
    ensureSeeded();
    if (remoteEnabled) {
      final remote = await RepPromisesApi.create(
        title: title,
        description: description,
        category: category,
        madeDateLabel: madeDateLabel,
        dueDateLabel: dueDateLabel,
      );
      if (remote == null) return null;
      _promises.insert(0, remote);
      notifyListeners();
      return remote;
    }
    final local = Promise(
      id: 'prm-${_nextWorkspaceSeq++}',
      title: title.trim(),
      description: description.trim(),
      category: category.trim().isEmpty ? 'عمومی' : category.trim(),
      madeDateLabel: madeDateLabel.isEmpty ? JalaliDates.nowLabel() : madeDateLabel,
      dueDateLabel: dueDateLabel,
      progress: 0,
      status: PromiseStatus.planned,
    );
    _promises.insert(0, local);
    notifyListeners();
    return local;
  }

  /// به‌روزرسانی آواتار محلی + نشست.
  void setAvatarUrl(String? url) {
    final resolved = url?.trim();
    _representative = _representative.copyWith(
      avatarUrl: (resolved != null && resolved.isNotEmpty) ? resolved : null,
      clearAvatarUrl: resolved == null || resolved.isEmpty,
    );
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // اعلان‌ها
  // ---------------------------------------------------------------------------
  void ensureNotificationsSynced() {
    ensureSeeded();
    if (!remoteEnabled || _notificationsSyncStarted) return;
    _notificationsSyncStarted = true;
    refreshNotificationsFromServer();
  }

  Future<void> refreshNotificationsFromServer() async {
    if (!remoteEnabled) return;
    _notificationsSyncStarted = true;
    try {
      final result = await NotificationsApi.fetchInbox();
      _notifications = result.items;
      notifyListeners();
    } on Object {
      // آفلاین: لیست محلی کافی است.
    }
  }

  Future<void> markNotificationRead(String id) async {
    final index = _notifications.indexWhere((n) => n.id == id);
    if (index == -1 || _notifications[index].read) return;

    if (remoteEnabled) {
      final remote = await NotificationsApi.markRead(id);
      if (remote != null) {
        _notifications[index] = remote;
        notifyListeners();
        return;
      }
    }

    _notifications[index] = _notifications[index].copyWith(read: true);
    notifyListeners();
  }

  Future<void> markAllNotificationsRead() async {
    if (remoteEnabled) {
      final remote = await NotificationsApi.markAllRead();
      if (remote != null) {
        _notifications = remote;
        notifyListeners();
        return;
      }
    }

    var changed = false;
    for (var i = 0; i < _notifications.length; i++) {
      if (!_notifications[i].read) {
        _notifications[i] = _notifications[i].copyWith(read: true);
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // تنظیمات اعلان + حریم خصوصی
  // ---------------------------------------------------------------------------
  final ValueNotifier<bool> notifyOnRequests = ValueNotifier(true);
  final ValueNotifier<bool> notifyOnMessages = ValueNotifier(true);
  final ValueNotifier<bool> notifyOnSessions = ValueNotifier(true);
  final ValueNotifier<bool> notifyOnDigest = ValueNotifier(false);
  final ValueNotifier<bool> privateMode = ValueNotifier(false);

  void ensureAppSettingsSynced() {
    ensureSeeded();
    if (!remoteEnabled || _appSettingsSyncStarted) return;
    _appSettingsSyncStarted = true;
    refreshAppSettingsFromServer();
  }

  Future<void> refreshAppSettingsFromServer() async {
    if (!remoteEnabled) return;
    _appSettingsSyncStarted = true;
    try {
      final settings = await NotificationsApi.fetchSettings();
      if (settings == null) return;
      _applySettingsMap(settings);
    } on Object {
      // آفلاین: مقادیر محلی کافی است.
    }
  }

  void _applySettingsMap(Map<String, bool> settings) {
    notifyOnRequests.value = settings['notifyOnRequests'] ?? notifyOnRequests.value;
    notifyOnMessages.value = settings['notifyOnMessages'] ?? notifyOnMessages.value;
    notifyOnSessions.value = settings['notifyOnSessions'] ?? notifyOnSessions.value;
    notifyOnDigest.value = settings['notifyOnDigest'] ?? notifyOnDigest.value;
    privateMode.value = settings['privateMode'] ?? privateMode.value;
  }

  /// تغییر یک سوئیچ تنظیمات؛ در حالت remote روی سرور ذخیره می‌شود.
  Future<bool> setAppSetting(String key, bool value) async {
    final previous = switch (key) {
      'notifyOnRequests' => notifyOnRequests.value,
      'notifyOnMessages' => notifyOnMessages.value,
      'notifyOnSessions' => notifyOnSessions.value,
      'notifyOnDigest' => notifyOnDigest.value,
      'privateMode' => privateMode.value,
      _ => null,
    };
    if (previous == null) return false;

    _setLocalSetting(key, value);

    if (!remoteEnabled) return true;

    final remote = await NotificationsApi.updateSettings({key: value});
    if (remote != null) {
      _applySettingsMap(remote);
      return true;
    }
    _setLocalSetting(key, previous);
    return false;
  }

  void _setLocalSetting(String key, bool value) {
    switch (key) {
      case 'notifyOnRequests':
        notifyOnRequests.value = value;
      case 'notifyOnMessages':
        notifyOnMessages.value = value;
      case 'notifyOnSessions':
        notifyOnSessions.value = value;
      case 'notifyOnDigest':
        notifyOnDigest.value = value;
      case 'privateMode':
        privateMode.value = value;
    }
  }

  // ===========================================================================
  // فضای کار نماینده — صفحه عمومی، فضای همکاران، قوانین، حوزه، حمایت، رسانه، آموزش
  // ===========================================================================

  // --- صفحه عمومی (شبکه اجتماعی‌طور) ---------------------------------------
  List<RepPagePost> get publicPosts => List.unmodifiable(_publicPosts);

  List<RepPagePost> get savedLives =>
      List.unmodifiable(_publicPosts.where((p) => p.isLive));

  RepPageStats get publicPageStats => RepPageStats(
        followerCount: 1284,
        postCount: _publicPosts.length,
        savedLiveCount: savedLives.length,
        totalLikes: _publicPosts.fold(0, (sum, p) => sum + p.likes),
      );

  /// انتشار مطالب عام در صفحه عمومی.
  RepPagePost publishPublicPost({
    required String title,
    required String body,
    RepPagePostKind kind = RepPagePostKind.text,
  }) {
    final post = RepPagePost(
      id: 'pub-${_nextWorkspaceSeq++}',
      kind: kind,
      title: title.trim(),
      body: body.trim(),
      dateLabel: JalaliDates.nowLabel(),
      likes: 0,
      views: 0,
    );
    _publicPosts.insert(0, post);
    notifyListeners();
    return post;
  }

  /// ذخیره لایو انجام‌شده در صفحه عمومی (مطابق خواسته کارفرما).
  RepPagePost saveLive({
    required String title,
    required String body,
    required int durationMin,
  }) {
    final post = RepPagePost(
      id: 'pub-${_nextWorkspaceSeq++}',
      kind: RepPagePostKind.live,
      title: title.trim(),
      body: body.trim(),
      dateLabel: JalaliDates.nowLabel(),
      mediaLabel: 'لایو-$_nextWorkspaceSeq.mp4',
      liveDurationMin: durationMin,
    );
    _publicPosts.insert(0, post);
    notifyListeners();
    return post;
  }

  // --- فضای همکاران ---------------------------------------------------------
  List<RepExperience> get experiences {
    ensureRepSpaceSynced();
    return List.unmodifiable(_experiences);
  }

  void ensureRepSpaceSynced() {
    ensureSeeded();
    if (!remoteEnabled || _repSpaceSyncStarted) return;
    _repSpaceSyncStarted = true;
    refreshRepSpaceFromServer();
  }

  Future<void> refreshRepSpaceFromServer() async {
    if (!remoteEnabled) return;
    _repSpaceSyncStarted = true;
    try {
      final experiences = await RepSpaceApi.fetchExperiences();
      final topics = await RepSpaceApi.fetchHotTopics();
      _experiences = experiences;
      _hotTopics = topics;
      notifyListeners();
    } on Object {
      // آفلاین
    }
  }

  // --- شبکه نمایندگان -------------------------------------------------------
  List<RepNetworkRoom> get networkRooms {
    ensureSeeded();
    ensureRepNetworkSynced();
    return List.unmodifiable(_networkRooms);
  }

  int get networkUnreadTotal {
    ensureSeeded();
    ensureRepNetworkSynced();
    return _networkRooms.fold<int>(0, (sum, r) => sum + r.unread);
  }

  RepNetworkRoom? networkRoomById(String id) {
    ensureSeeded();
    ensureRepNetworkSynced();
    for (final room in _networkRooms) {
      if (room.id == id) return room;
    }
    return null;
  }

  List<RepNetworkMessage> networkMessagesFor(String roomId) {
    ensureSeeded();
    ensureRepNetworkSynced();
    return List.unmodifiable(
      _networkMessages.where((m) => m.roomId == roomId),
    );
  }

  void ensureRepNetworkSynced() {
    ensureSeeded();
    if (!remoteEnabled || _repNetworkSyncStarted) return;
    _repNetworkSyncStarted = true;
    unawaited(refreshRepNetworkFromServer());
    _startRepNetworkPolling();
  }

  Future<void> refreshRepNetworkFromServer() async {
    if (!remoteEnabled) return;
    _repNetworkSyncStarted = true;
    try {
      final room = await RepNetworkApi().fetchRoom();
      final msgs = await RepNetworkApi().fetchMessages(limit: 50);
      final mappedRoom = _mapNetworkRoom(room);
      final mappedMsgs = msgs.map(_mapNetworkMessage).toList();
      final roomIdx = _networkRooms.indexWhere((r) => r.id == mappedRoom.id);
      if (roomIdx == -1) {
        _networkRooms = [mappedRoom, ..._networkRooms];
      } else {
        _networkRooms[roomIdx] = mappedRoom;
      }
      _networkMessages = mappedMsgs;
      notifyListeners();
    } on Object {
      // در حالت آفلاین داده‌های محلی یا کش شده استفاده می‌شود.
    }
  }

  void _startRepNetworkPolling() {
    _repNetworkPollTimer?.cancel();
    _repNetworkPollTimer = Timer.periodic(const Duration(seconds: 4), (_) async {
      if (!remoteEnabled) return;
      await _pollNewNetworkMessages();
    });
  }

  Future<void> _pollNewNetworkMessages() async {
    if (!remoteEnabled) return;
    try {
      int? newestId;
      for (final m in _networkMessages) {
        final parsed = int.tryParse(m.id);
        if (parsed != null && (newestId == null || parsed > newestId)) {
          newestId = parsed;
        }
      }
      final newMsgs = await RepNetworkApi().fetchMessages(afterId: newestId, limit: 30);
      if (newMsgs.isNotEmpty) {
        final mapped = newMsgs.map(_mapNetworkMessage).toList();
        final existingIds = _networkMessages.map((m) => m.id).toSet();
        final toAdd = mapped.where((m) => !existingIds.contains(m.id)).toList();
        if (toAdd.isNotEmpty) {
          _networkMessages = [..._networkMessages, ...toAdd];
          notifyListeners();
        }
      }
    } on Object {
      // خطا در فراخوانی پس‌زمینه نادیده گرفته می‌شود.
    }
  }

  RepNetworkRoom _mapNetworkRoom(NetworkRoom r) {
    return RepNetworkRoom(
      id: r.id.toString(),
      scope: RepNetworkScope.province,
      title: r.title.isNotEmpty ? r.title : 'گفتگوی استان ${r.provinceName}',
      subtitle: 'استان ${r.provinceName}',
      memberCount: 0,
    );
  }

  RepNetworkMessage _mapNetworkMessage(NetworkMessage m) {
    final isImg = m.type == 'image';
    final timeLabel = JalaliDates.formatTime(m.createdAt);
    return RepNetworkMessage(
      id: m.id.toString(),
      roomId: m.roomId.toString(),
      authorId: m.author.id.toString(),
      authorName: m.author.displayName,
      authorDistrict: m.author.cityName ?? '',
      kind: isImg ? RepNetworkMessageKind.image : RepNetworkMessageKind.text,
      timeLabel: timeLabel.isNotEmpty ? timeLabel : JalaliDates.nowLabel(),
      isMine: m.isMine,
      body: m.body ?? '',
      mediaAsset: m.imageUrl,
      receipt: RepMessageReceipt.seen,
      replyTo: m.replyTo != null
          ? RepNetworkReplyPreview(
              id: m.replyTo!.id.toString(),
              authorName: m.replyTo!.authorDisplayName,
              snippet: m.replyTo!.body ?? '',
            )
          : null,
    );
  }

  void markNetworkRoomRead(String roomId) {
    final index = _networkRooms.indexWhere((r) => r.id == roomId);
    if (index < 0) return;
    if (_networkRooms[index].unread == 0) return;
    _networkRooms[index] = _networkRooms[index].copyWith(unread: 0);

    for (var i = 0; i < _networkMessages.length; i++) {
      final msg = _networkMessages[i];
      if (msg.roomId != roomId || msg.isMine) continue;
      if (msg.seenByNames.contains('من')) continue;
      _networkMessages[i] = msg.copyWith(
        seenByCount: msg.seenByCount + 1,
        seenByNames: [...msg.seenByNames, 'من'],
      );
    }
    notifyListeners();
  }

  Future<RepNetworkMessage> sendNetworkText({
    required String roomId,
    required String body,
    RepNetworkReplyPreview? replyTo,
  }) async {
    ensureSeeded();
    final clean = body.trim();
    if (remoteEnabled) {
      final replyId = replyTo != null ? int.tryParse(replyTo.id) : null;
      try {
        final serverMsg = await RepNetworkApi().sendText(
          body: clean,
          replyToId: replyId,
        );
        final mapped = _mapNetworkMessage(serverMsg);
        _networkMessages = [..._networkMessages, mapped];
        _touchNetworkRoom(roomId, preview: mapped.previewText, timeLabel: mapped.timeLabel);
        notifyListeners();
        return mapped;
      } on Object {
        // در صورت خطای شبکه، ثبت محلی
      }
    }
    return _appendNetworkMessage(
      roomId: roomId,
      kind: RepNetworkMessageKind.text,
      body: clean,
      replyTo: replyTo,
    );
  }

  Future<RepNetworkMessage> sendNetworkMedia({
    required String roomId,
    required RepNetworkMessageKind kind,
    required String localPath,
    String caption = '',
    RepNetworkReplyPreview? replyTo,
  }) async {
    assert(
      kind == RepNetworkMessageKind.image || kind == RepNetworkMessageKind.video,
    );
    return _appendNetworkMessage(
      roomId: roomId,
      kind: kind,
      body: caption.trim(),
      localMediaPath: localPath,
      replyTo: replyTo,
    );
  }

  RepNetworkMessage _appendNetworkMessage({
    required String roomId,
    required RepNetworkMessageKind kind,
    required String body,
    String? localMediaPath,
    RepNetworkReplyPreview? replyTo,
  }) {
    ensureSeeded();
    final now = DateTime.now();
    final timeLabel =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    final msg = RepNetworkMessage(
      id: 'rnm-${_nextWorkspaceSeq++}',
      roomId: roomId,
      authorId: 'me',
      authorName: 'من',
      authorDistrict: _representative.district,
      kind: kind,
      body: body,
      localMediaPath: localMediaPath,
      timeLabel: timeLabel,
      isMine: true,
      replyTo: replyTo,
      receipt: RepMessageReceipt.sent,
    );
    _networkMessages = [..._networkMessages, msg];
    _touchNetworkRoom(roomId, preview: msg.previewText, timeLabel: timeLabel);

    if (!remoteEnabled) {
      // شبیه‌سازی تحویل و سین گروهی بعد از لحظه‌ای کوتاه در دمو
      Future<void>.delayed(const Duration(milliseconds: 600), () {
        _upgradeReceipt(msg.id, RepMessageReceipt.delivered);
      });
      Future<void>.delayed(const Duration(milliseconds: 1800), () {
        _upgradeReceipt(
          msg.id,
          RepMessageReceipt.seen,
          seenByCount: 2,
          seenByNames: const ['دکتر رضا نوری', 'مهندس سارا کاظمی'],
        );
      });
    }

    notifyListeners();
    return msg;
  }

  void _touchNetworkRoom(
    String roomId, {
    required String preview,
    required String timeLabel,
  }) {
    final index = _networkRooms.indexWhere((r) => r.id == roomId);
    if (index < 0) return;
    _networkRooms[index] = _networkRooms[index].copyWith(
      lastPreview: preview,
      lastTimeLabel: timeLabel,
      unread: 0,
    );
  }

  void _upgradeReceipt(
    String messageId,
    RepMessageReceipt receipt, {
    int? seenByCount,
    List<String>? seenByNames,
  }) {
    final index = _networkMessages.indexWhere((m) => m.id == messageId);
    if (index < 0) return;
    final current = _networkMessages[index];
    if (current.receipt.index >= receipt.index) return;
    final updated = List<RepNetworkMessage>.of(_networkMessages);
    updated[index] = current.copyWith(
      receipt: receipt,
      seenByCount: seenByCount ?? current.seenByCount,
      seenByNames: seenByNames ?? current.seenByNames,
    );
    _networkMessages = updated;
    notifyListeners();
  }

  /// تجربه‌های یک موضوع (مثلاً «انرژی») — خالی بودن موضوع یعنی همه.
  List<RepExperience> experiencesByTopic(String topic) {
    if (topic.isEmpty) return experiences;
    return List.unmodifiable(
      _experiences.where((e) => e.topic == topic),
    );
  }

  Set<String> get experienceTopics =>
      _experiences.map((e) => e.topic).toSet();

  /// اشتراک‌گذاری تجربه با همکاران — روی سرور با scope=colleagues.
  Future<RepExperience?> shareExperience({
    required String topic,
    required String title,
    required String body,
    String periodLabel = '',
    bool isVeteran = false,
  }) async {
    ensureSeeded();
    if (remoteEnabled) {
      final remote = await RepSpaceApi.shareExperience(
        topic: topic.trim().isEmpty ? 'عمومی' : topic.trim(),
        title: title.trim(),
        body: body.trim(),
      );
      if (remote != null) {
        final me = _representative.greetingName.isEmpty
            ? 'من'
            : '${_representative.greetingName} (من)';
        final mine = RepExperience(
          id: remote.id,
          authorName: me,
          topic: remote.topic,
          title: remote.title,
          body: remote.body,
          timeAgo: 'لحظاتی پیش',
          likes: remote.likes,
          periodLabel: periodLabel.trim(),
          isVeteran: isVeteran,
        );
        _experiences.insert(0, mine);
        notifyListeners();
        return mine;
      }
    }

    final experience = RepExperience(
      id: 'exp-${_nextWorkspaceSeq++}',
      authorName: _representative.greetingName.isEmpty
          ? 'من'
          : '${_representative.greetingName} (من)',
      topic: topic.trim().isEmpty ? 'عمومی' : topic.trim(),
      title: title.trim(),
      body: body.trim(),
      timeAgo: 'لحظاتی پیش',
      periodLabel: periodLabel.trim(),
      isVeteran: isVeteran,
    );
    _experiences.insert(0, experience);
    notifyListeners();
    return experience;
  }

  Future<void> toggleExperienceLike(String id) async {
    final index = _experiences.indexWhere((e) => e.id == id);
    if (index == -1) return;
    final experience = _experiences[index];
    final liked = !experience.likedByMe;
    _experiences[index] = experience.copyWith(
      likes: experience.likes + (liked ? 1 : -1),
      likedByMe: liked,
    );
    notifyListeners();

    final postId = int.tryParse(id.replaceFirst(RegExp(r'^exp-'), ''));
    if (remoteEnabled && postId != null && postId > 0) {
      final remoteLiked = await RepSpaceApi.toggleExperienceLike(postId);
      if (remoteLiked == null) {
        _experiences[index] = experience;
        notifyListeners();
      } else if (remoteLiked != liked) {
        _experiences[index] = experience.copyWith(
          likes: experience.likes + (remoteLiked ? 1 : -1),
          likedByMe: remoteLiked,
        );
        notifyListeners();
      }
    }
  }

  // --- موضوعات پرتکرار ------------------------------------------------------
  List<HotTopic> get hotTopics {
    ensureRepSpaceSynced();
    final list = List<HotTopic>.of(_hotTopics)
      ..sort((a, b) => b.confirmCount.compareTo(a.confirmCount));
    return list;
  }

  /// معرفی موضوع پرتکرار جدید.
  Future<HotTopic?> flagHotTopic({
    required String title,
    required String description,
    required String domainLabel,
    required int inquiryCount,
  }) async {
    ensureSeeded();
    if (remoteEnabled) {
      final remote = await RepSpaceApi.createHotTopic(
        title: title.trim(),
        description: description.trim(),
        domain: domainLabel,
        citizenInquiries: inquiryCount,
      );
      if (remote != null) {
        final named = HotTopic(
          id: remote.id,
          title: remote.title,
          description: remote.description,
          domainLabel: remote.domainLabel,
          inquiryCount: remote.inquiryCount,
          confirmCount: remote.confirmCount < 1 ? 1 : remote.confirmCount,
          status: remote.status,
          raisedByName: _representative.greetingName.isEmpty
              ? 'من'
              : _representative.greetingName,
          raisedAtLabel: remote.raisedAtLabel,
          confirmedByMe: true,
        );
        _hotTopics.insert(0, named);
        notifyListeners();
        return named;
      }
    }

    final topic = HotTopic(
      id: 'topic-${_nextWorkspaceSeq++}',
      title: title.trim(),
      description: description.trim(),
      domainLabel: domainLabel,
      inquiryCount: inquiryCount,
      confirmCount: 1,
      status: HotTopicStatus.open,
      raisedByName: _representative.greetingName.isEmpty
          ? 'من'
          : _representative.greetingName,
      raisedAtLabel: JalaliDates.nowLabel(),
      confirmedByMe: true,
    );
    _hotTopics.insert(0, topic);
    notifyListeners();
    return topic;
  }

  /// تأیید موضوع توسط این نماینده.
  Future<void> confirmHotTopic(String id) async {
    final index = _hotTopics.indexWhere((t) => t.id == id);
    if (index == -1) return;
    final topic = _hotTopics[index];
    if (topic.confirmedByMe) return;

    _hotTopics[index] = topic.copyWith(
      confirmCount: topic.confirmCount + 1,
      confirmedByMe: true,
    );
    notifyListeners();

    final topicId = int.tryParse(id.replaceFirst(RegExp(r'^topic-'), ''));
    if (remoteEnabled && topicId != null && topicId > 0) {
      final remote = await RepSpaceApi.confirmHotTopic(topicId);
      if (remote != null) {
        _hotTopics[index] = remote.copyWith(confirmedByMe: true);
        notifyListeners();
      }
    }
  }

  Future<void> setHotTopicStatus(String id, HotTopicStatus status) async {
    final index = _hotTopics.indexWhere((t) => t.id == id);
    if (index == -1) return;
    final previous = _hotTopics[index];
    _hotTopics[index] = previous.copyWith(status: status);
    notifyListeners();

    final topicId = int.tryParse(id.replaceFirst(RegExp(r'^topic-'), ''));
    if (remoteEnabled && topicId != null && topicId > 0) {
      final remote = await RepSpaceApi.setHotTopicStatus(
        topicId: topicId,
        status: status,
      );
      if (remote != null) {
        _hotTopics[index] = remote.copyWith(
          confirmedByMe: previous.confirmedByMe,
        );
        notifyListeners();
      } else {
        _hotTopics[index] = previous;
        notifyListeners();
      }
    }
  }

  // --- بانک قوانین + هوش مصنوعی --------------------------------------------
  List<LawEntry> get laws => List.unmodifiable(_laws);

  List<LawEntry> searchLaws(String query) {
    final q = query.trim();
    if (q.isEmpty) return laws;
    return List.unmodifiable(
      _laws.where(
        (law) =>
            law.title.contains(q) || law.subject.contains(q) || law.summary.contains(q),
      ),
    );
  }

  LawEntry? lawById(String id) {
    for (final law in _laws) {
      if (law.id == id) return law;
    }
    return null;
  }

  /// «سرگذشت قانون» — در دمو همان‌جا ساخته می‌شود؛ در نسخه نهایی از
  /// بک‌اند (تحلیل هوش مصنوعی) دریافت می‌شود. کش محلی حفظ می‌شود.
  LawHistory lawHistory(String lawId) {
    final cached = _lawHistories[lawId];
    if (cached != null) return cached;
    if (lawById(lawId) == null) {
      throw StateError('قانون یافت نشد: $lawId');
    }
    final history = LawHistory(
      lawId: lawId,
      summary: '',
      timeline: const [],
      generatedAtLabel: '',
    );
    _lawHistories[lawId] = history;
    return history;
  }

  // --- حوزه تخصصی -----------------------------------------------------------
  RepFieldDomain get selectedDomain => _selectedDomain;

  List<ResearchReport> get fieldReports {
    ensureFieldSynced();
    return List.unmodifiable(_fieldReports);
  }

  List<FieldNewsItem> get fieldNews {
    ensureFieldSynced();
    return List.unmodifiable(_fieldNews);
  }

  void ensureFieldSynced() {
    ensureSeeded();
    if (!remoteEnabled || _fieldSyncStarted) return;
    _fieldSyncStarted = true;
    refreshFieldFromServer();
  }

  Future<void> refreshFieldFromServer() async {
    if (!remoteEnabled) return;
    _fieldSyncStarted = true;
    try {
      final snap = await RepFieldApi.fetchMyField();
      if (snap != null) {
        _applyFieldSnapshot(snap);
      }
      final mine = await ResearchFeedbackApi.fetchMine();
      if (mine.isNotEmpty) {
        _researchFeedback = mine;
      }
      notifyListeners();
    } on Object {
      // آفلاین
    }
  }

  void _applyFieldSnapshot(RepFieldSnapshot snap) {
    if (snap.domainKey != null && snap.domainKey!.isNotEmpty) {
      _selectedDomain = RepFieldDomain.fromKey(snap.domainKey!);
    }
    _fieldReports = List.of(snap.reports);
    _fieldNews = List.of(snap.news);
  }

  Future<void> setFieldDomain(RepFieldDomain domain) async {
    if (domain == _selectedDomain && _fieldSyncStarted) {
      // حتی اگر همان حوزه باشد، تازه می‌کنیم
    }
    _selectedDomain = domain;
    notifyListeners();
    if (!remoteEnabled) return;
    final snap = await RepFieldApi.setField(domainKey: domain.key);
    if (snap != null) {
      _applyFieldSnapshot(snap);
      notifyListeners();
    }
  }

  List<ResearchCenterFeedback> get researchFeedback {
    ensureSeeded();
    return List.unmodifiable(_researchFeedback);
  }

  /// ثبت پیشنهاد/انتقاد برای مرکز پژوهش — محلی + تلاش برای ارسال به سرور.
  Future<ResearchCenterFeedback> submitResearchFeedback({
    required ResearchFeedbackKind kind,
    required String subject,
    required String body,
  }) async {
    ensureSeeded();
    final local = ResearchCenterFeedback(
      id: 'rcf-${_nextWorkspaceSeq++}',
      kind: kind,
      domainKey: _selectedDomain.key,
      subject: subject.trim(),
      body: body.trim(),
      createdAtLabel: 'لحظاتی پیش',
      statusLabel: 'ثبت‌شده',
    );
    _researchFeedback.insert(0, local);
    notifyListeners();

    if (remoteEnabled) {
      final remote = await ResearchFeedbackApi.create(
        kind: kind.apiKey,
        domainKey: _selectedDomain.key,
        subject: subject.trim(),
        body: body.trim(),
      );
      if (remote != null) {
        final index = _researchFeedback.indexWhere((e) => e.id == local.id);
        if (index >= 0) {
          _researchFeedback[index] = remote;
          notifyListeners();
          return remote;
        }
      }
    }
    return local;
  }

  // --- مسکن‌ها (منابع اسکان ثبت‌شده توسط نماینده) --------------------------
  List<HousingResource> get housingResources {
    ensureSeeded();
    ensureSupportSynced();
    final list = List<HousingResource>.of(_housingResources)
      ..sort((a, b) => a.createdAtLabel.compareTo(b.createdAtLabel));
    return list.reversed.toList(growable: false);
  }

  HousingResource? housingById(String id) {
    ensureSeeded();
    for (final h in _housingResources) {
      if (h.id == id) return h;
    }
    return null;
  }

  void ensureSupportSynced() {
    ensureSeeded();
    if (!remoteEnabled || _supportSyncStarted) return;
    _supportSyncStarted = true;
    refreshSupportFromServer();
  }

  /// همگام‌سازی مسکن‌ها + صف میز حمایت از سرور.
  Future<void> refreshSupportFromServer() async {
    if (!remoteEnabled) return;
    _supportSyncStarted = true;
    try {
      final housing = await SupportDeskApi.fetchMyHousing();
      final desk = await SupportDeskApi.fetchRepRequests();
      _housingResources = housing;
      _supportRequests = desk;
      notifyListeners();
    } on Object {
      // آفلاین: دادهٔ محلی کافی است.
    }
  }

  /// ثبت دستی «مسکن» توسط نماینده — روی سرور تا شهروندان ببینند.
  Future<HousingResource> addHousingResource({
    required String name,
    required String province,
    required String city,
    required String address,
    required String phone,
    required int capacity,
    String costLabel = '',
    String eligibility = '',
    String description = '',
  }) async {
    ensureSeeded();
    if (remoteEnabled) {
      final remote = await SupportDeskApi.createHousing(
        title: name.trim(),
        province: province.trim().isEmpty ? 'تهران' : province.trim(),
        city: city.trim(),
        address: address.trim(),
        phone: phone.trim(),
        capacity: capacity < 0 ? 0 : capacity,
        costLabel: costLabel.trim(),
        eligibility: eligibility.trim(),
        description: description.trim(),
      );
      if (remote != null) {
        _housingResources.insert(0, remote);
        notifyListeners();
        return remote;
      }
      throw StateError('ثبت مسکن روی سرور ناموفق بود.');
    }

    final housing = HousingResource(
      id: 'hs-${_nextWorkspaceSeq++}',
      name: name.trim(),
      province: province.trim().isEmpty ? 'تهران' : province.trim(),
      city: city.trim(),
      address: address.trim(),
      phone: phone.trim(),
      capacity: capacity < 0 ? 0 : capacity,
      costLabel: costLabel.trim(),
      eligibility: eligibility.trim(),
      description: description.trim(),
      createdAtLabel: JalaliDates.nowLabel(),
    );
    _housingResources.insert(0, housing);
    notifyListeners();
    return housing;
  }

  /// کاهش ظرفیت خالی یک مسکن به اندازه تعداد نفرات تأییدشده (فقط آفلاین).
  void decrementHousingCapacity(String housingId, int peopleCount) {
    final index = _housingResources.indexWhere((h) => h.id == housingId);
    if (index == -1) return;
    final housing = _housingResources[index];
    if (housing.capacity <= 0) return;
    final newCapacity = housing.capacity - peopleCount;
    _housingResources[index] = housing.copyWith(
      capacity: newCapacity < 0 ? 0 : newCapacity,
    );
    notifyListeners();
  }

  // --- میز حمایت (درخواست‌های حمایتی مردم) ---------------------------------
  List<SupportDeskRequest> get supportRequests {
    ensureSeeded();
    ensureSupportSynced();
    final list = List<SupportDeskRequest>.of(_supportRequests)
      ..sort((a, b) {
        final aRank = a.status.canRepAct ? 0 : (a.status.isClosed ? 2 : 1);
        final bRank = b.status.canRepAct ? 0 : (b.status.isClosed ? 2 : 1);
        if (aRank != bRank) return aRank.compareTo(bRank);
        final byDate = b.createdAtLabel.compareTo(a.createdAtLabel);
        if (byDate != 0) return byDate;
        return b.id.compareTo(a.id);
      });
    return list;
  }

  int get openSupportRequestCount =>
      _supportRequests.where((r) => !r.status.isClosed).length;

  Future<bool> reviewSupportRequest(
    String id,
    SupportDeskStatus status, {
    String note = '',
  }) async {
    final index = _supportRequests.indexWhere((r) => r.id == id);
    if (index == -1) return false;
    final request = _supportRequests[index];

    // فقط پس از تأیید ادمین قابل تأیید/رد نهایی است.
    if (status == SupportDeskStatus.approved ||
        status == SupportDeskStatus.rejected) {
      if (request.status != SupportDeskStatus.underReview) return false;
    }
    if (status == SupportDeskStatus.rejected && note.trim().isEmpty) {
      return false;
    }

    if (remoteEnabled) {
      final updated = await SupportDeskApi.reviewRequest(
        id: id,
        status: SupportDeskApi.statusToApi(status),
        note: note.trim(),
      );
      if (updated == null) return false;
      final i = _supportRequests.indexWhere((r) => r.id == id);
      if (i >= 0) {
        _supportRequests[i] = updated;
      }
      // ظرفیت روی سرور کم شده — مسکن‌ها را تازه کن.
      if (status == SupportDeskStatus.approved &&
          request.category == SupportDeskCategory.accommodation) {
        final housing = await SupportDeskApi.fetchMyHousing();
        _housingResources = housing;
      }
      notifyListeners();
      return true;
    }

    final wasApproved =
        request.status == SupportDeskStatus.approved ||
        request.status == SupportDeskStatus.completed;

    _supportRequests[index] = request.copyWith(
      status: status,
      note: note.trim().isEmpty ? request.note : note.trim(),
    );

    // تأیید درخواست اسکان → کاهش ظرفیت خالی مسکن به اندازه تعداد نفرات (فقط یک‌بار).
    if (status == SupportDeskStatus.approved &&
        !wasApproved &&
        request.category == SupportDeskCategory.accommodation &&
        request.peopleCount > 0) {
      HousingResource? housing;
      for (final h in _housingResources) {
        if (h.name == request.resourceTitle) {
          housing = h;
          break;
        }
      }
      if (housing != null) {
        decrementHousingCapacity(housing.id, request.peopleCount);
      }
    }
    notifyListeners();
    return true;
  }

  // --- درخواست‌های رسانه‌ها -------------------------------------------------
  List<MediaInterviewIncoming> get mediaInterviews {
    ensureSeeded();
    ensureMediaInterviewsSynced();
    final list = List<MediaInterviewIncoming>.of(_mediaInterviews)
      ..sort((a, b) {
        final aOpen = a.status.isOpen ? 0 : 1;
        final bOpen = b.status.isOpen ? 0 : 1;
        if (aOpen != bOpen) return aOpen.compareTo(bOpen);
        final byDate = b.createdAtLabel.compareTo(a.createdAtLabel);
        if (byDate != 0) return byDate;
        return b.id.compareTo(a.id);
      });
    return list;
  }

  void ensureMediaInterviewsSynced() {
    ensureSeeded();
    if (!remoteEnabled || _mediaSyncStarted) return;
    _mediaSyncStarted = true;
    refreshMediaInterviewsFromServer();
  }

  Future<void> refreshMediaInterviewsFromServer() async {
    if (!remoteEnabled) return;
    _mediaSyncStarted = true;
    try {
      final items = await MediaInterviewApi.fetchInbox();
      _mediaInterviews = items;
      notifyListeners();
    } on Object {
      // آفلاین: لیست محلی کافی است.
    }
  }

  /// رفرش کامل صندوق مردم (درخواست، پیام، ارتباط، رسانه، حمایت، پیشنهاد).
  Future<void> refreshPeopleHub() async {
    ensureSeeded();
    if (!remoteEnabled) {
      notifyListeners();
      return;
    }
    await Future.wait([
      refreshCitizenCasesFromServer(),
      refreshOfficeCitizenFromServer(),
      refreshMediaInterviewsFromServer(),
      refreshSupportFromServer(),
      refreshPopularSuggestionsFromServer(),
    ]);
  }

  int get pendingMediaInterviewCount =>
      _mediaInterviews.where((m) => m.status.isOpen).length;

  /// تأیید درخواست مصاحبه رسانه — پس از آن رسانه می‌تواند منتشر کند.
  Future<bool> approveMediaInterview(
    String id, {
    String appointmentLabel = '',
  }) async {
    final index = _mediaInterviews.indexWhere((m) => m.id == id);
    if (index == -1) return false;

    final trimmed = appointmentLabel.trim();
    final status = trimmed.isEmpty ? 'approved' : 'scheduled';

    if (remoteEnabled) {
      final remote = await MediaInterviewApi.review(
        id: id,
        status: status,
        appointmentLabel: trimmed.isEmpty ? null : trimmed,
      );
      if (remote != null) {
        _mediaInterviews[index] = remote;
        notifyListeners();
        return true;
      }
      return false;
    }

    final request = _mediaInterviews[index];
    _mediaInterviews[index] = request.copyWith(
      status: trimmed.isEmpty
          ? MediaInterviewState.approved
          : MediaInterviewState.scheduled,
      appointmentLabel: trimmed.isEmpty ? null : trimmed,
    );
    notifyListeners();
    return true;
  }

  Future<bool> rejectMediaInterview(String id, {String note = ''}) async {
    final index = _mediaInterviews.indexWhere((m) => m.id == id);
    if (index == -1) return false;
    if (note.trim().isEmpty) return false;

    if (remoteEnabled) {
      final remote = await MediaInterviewApi.review(
        id: id,
        status: 'rejected',
        note: note.trim(),
      );
      if (remote != null) {
        _mediaInterviews[index] = remote;
        notifyListeners();
        return true;
      }
      return false;
    }

    _mediaInterviews[index] = _mediaInterviews[index].copyWith(
      status: MediaInterviewState.rejected,
      note: note.trim(),
    );
    notifyListeners();
    return true;
  }

  /// نشانه انتشار مصاحبه توسط رسانه (پس از تأیید نماینده).
  void markMediaInterviewPublished(String id) {
    final index = _mediaInterviews.indexWhere((m) => m.id == id);
    if (index == -1) return;
    _mediaInterviews[index] = _mediaInterviews[index].copyWith(
      status: MediaInterviewState.published,
    );
    notifyListeners();
  }

  // --- آموزش مسئولان دفتر ---------------------------------------------------
  List<OfficeTrainingModule> get trainings {
    ensureSeeded();
    ensureTrainingsSynced();
    return List.unmodifiable(_trainings);
  }

  void ensureTrainingsSynced() {
    ensureSeeded();
    if (!remoteEnabled || _trainingsSyncStarted) return;
    _trainingsSyncStarted = true;
    refreshTrainingsFromServer();
  }

  Future<void> refreshTrainingsFromServer() async {
    if (!remoteEnabled) return;
    _trainingsSyncStarted = true;
    try {
      final items = await OfficeTrainingApi.fetchAll();
      _trainings = items;
      notifyListeners();
    } on Object {
      // آفلاین: لیست محلی کافی است.
    }
  }

  OfficeTrainingModule? trainingById(String id) {
    for (final t in _trainings) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// آموزش جدید — نماینده برای مسئول دفترش می‌سازد.
  Future<OfficeTrainingModule?> createTraining({
    required String title,
    required String category,
    required String summary,
    required List<String> steps,
    required int durationMin,
    List<TrainingMedia> media = const [],
    String targetAudience = 'both',
  }) async {
    ensureSeeded();
    final cleanSteps =
        steps.where((s) => s.trim().isNotEmpty).map((s) => s.trim()).toList();
    final duration = durationMin < 1 ? 10 : durationMin;
    final cat = category.trim().isEmpty ? 'عمومی' : category.trim();

    if (remoteEnabled) {
      final remote = await OfficeTrainingApi.create(
        title: title.trim(),
        category: cat,
        summary: summary.trim(),
        steps: cleanSteps,
        durationMin: duration,
        targetAudience: targetAudience,
      );
      if (remote == null) return null;
      final withMedia = media.isEmpty
          ? remote
          : remote.copyWith(media: List.of(media));
      _trainings.insert(0, withMedia);
      notifyListeners();
      return withMedia;
    }

    final training = OfficeTrainingModule(
      id: 'ot-${_nextWorkspaceSeq++}',
      title: title.trim(),
      category: cat,
      summary: summary.trim(),
      steps: cleanSteps,
      durationMin: duration,
      authorLabel: _representative.greetingName.isEmpty
          ? 'نماینده'
          : _representative.greetingName,
      media: List.of(media),
      targetAudience: targetAudience,
    );
    _trainings.insert(0, training);
    notifyListeners();
    return training;
  }

  Future<bool> completeTraining(String id) async {
    final index = _trainings.indexWhere((t) => t.id == id);
    if (index == -1) return false;

    if (remoteEnabled) {
      final remote = await OfficeTrainingApi.complete(id);
      if (remote == null) return false;
      final prev = _trainings[index];
      _trainings[index] = remote.copyWith(
        media: prev.media.isEmpty ? remote.media : prev.media,
      );
      notifyListeners();
      return true;
    }

    _trainings[index] = _trainings[index].copyWith(completed: true);
    notifyListeners();
    return true;
  }

  // --- دستگاه‌های اجرایی ----------------------------------------------------
  List<ExecutiveAgency> executiveAgencies({String query = ''}) {
    ensureSeeded();
    ensureAgenciesSynced();
    final q = query.trim();
    final list = List<ExecutiveAgency>.of(_executiveAgencies);
    if (q.isEmpty) return list;
    return list
        .where((a) {
          final hay = [
            a.name,
            a.shortName,
            a.description,
            a.address,
            a.categoryLabel,
            a.contactPerson,
          ].join(' ');
          return hay.contains(q);
        })
        .toList(growable: false);
  }

  void ensureAgenciesSynced() {
    ensureSeeded();
    if (!remoteEnabled || _agenciesSyncStarted) return;
    _agenciesSyncStarted = true;
    refreshAgenciesFromServer();
  }

  Future<void> refreshAgenciesFromServer({String query = ''}) async {
    if (!remoteEnabled) return;
    _agenciesSyncStarted = true;
    try {
      final items = await ExecutiveAgenciesApi.fetchAll(query: query);
      // Preserve message threads already loaded for open agencies.
      final prevMsgs = {
        for (final a in _executiveAgencies)
          if (a.messages.isNotEmpty) a.id: a.messages,
      };
      _executiveAgencies = items.map((a) {
        final msgs = prevMsgs[a.id];
        if (msgs == null || a.messages.isNotEmpty) return a;
        return a.copyWith(messages: msgs);
      }).toList(growable: false);
      notifyListeners();
    } on Object {
      // آفلاین: لیست محلی کافی است.
    }
  }

  ExecutiveAgency? executiveAgencyById(String id) {
    ensureSeeded();
    ensureAgenciesSynced();
    for (final a in _executiveAgencies) {
      if (a.id == id) return a;
    }
    return null;
  }

  Future<ExecutiveAgency?> refreshExecutiveAgency(String id) async {
    if (!remoteEnabled) return executiveAgencyById(id);
    final remote = await ExecutiveAgenciesApi.fetchOne(id);
    if (remote == null) return executiveAgencyById(id);
    final index = _executiveAgencies.indexWhere((a) => a.id == id);
    if (index == -1) {
      _executiveAgencies = [..._executiveAgencies, remote];
    } else {
      _executiveAgencies[index] = remote;
    }
    notifyListeners();
    return remote;
  }

  /// ثبت پیام نماینده برای یک دستگاه اجرایی.
  Future<AgencyChatMessage?> postAgencyMessage(
    String agencyId,
    String body,
  ) async {
    ensureSeeded();
    final text = body.trim();
    if (text.isEmpty) return null;

    if (remoteEnabled) {
      final remote = await ExecutiveAgenciesApi.postMessage(
        agencyId: agencyId,
        body: text,
      );
      if (remote == null) return null;
      final index = _executiveAgencies.indexWhere((a) => a.id == agencyId);
      if (index == -1) {
        _executiveAgencies = [..._executiveAgencies, remote];
      } else {
        _executiveAgencies[index] = remote;
      }
      notifyListeners();
      return remote.messages.isEmpty ? null : remote.messages.last;
    }

    final index = _executiveAgencies.indexWhere((a) => a.id == agencyId);
    if (index == -1) return null;
    final agency = _executiveAgencies[index];
    final message = AgencyChatMessage(
      id: 'eam-${_nextWorkspaceSeq++}',
      body: text,
      createdAtLabel: JalaliDates.nowLabel(),
      fromMe: true,
      senderName: _representative.greetingName.isEmpty
          ? 'نماینده'
          : _representative.greetingName,
    );
    _executiveAgencies[index] = agency.copyWith(
      messages: [...agency.messages, message],
    );
    notifyListeners();
    return message;
  }
}
