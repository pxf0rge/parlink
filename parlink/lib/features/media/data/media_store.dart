import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:parlink/core/datetime/jalali_dates.dart';
import 'package:parlink/features/media/data/media_mock_data.dart';
import 'package:parlink/features/media/data/media_repository.dart';
import 'package:parlink/features/media/domain/media_models.dart';
import 'package:parlink/features/people_network/data/people_network_repository.dart';

/// مخزن بخش «رسانه».
///
/// در اجرای واقعی، فهرست رسانه‌های تأییدشده از بک‌اند پارلینک بارگیری و
/// ثبت‌نام/تأیید به سرور ارسال می‌شود؛ در نبود سرور (یا در تست) داده‌ی نمایشی
/// محلی همان‌طور که هست کار می‌کند تا دموی آفلاین حفظ شود.
class MediaStore extends ChangeNotifier {
  MediaStore._();

  static final MediaStore instance = MediaStore._();

  /// همگام‌سازی با بک‌اند فقط در اجرای واقعی فعال می‌شود (از main() برنامه) تا
  /// تست‌ها و دموی آفلاین همیشه قطعی بمانند.
  static bool remoteEnabled = false;

  List<MediaOrganization> _verified = [];
  List<MediaPost> _posts = [];
  MediaRegistration? _myRegistration;
  List<MediaInterviewRequest> _interviews = [];
  List<RepPageSummary> _repPages = [];
  int _nextMediaSeq = 1;
  bool _seeded = false;
  bool _remoteSyncStarted = false;
  bool _remoteSyncing = false;

  static const String _cacheKeyVerified = 'parlink_cached_media_verified';
  static const String _cacheKeyPosts = 'parlink_cached_media_posts';

  Future<void> _loadFromCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final vStr = prefs.getString(_cacheKeyVerified);
      if (vStr != null && vStr.isNotEmpty && _verified.isEmpty) {
        final decoded = jsonDecode(vStr);
        if (decoded is List) {
          _verified = decoded
              .whereType<Map<String, dynamic>>()
              .map(MediaOrganization.fromJson)
              .toList();
        }
      }
      final pStr = prefs.getString(_cacheKeyPosts);
      if (pStr != null && pStr.isNotEmpty && _posts.isEmpty) {
        final decoded = jsonDecode(pStr);
        if (decoded is List) {
          _posts = decoded
              .whereType<Map<String, dynamic>>()
              .map(MediaPost.fromJson)
              .toList();
        }
      }
      notifyListeners();
    } catch (_) {}
  }

  Future<void> _saveToCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _cacheKeyVerified,
        jsonEncode(_verified.map((e) => e.toJson()).toList()),
      );
      await prefs.setString(
        _cacheKeyPosts,
        jsonEncode(_posts.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  void ensureSeeded() {
    if (_seeded) return;
    _seeded = true;
    if (remoteEnabled) {
      // در حالت آنلاین از mock شروع نکن — ابتدا کش واقعی بارگذاری شده و سپس همگام‌سازی می‌شود.
      _verified = [];
      _posts = [];
      _interviews = [];
      if (!_remoteSyncStarted) {
        _remoteSyncStarted = true;
        _loadFromCache().then((_) {
          unawaited(syncFromServer());
        });
      }
      return;
    }
    _verified = List.of(MediaMockData.verifiedMedia());
    _posts = List.of(MediaMockData.posts());
    _interviews = const [
      MediaInterviewRequest(
        id: 'mi-demo-1',
        type: InterviewType.inPerson,
        subject: 'مصاحبه درباره طرح‌های عمرانی حوزه انتخابیه',
        status: MediaInterviewStatus.approved,
        createdAtLabel: '۱۴۰۵/۰۶/۱۲',
        representativeName: 'نماینده نمونه',
        questions: 'وضعیت پروژه‌های راه‌سازی و زمان‌بندی افتتاح؟',
        preferredLabel: 'هفته آینده — صبح',
      ),
      MediaInterviewRequest(
        id: 'mi-demo-2',
        type: InterviewType.written,
        subject: 'پاسخ مکتوب به پرسش‌های معیشتی شهروندان',
        status: MediaInterviewStatus.pending,
        createdAtLabel: '۱۴۰۵/۰۶/۱۸',
        representativeName: 'نماینده نمونه',
        questions: 'برنامه کوتاه‌مدت برای کنترل قیمت اقلام اساسی چیست؟',
      ),
    ];
  }

  void resetDemo() {
    _seeded = false;
    _myRegistration = null;
    _repPages = [];
    _remoteSyncStarted = false;
    ensureSeeded();
    notifyListeners();
  }

  List<MediaOrganization> get verifiedMedia {
    ensureSeeded();
    return List.unmodifiable(_verified);
  }

  List<MediaPost> get posts {
    ensureSeeded();
    final list = List<MediaPost>.of(_posts)
      ..sort((a, b) => b.dateLabel.compareTo(a.dateLabel));
    return list;
  }

  List<MediaPost> postsByMedia(String mediaId) {
    ensureSeeded();
    final list = _posts.where((p) => p.mediaId == mediaId).toList()
      ..sort((a, b) => b.dateLabel.compareTo(a.dateLabel));
    return list;
  }

  MediaOrganization? mediaById(String id) {
    ensureSeeded();
    for (final m in _verified) {
      if (m.id == id) return m;
    }
    return null;
  }

  MediaRegistration? get myRegistration {
    ensureSeeded();
    return _myRegistration;
  }

  /// همگام‌سازی از سرور: رسانه‌های تأییدشده + وضعیت من + مصاحبه‌ها.
  Future<void> syncFromServer() async {
    if (_remoteSyncing) return;
    _remoteSyncing = true;
    try {
      final repository = MediaRepository();
      try {
        final verified = await repository.fetchVerified();
        final posts = <MediaPost>[];
        for (final org in verified) {
          final remoteId = org.remoteId;
          if (remoteId == null) continue;
          try {
            final detail = await repository.fetchDetail(remoteId);
            posts.addAll(detail.posts);
          } catch (_) {}
        }
        // وضعیت آنلاین واقعی را جایگزین و کش می‌کنیم.
        _verified = verified;
        _posts = posts;
        unawaited(_saveToCache());
      } catch (_) {
        // آفلاین — در صورت خالی بودن حافظه، از کش دیسک بازیابی می‌کنیم.
        if (_verified.isEmpty && _posts.isEmpty) {
          await _loadFromCache();
        }
      }

      try {
        final mine = await repository.fetchMyRegistration();
        _myRegistration = mine;
      } catch (_) {}

      try {
        final interviews = await repository.fetchMyInterviews();
        _interviews = interviews;
      } catch (_) {}

      notifyListeners();
    } finally {
      _remoteSyncing = false;
    }
  }

  /// بارگیری وضعیت حساب رسانه من از سرور.
  Future<void> refreshMyRegistration() async {
    if (!remoteEnabled) return;
    try {
      _myRegistration = await MediaRepository().fetchMyRegistration();
      notifyListeners();
    } catch (_) {}
  }

  /// ثبت‌نام رسانه — وضعیت اولیه «در انتظار تأیید» توسط ادمین.
  MediaRegistration registerMedia({
    required String name,
    required MediaType type,
    required String managerName,
    required String province,
    required String city,
    required String licenseNumber,
    required String licenseIssuer,
    required String licenseExpiryLabel,
    required String submittedDateLabel,
    String description = '',
    String licenseDocumentLabel = 'پروانه-فعالیت.pdf',
    int logoColorIndex = 0,
    String? logoUrl,
    File? logoFile,
    File? licenseFile,
  }) {
    ensureSeeded();
    final organization = MediaOrganization(
      id: 'my-media-${_nextMediaSeq++}',
      name: name,
      type: type,
      province: province,
      city: city,
      managerName: managerName,
      licenseNumber: licenseNumber,
      licenseIssuer: licenseIssuer,
      licenseExpiryLabel: licenseExpiryLabel,
      licensePath: licenseFile?.path,
      description: description.isEmpty
          ? 'این رسانه به‌تازگی در پارلینک ثبت‌نام کرده و پس از بررسی مدارک، حساب آن فعال می‌شود.'
          : description,
      logoColorIndex: logoColorIndex,
      logoUrl: logoUrl ?? logoFile?.path,
      verified: false,
      postsCount: 0,
    );
    final registration = MediaRegistration(
      organization: organization,
      status: MediaVerificationStatus.pending,
      submittedDateLabel: submittedDateLabel,
      licenseDocumentLabel: licenseDocumentLabel,
      licenseDocumentUrl: licenseFile?.path,
      statusNote:
          'اطلاعات و مدارک رسانه توسط تیم نظارت پارلینک در حال بررسی است و '
          'نتیجه از طریق بخش اعلان‌ها به اطلاع شما می‌رسد.',
    );
    _myRegistration = registration;
    notifyListeners();

    if (remoteEnabled) {
      unawaited(_pushRegistration(
        registration,
        logoFile: logoFile,
        licenseFile: licenseFile,
      ));
    }
    return registration;
  }

  Future<void> _pushRegistration(
    MediaRegistration local, {
    File? logoFile,
    File? licenseFile,
  }) async {
    try {
      final org = local.organization;
      final server = await MediaRepository().register(
        name: org.name,
        type: org.type,
        managerName: org.managerName,
        province: org.province,
        city: org.city,
        licenseNumber: org.licenseNumber,
        licenseIssuer: org.licenseIssuer,
        licenseExpiry: org.licenseExpiryLabel,
        description: org.description,
        logoFile: logoFile,
        licenseFile: licenseFile,
      );
      _myRegistration = server;
      notifyListeners();
    } catch (_) {
      // آفلاین — ثبت محلی باقی می‌ماند.
    }
  }

  /// انتشار گزارش توسط رسانه تأییدشده.
  Future<MediaPost?> createPost({required String body}) async {
    ensureSeeded();
    final reg = _myRegistration;
    final remoteId = reg?.organization.remoteId;
    if (reg == null ||
        reg.status != MediaVerificationStatus.verified ||
        remoteId == null) {
      return null;
    }
    if (!remoteEnabled) {
      final post = MediaPost(
        id: 'post-local-${DateTime.now().millisecondsSinceEpoch}',
        mediaId: reg.organization.id,
        mediaName: reg.organization.name,
        body: body.trim(),
        dateLabel: _todayLabel(),
        city: reg.organization.city,
      );
      _posts.insert(0, post);
      notifyListeners();
      return post;
    }
    try {
      final post = await MediaRepository().createPost(
        mediaRemoteId: remoteId,
        body: body.trim(),
      );
      _posts.insert(0, post);
      notifyListeners();
      return post;
    } catch (_) {
      return null;
    }
  }

  /// فقط مسیر آفلاین/تست — تأیید واقعی فقط از پنل ادمین انجام می‌شود.
  MediaRegistration approveMyMedia({String? nameHint}) {
    ensureSeeded();
    final current = _myRegistration;
    if (current == null) {
      throw StateError('ثبت‌نام رسانه‌ای وجود ندارد.');
    }
    if (remoteEnabled && current.organization.remoteId != null) {
      // در حالت آنلاین، خودتأییدی مجاز نیست.
      return current;
    }

    final org = current.organization;
    final verifiedOrg = org.copyWith(
      verified: true,
      postsCount: org.postsCount + 1,
    );
    _verified.insert(0, verifiedOrg);
    final firstPost = MediaPost(
      id: 'post-${_nextMediaSeq++}-${DateTime.now().millisecondsSinceEpoch % 10000}',
      mediaId: verifiedOrg.id,
      mediaName: verifiedOrg.name,
      body:
          '${verifiedOrg.name} به پارلینک پیوست. برای مشاهده گزارش‌ها و مطالب تحلیلی درباره '
          '${nameHint ?? 'پروژه‌های عمرانی و مدنی حوزه انتخابیه'} این رسانه را دنبال فرمایید.',
      dateLabel: _todayLabel(),
      city: verifiedOrg.city,
      likes: 1,
    );
    _posts.insert(0, firstPost);
    _myRegistration = current.copyWith(
      status: MediaVerificationStatus.verified,
      statusNote:
          'حساب رسانه شما تأیید شد؛ اکنون می‌توانید محتوا منتشر کنید.',
    );
    notifyListeners();
    return _myRegistration!;
  }

  Future<void> toggleLikePost(String id) async {
    ensureSeeded();
    final index = _posts.indexWhere((p) => p.id == id);
    if (index == -1) return;
    final post = _posts[index];
    final liked = !post.likedByMe;
    // Optimistic update
    _posts[index] = post.copyWith(
      likes: (post.likes + (liked ? 1 : -1)).clamp(0, 1 << 30),
      likedByMe: liked,
    );
    notifyListeners();

    if (!remoteEnabled) return;
    final remoteId = int.tryParse(id.replaceFirst('post-', ''));
    if (remoteId == null) return;
    try {
      final result = await MediaRepository().toggleLike(remoteId);
      final i = _posts.indexWhere((p) => p.id == id);
      if (i == -1) return;
      _posts[i] = _posts[i].copyWith(
        likes: result.likes,
        likedByMe: result.liked,
      );
      notifyListeners();
    } on Object {
      // Rollback
      final i = _posts.indexWhere((p) => p.id == id);
      if (i == -1) return;
      _posts[i] = post;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // مصاحبه/دیدار با نمایندگان — درخواست سریع، تأیید نماینده، انتشار
  // ---------------------------------------------------------------------------

  List<MediaInterviewRequest> get interviews {
    ensureSeeded();
    return List.unmodifiable(_interviews);
  }

  /// صفحات عمومی نمایندگان — از سرور؛ در نبود سرور یک گزینه دمو.
  Future<List<RepPageSummary>> repPages() async {
    ensureSeeded();
    if (_repPages.isNotEmpty) return List.unmodifiable(_repPages);
    if (remoteEnabled) {
      try {
        final pages = await MediaRepository().fetchRepPages();
        if (pages.isNotEmpty) {
          _repPages = pages;
          notifyListeners();
          return List.unmodifiable(_repPages);
        }
      } catch (_) {
        // آفلاین — گزینه دمو.
      }
    }
    return const [
      RepPageSummary(
        id: 'demo-rep',
        fullName: 'دفتر نماینده دمو',
        domainLabel: 'اجتماعی',
        followerCount: 120,
      ),
    ];
  }

  /// ثبت درخواست مصاحبه — رسانه‌های تأییدشده نوبت سریع‌تر می‌گیرند.
  MediaInterviewRequest requestInterview({
    required String repUserId,
    required String repName,
    required InterviewType type,
    required String subject,
    String questions = '',
    String preferredLabel = '',
  }) {
    ensureSeeded();
    final local = MediaInterviewRequest(
      id: 'interview-local-${DateTime.now().millisecondsSinceEpoch}',
      type: type,
      subject: subject,
      status: MediaInterviewStatus.pending,
      createdAtLabel: JalaliDates.format(DateTime.now()),
      repUserId: repUserId,
      representativeName: repName,
      questions: questions,
      preferredLabel: preferredLabel,
    );
    _interviews.insert(0, local);
    notifyListeners();

    if (remoteEnabled) {
      unawaited(_pushInterview(local));
    }
    return local;
  }

  Future<void> _pushInterview(MediaInterviewRequest local) async {
    try {
      final server = await MediaRepository().requestInterview(
        repUserId: local.repUserId,
        type: local.type,
        subject: local.subject,
        questions: local.questions,
        preferredLabel: local.preferredLabel,
      );
      final index = _interviews.indexWhere((r) => r.id == local.id);
      if (index != -1) {
        _interviews[index] = server;
        notifyListeners();
      }
    } catch (_) {
      // آفلاین — درخواست محلی باقی می‌ماند.
    }
  }

  /// انتشار مصاحبه — ثبت در پروفایل رسانه و ارسال به شبکه افراد.
  Future<MediaInterviewRequest?> publishInterview({
    required MediaInterviewRequest request,
    required String body,
  }) async {
    ensureSeeded();
    if (!request.canPublish) return null;

    final reg = _myRegistration;
    final org = reg?.organization;
    final repLabel = request.representativeName.isNotEmpty
        ? ' (${request.representativeName})'
        : '';
    final postBody = '🎙️ مصاحبه با نماینده$repLabel — ${request.subject}\n\n$body';

    // ۱) ثبت فوری در پروفایل رسانه به عنوان MediaPost
    final localPost = MediaPost(
      id: 'post-interview-${DateTime.now().millisecondsSinceEpoch}',
      mediaId: org?.id ?? 'my-media',
      mediaName: org?.name ?? 'رسانه',
      mediaLogoUrl: org?.logoUrl,
      body: postBody,
      dateLabel: _todayLabel(),
      city: org?.city ?? '',
    );
    _posts.insert(0, localPost);

    // به‌روزرسانی تعداد مطالب سازمان رسانه
    if (org != null) {
      final vIdx = _verified.indexWhere((v) => v.id == org.id);
      if (vIdx != -1) {
        _verified[vIdx] = _verified[vIdx].copyWith(
          postsCount: _verified[vIdx].postsCount + 1,
        );
      }
      if (_myRegistration != null) {
        _myRegistration = _myRegistration!.copyWith(
          organization: _myRegistration!.organization.copyWith(
            postsCount: _myRegistration!.organization.postsCount + 1,
          ),
        );
      }
    }

    // به‌روزرسانی وضعیت درخواست مصاحبه
    final index = _interviews.indexWhere((r) => r.id == request.id);
    if (index != -1) {
      _interviews[index] = request.copyWith(status: MediaInterviewStatus.published);
    }
    notifyListeners();

    // ارسال به شبکه افراد به صورت محلی/آفلاین در صورت امکان
    try {
      unawaited(PeopleNetworkRepository().sendText(body: postBody));
    } catch (_) {}

    if (remoteEnabled && request.isRemote) {
      try {
        final server = await MediaRepository().publishInterview(
          requestId: request.id,
          body: body,
        );
        final refreshed = _interviews.indexWhere((r) => r.id == server.id);
        if (refreshed != -1) {
          _interviews[refreshed] = server;
        }
        await syncFromServer();
        notifyListeners();
        return server;
      } catch (_) {
        // آفلاین — وضعیت محلی منتشرشده باقی می‌ماند.
      }
    }
    return request.copyWith(status: MediaInterviewStatus.published);
  }

  /// انتشار متن مصاحبه در بخش ملاقات با نماینده:
  /// ۱) ثبت در پروفایل رسانه
  /// ۲) ارسال به شبکه افراد
  Future<MediaPost?> publishMeetingInterview({
    required String subject,
    required String representativeName,
    required String body,
  }) async {
    ensureSeeded();
    final reg = _myRegistration;
    final org = reg?.organization;
    if (reg == null || org == null) return null;

    final repLabel = representativeName.trim().isNotEmpty
        ? ' ($representativeName)'
        : '';
    final postBody = '🎙️ مصاحبه با نماینده$repLabel — $subject\n\n$body';

    // ۱) ثبت در پروفایل رسانه
    final localPost = MediaPost(
      id: 'post-interview-${DateTime.now().millisecondsSinceEpoch}',
      mediaId: org.id,
      mediaName: org.name,
      mediaLogoUrl: org.logoUrl,
      body: postBody,
      dateLabel: _todayLabel(),
      city: org.city,
    );
    _posts.insert(0, localPost);

    final vIdx = _verified.indexWhere((v) => v.id == org.id);
    if (vIdx != -1) {
      _verified[vIdx] = _verified[vIdx].copyWith(
        postsCount: _verified[vIdx].postsCount + 1,
      );
    }
    _myRegistration = _myRegistration!.copyWith(
      organization: _myRegistration!.organization.copyWith(
        postsCount: _myRegistration!.organization.postsCount + 1,
      ),
    );
    notifyListeners();

    // ۲) ارسال به شبکه افراد و ذخیره سروری
    if (remoteEnabled && org.remoteId != null) {
      try {
        final serverPost = await MediaRepository().createPost(
          mediaRemoteId: org.remoteId!,
          body: postBody,
        );
        try {
          await PeopleNetworkRepository().sendText(body: postBody);
        } catch (_) {}

        final pIdx = _posts.indexWhere((p) => p.id == localPost.id);
        if (pIdx != -1) {
          _posts[pIdx] = serverPost;
        }
        notifyListeners();
        return serverPost;
      } catch (_) {}
    } else {
      try {
        await PeopleNetworkRepository().sendText(body: postBody);
      } catch (_) {}
    }
    return localPost;
  }


  /// همگام‌سازی درخواست‌های مصاحبه از سرور (وضعیت تأیید نماینده).
  Future<void> syncInterviews() async {
    if (!remoteEnabled) return;
    try {
      _interviews = await MediaRepository().fetchMyInterviews();
      notifyListeners();
    } catch (_) {
      // آفلاین — داده محلی کافی است.
    }
  }

  static String _todayLabel() => JalaliDates.format(DateTime.now());
}
