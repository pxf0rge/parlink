import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:parlink/core/constants/app_assets.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/router/app_shell_nav.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/app_cached_image.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/features/contact_requests/presentation/pages/request_contact_form_page.dart';
import 'package:parlink/features/meetings/data/meetings_repository.dart';
import 'package:parlink/features/meetings/presentation/pages/my_meetings_page.dart';
import 'package:parlink/features/meetings/presentation/pages/request_meeting_wizard_page.dart';
import 'package:parlink/features/media/data/media_store.dart';
import 'package:parlink/features/media/presentation/pages/media_account_required_page.dart';
import 'package:parlink/features/media/presentation/pages/media_interview_page.dart';
import 'package:parlink/features/notifications/presentation/pages/notification_settings_page.dart';
import 'package:parlink/features/representatives/data/representatives_repository.dart';
import 'package:parlink/features/representatives/domain/models/rep_post.dart';
import 'package:parlink/features/representatives/domain/models/rich_body.dart';
import 'package:parlink/features/representatives/domain/models/representative.dart';
import 'package:parlink/features/representatives/presentation/pages/rep_post_detail_page.dart';
import 'package:parlink/features/representatives/presentation/pages/rep_video_player_page.dart';
import 'package:parlink/features/representatives/presentation/pages/representative_activity_reports_page.dart';
import 'package:parlink/features/representatives/presentation/pages/representative_section_pages.dart';
import 'package:parlink/features/representatives/presentation/widgets/rich_body_view.dart';
import 'package:parlink/core/datetime/jalali_dates.dart';
import 'package:parlink/features/virtual_session/data/virtual_sessions_repository.dart';
import 'package:parlink/features/virtual_session/domain/virtual_session_model.dart';
import 'package:parlink/features/virtual_session/presentation/pages/citizen_live_session_page.dart';
import 'package:parlink/features/virtual_session/presentation/pages/virtual_session_detail_page.dart';
import 'package:parlink/features/virtual_session/presentation/pages/virtual_sessions_feed_page.dart';

/// صفحه پروفایل نماینده — چیدمان مطابق mockup «صفحه نماینده».
class RepresentativeProfilePage extends StatefulWidget {
  const RepresentativeProfilePage({
    this.representative,
    this.canMessage = false,
    super.key,
  });

  /// اگر خالی باشد نمونهٔ نمایشی «مریم راد» نمایش داده می‌شود.
  final Representative? representative;

  /// فقط وقتی نماینده هم‌استان/هم‌شهر کاربر است می‌توان پیام/درخواست زد.
  final bool canMessage;

  static Representative get demoRepresentative => const Representative(
    id: 0,
    sourceId: 'demo',
    periodNo: 12,
    fullName: 'مریم راد',
    firstName: 'مریم',
    lastName: 'راد',
    provinceName: 'خراسان جنوبی',
    electoralDistrict: 'حوزه نمونه',
    constituencyLabel: 'حوزه اجتماعی',
  );

  @override
  State<RepresentativeProfilePage> createState() =>
      _RepresentativeProfilePageState();
}

class _RepresentativeProfilePageState extends State<RepresentativeProfilePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  late bool _following;
  bool _followBusy = false;
  final _repo = RepresentativesRepository();

  String? _publicIntro;
  String? _bio;
  String? _domain;
  String? _officeHours;
  String? _commissionLabel;
  List<String> _interestTags = const [];
  int _followerCount = 0;
  int _postCount = 0;
  int _videoCount = 0;
  bool _pageMetaLoaded = false;

  Representative get _rep =>
      widget.representative ?? RepresentativeProfilePage.demoRepresentative;

  int? get _followTargetId => _rep.parlinkUserId;

  String get _districtLabel {
    final ed = (_rep.electoralDistrict ?? '').trim();
    if (ed.isNotEmpty) return 'نماینده $ed';
    final cl = (_rep.constituencyLabel ?? '').trim();
    if (cl.isNotEmpty) return 'نماینده $cl';
    return 'نماینده مجلس شورای اسلامی';
  }

  String get _specialField {
    final domain = (_domain ?? '').trim();
    if (domain.isNotEmpty) return domain;
    return '—';
  }

  String get _tagline {
    final intro = (_publicIntro ?? '').trim();
    if (intro.isNotEmpty) {
      if (intro.length <= 140) return intro;
      return '${intro.substring(0, 137)}…';
    }
    final district = (_rep.electoralDistrict ?? '').trim();
    if (district.isNotEmpty) {
      return 'نماینده مردم $district در مجلس شورای اسلامی';
    }
    return 'نماینده مجلس شورای اسلامی';
  }

  String get _periodLabel {
    final n = _rep.periodNo;
    if (n <= 0) return '—';
    const names = <int, String>{
      1: 'اول',
      2: 'دوم',
      3: 'سوم',
      4: 'چهارم',
      5: 'پنجم',
      6: 'ششم',
      7: 'هفتم',
      8: 'هشتم',
      9: 'نهم',
      10: 'دهم',
      11: 'یازدهم',
      12: 'دوازدهم',
      13: 'سیزدهم',
      14: 'چهاردهم',
    };
    final name = names[n];
    if (name != null) return '$name (${toPersianNumber(n)})';
    return toPersianNumber(n);
  }

  String get _initial {
    final name = _rep.fullName.trim();
    if (name.isEmpty) return 'ن';
    return String.fromCharCode(name.runes.first);
  }

  @override
  void initState() {
    super.initState();
    _following = _rep.isFollowing;
    _tabs = TabController(length: 3, vsync: this);
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging) setState(() {});
    });
    _loadPageMeta();
  }

  Future<void> _loadPageMeta() async {
    final id = _followTargetId;
    if (id == null || id <= 0) {
      setState(() => _pageMetaLoaded = true);
      return;
    }
    try {
      final snap = await _repo.fetchRepPage(id);
      if (!mounted) return;
      setState(() {
        _publicIntro = snap.publicIntro;
        _bio = snap.bio;
        _domain = snap.domain;
        _officeHours = snap.officeHours;
        _commissionLabel = snap.commissionLabel;
        _interestTags = snap.interestTags;
        _followerCount = snap.followerCount;
        _postCount = snap.posts.length;
        _videoCount = snap.videos.length + snap.lives.length;
        _following = snap.isFollowing;
        _pageMetaLoaded = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _pageMetaLoaded = true);
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _openMeeting() async {
    try {
      final res = await MeetingsRepository().checkPending(
        repUserId: _followTargetId,
      );
      if (!mounted) return;
      if (res.hasPending) {
        showDialog<void>(
          context: context,
          builder: (ctx) => Directionality(
            textDirection: TextDirection.rtl,
            child: AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: const Row(
                children: [
                  Icon(Icons.hourglass_top_rounded,
                      color: Color(0xFFD97706), size: 24),
                  SizedBox(width: 8),
                  Text(
                    'درخواست در انتظار بررسی',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              content: Text(
                'شما در حال حاضر یک درخواست ملاقات در انتظار بررسی دارید (شماره پیگیری: ${res.pendingMeeting?.requestNumber ?? ""}). طبق قوانین، تا زمان تعیین وضعیت (تأیید یا رد) درخواست قبلی، امکان ثبت درخواست جدید وجود ندارد.',
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.6,
                  color: Color(0xFF475569),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('بستن'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const MyMeetingsPage(),
                      ),
                    );
                  },
                  child: const Text('مشاهده درخواست‌های من'),
                ),
              ],
            ),
          ),
        );
        return;
      }
    } catch (_) {}

    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RequestMeetingWizardPage(
          initialOfficeName: _rep.fullName,
          initialRepName: _rep.fullName,
          repUserId: _rep.parlinkUserId ?? 1,
        ),
      ),
    );
  }

  void _openContactRequest() {
    if (!widget.canMessage) {
      _showDistrictOnlySnack();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RequestContactFormPage(
          representativeName: _rep.fullName,
          representativeId: _rep.parlinkUserId ?? 0,
          district: _districtLabel,
          city: _rep.electoralDistrict ?? '',
        ),
      ),
    );
  }

  void _openOfficeChat() {
    if (!widget.canMessage) {
      _showDistrictOnlySnack();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RepresentativeOfficeChatPage(
          representativeName: _rep.fullName,
          representativeId: _rep.parlinkUserId ?? 0,
          representativePhotoUrl: _rep.photoUrl,
        ),
      ),
    );
  }

  void _showDistrictOnlySnack() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(
            'فقط می‌توانید به نمایندگان شهر و استان خودتان پیام دهید.',
          ),
        ),
      );
  }

  Future<void> _followMenu() async {
    final targetId = _followTargetId;
    if (targetId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text('دنبال کردن این نماینده فعلاً ممکن نیست.'),
        ),
      );
      return;
    }

    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.glassFill,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              ListTile(
                leading: Icon(
                  _following
                      ? Icons.notifications_off_outlined
                      : Icons.notifications_active_outlined,
                  color: AppColors.primaryDark,
                ),
                title: Text(_following ? 'لغو دنبال کردن' : 'دنبال کردن'),
                onTap: () => Navigator.pop(ctx, 'toggle'),
              ),
              ListTile(
                leading: const Icon(
                  Icons.notifications_outlined,
                  color: AppColors.primaryDark,
                ),
                title: const Text('تنظیم اعلان‌ها'),
                onTap: () => Navigator.pop(ctx, 'notify'),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );

    if (action == 'notify' && mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const NotificationSettingsPage()),
      );
      return;
    }

    if (action != 'toggle' || !mounted || _followBusy) return;

    final previous = _following;
    setState(() {
      _followBusy = true;
      _following = !_following;
    });

    try {
      final nowFollowing = await _repo.toggleFollow(targetId);
      if (!mounted) return;
      setState(() {
        _following = nowFollowing;
        _followBusy = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text(
              nowFollowing
                  ? 'اکنون ${_rep.fullName} را دنبال می‌کنید.'
                  : 'دیگر ${_rep.fullName} را دنبال نمی‌کنید.',
            ),
          ),
        );
    } on Object catch (e) {
      if (!mounted) return;
      setState(() {
        _following = previous;
        _followBusy = false;
      });
      final message = e is ApiException
          ? e.message
          : 'ذخیره وضعیت دنبال‌کردن ناموفق بود.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFE8F7F5),
              AppColors.background,
              Color(0xFFF3F8FA),
            ],
          ),
        ),
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              SliverAppBar(
                pinned: true,
                floating: false,
                elevation: 0,
                scrolledUnderElevation: 0,
                backgroundColor: Colors.transparent,
                surfaceTintColor: Colors.transparent,
                centerTitle: true,
                leading: Padding(
                  padding: const EdgeInsetsDirectional.only(start: 8),
                  child: _SoftIconButton(
                    icon: Icons.chevron_right_rounded,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ),
                title: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  style: (textTheme.titleMedium ?? const TextStyle()).copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                    fontSize: innerBoxIsScrolled ? 15 : 16,
                  ),
                  child: Text(
                    innerBoxIsScrolled ? _rep.fullName : 'صفحه نماینده',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                actions: [
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 10),
                    child: _SoftIconButton(
                      icon: Icons.refresh_rounded,
                      onPressed: _loadPageMeta,
                      size: 20,
                    ),
                  ),
                ],
                flexibleSpace: ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(
                      sigmaX: innerBoxIsScrolled ? 18 : 8,
                      sigmaY: innerBoxIsScrolled ? 18 : 8,
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      decoration: BoxDecoration(
                        color: AppColors.glassFill.withValues(
                          alpha: innerBoxIsScrolled ? 0.88 : 0.28,
                        ),
                        border: Border(
                          bottom: BorderSide(
                            color: Colors.white.withValues(
                              alpha: innerBoxIsScrolled ? 0.7 : 0.2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(child: _buildHeader(textTheme)),
              SliverPersistentHeader(
                pinned: true,
                delegate: _SoftTabBarDelegate(
                  child: _SoftProfileTabs(controller: _tabs),
                ),
              ),
            ];
          },
          body: TabBarView(
            controller: _tabs,
            children: [
              _PostsTab(
                repUserId: _followTargetId,
                name: _rep.fullName,
                initial: _initial,
                photoUrl: _rep.photoUrl,
                onMenu: _openMenu,
              ),
              _VideosTab(repUserId: _followTargetId),
              _AboutTab(
                representative: _rep,
                districtLabel: _districtLabel,
                specialField: _specialField,
                publicIntro: _publicIntro,
                bio: _bio,
                periodLabel: _periodLabel,
                officeHours: _officeHours,
                commissionLabel: _commissionLabel,
                interestTags: _interestTags,
                followerCount: _followerCount,
                postCount: _postCount,
                videoCount: _videoCount,
                metaLoaded: _pageMetaLoaded,
                onMenu: _openMenu,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(TextTheme textTheme) {
    return Column(
      children: [
        SizedBox(
          height: 156,
          width: double.infinity,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(28),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        AppAssets.majlisHero,
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.05),
                              Colors.transparent,
                              AppColors.background.withValues(alpha: 0.95),
                            ],
                            stops: const [0, 0.45, 1],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                bottom: -40,
                left: 0,
                right: 0,
                child: Center(
                  child: _Avatar(
                    initial: _initial,
                    photoUrl: _rep.photoUrl,
                    size: 88,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 52),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      _rep.fullName,
                      textAlign: TextAlign.center,
                      style: textTheme.headlineSmall?.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w800,
                        fontSize: 21,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.verified_rounded,
                    color: AppColors.primary.withValues(alpha: 0.9),
                    size: 20,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _districtLabel,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (_tagline.trim() != _districtLabel.trim()) ...[
                const SizedBox(height: 10),
                Text(
                  _tagline,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textMuted,
                    height: 1.55,
                    fontSize: 13.5,
                  ),
                ),
              ],
              const SizedBox(height: 18),
              _FollowButton(following: _following, onPressed: _followMenu),
              const SizedBox(height: 14),
              if (!widget.canMessage) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.glassFill.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.glassBorder),
                  ),
                  child: Text(
                    'پیام و درخواست فقط برای نمایندگان شهر و استان شما فعال است.',
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Row(
                children: [
                  Expanded(
                    child: _SoftActionButton(
                      label: widget.canMessage
                          ? 'گفتگو با دفتر'
                          : 'خارج از منطقه',
                      icon: ParlinkIcons.chat,
                      filled: true,
                      enabled: widget.canMessage,
                      onPressed: widget.canMessage ? _openOfficeChat : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SoftActionButton(
                      label: 'ثبت درخواست',
                      icon: Icons.edit_note_rounded,
                      filled: false,
                      enabled: widget.canMessage,
                      onPressed: widget.canMessage ? _openContactRequest : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SoftActionButton(
                      label: 'درخواست ملاقات',
                      icon: ParlinkIcons.calendar,
                      filled: false,
                      enabled: widget.canMessage,
                      onPressed: widget.canMessage ? _openMeeting : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _openMenu(_ProfileMenuKind kind) async {
    if (kind == _ProfileMenuKind.media) {
      await _openMediaContact();
      return;
    }
    final page = switch (kind) {
      _ProfileMenuKind.about => RepresentativeAboutOfficePage(
        representative: _rep,
        publicIntro: _publicIntro,
        domain: _domain,
        periodLabel: _periodLabel,
      ),
      _ProfileMenuKind.reports => RepresentativeActivityReportsPage(
        representativeName: _rep.fullName,
        repUserId: _followTargetId,
      ),
      _ProfileMenuKind.media => const MediaInterviewPage(),
    };
    if (!mounted) return;
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  Future<void> _openMediaContact() async {
    final store = MediaStore.instance;
    store.ensureSeeded();

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ),
        ),
      ),
    );

    try {
      await store.refreshMyRegistration();
    } catch (_) {}
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop();

    final hasMediaAccount = store.myRegistration != null;
    final repUserId = _rep.parlinkUserId;
    final page = hasMediaAccount
        ? MediaInterviewPage(
            initialRepUserId: repUserId != null && repUserId > 0
                ? '$repUserId'
                : null,
            initialRepName: _rep.fullName,
            lockRepresentative: repUserId != null && repUserId > 0,
          )
        : const MediaAccountRequiredPage();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }
}

// ─── Header pieces ───────────────────────────────────────────────────────────

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initial, required this.size, this.photoUrl});

  final String initial;
  final double size;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final url = photoUrl?.trim();
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.backgroundAccent,
        border: Border.all(color: Colors.white, width: 4),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryDark.withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.9),
            blurRadius: 0,
            spreadRadius: 3,
          ),
        ],
        image: url != null && url.isNotEmpty
            ? DecorationImage(image: appCachedImageProvider(url)!, fit: BoxFit.cover)
            : null,
      ),
      alignment: Alignment.center,
      child: url != null && url.isNotEmpty
          ? null
          : Text(
              initial,
              style: TextStyle(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.w900,
                fontSize: size * 0.38,
              ),
            ),
    );
  }
}

class _FollowButton extends StatelessWidget {
  const _FollowButton({required this.following, required this.onPressed});

  final bool following;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primaryDark,
          backgroundColor: AppColors.backgroundAccent.withValues(alpha: 0.55),
          side: BorderSide(color: AppColors.primary.withValues(alpha: 0.35)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              following
                  ? Icons.notifications_active_outlined
                  : Icons.notifications_none_rounded,
              size: 20,
              color: AppColors.primaryDark,
            ),
            const SizedBox(width: 8),
            Text(
              following ? 'دنبال می‌کنم' : 'دنبال کردن',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 14.5,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
          ],
        ),
      ),
    );
  }
}

class _SoftIconButton extends StatelessWidget {
  const _SoftIconButton({
    required this.icon,
    required this.onPressed,
    this.size = 24,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.72),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: size, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

class _SoftActionButton extends StatelessWidget {
  const _SoftActionButton({
    required this.label,
    required this.icon,
    required this.filled,
    required this.enabled,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool filled;
  final bool enabled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final bg = !enabled
        ? AppColors.border.withValues(alpha: 0.55)
        : filled
        ? AppColors.primaryDark
        : Colors.white.withValues(alpha: 0.75);
    final fg = !enabled
        ? AppColors.textMuted
        : filled
        ? Colors.white
        : AppColors.primaryDark;

    return SizedBox(
      height: 58,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: enabled ? onPressed : null,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: filled || !enabled
                  ? null
                  : Border.all(
                      color: AppColors.primary.withValues(alpha: 0.28),
                    ),
              boxShadow: filled && enabled
                  ? [
                      BoxShadow(
                        color: AppColors.primaryDark.withValues(alpha: 0.18),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: fg),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: fg,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SoftProfileTabs extends StatelessWidget {
  const _SoftProfileTabs({required this.controller});

  final TabController controller;

  static const _labels = ['مطالب', 'ویدئوها و لایوها', 'درباره و عملکرد'];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            height: 48,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.glassFill.withValues(alpha: 0.82),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.glassBorder),
            ),
            child: TabBar(
              controller: controller,
              dividerColor: Colors.transparent,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.95),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryDark.withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              labelColor: AppColors.primaryDark,
              unselectedLabelColor: AppColors.textMuted,
              labelStyle: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
              ),
              splashBorderRadius: BorderRadius.circular(14),
              tabs: [for (final label in _labels) Tab(text: label)],
            ),
          ),
        ),
      ),
    );
  }
}

class _SoftTabBarDelegate extends SliverPersistentHeaderDelegate {
  _SoftTabBarDelegate({required this.child});

  final Widget child;

  @override
  double get minExtent => 66;

  @override
  double get maxExtent => 66;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return ColoredBox(
      color: AppColors.background.withValues(alpha: overlapsContent ? 0.96 : 0),
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _SoftTabBarDelegate oldDelegate) =>
      child != oldDelegate.child;
}

// ─── Tabs ────────────────────────────────────────────────────────────────────

enum _ProfileMenuKind { about, reports, media }

class _PostsTab extends StatefulWidget {
  const _PostsTab({
    required this.repUserId,
    required this.name,
    required this.initial,
    required this.onMenu,
    this.photoUrl,
  });

  final int? repUserId;
  final String name;
  final String initial;
  final String? photoUrl;
  final void Function(_ProfileMenuKind) onMenu;

  @override
  State<_PostsTab> createState() => _PostsTabState();
}

class _PostsTabState extends State<_PostsTab> {
  final _repo = RepresentativesRepository();
  List<RepPost> _posts = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = widget.repUserId;
    if (id == null || id <= 0) {
      setState(() {
        _posts = const [];
        _loading = false;
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final posts = await _repo.fetchRepPosts(id);
      if (!mounted) return;
      setState(() {
        _posts = posts;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'بارگذاری مطالب ناموفق بود.';
        _loading = false;
      });
    }
  }

  Future<void> _toggleLike(int index) async {
    final p = _posts[index];
    final prev = p;
    setState(() {
      _posts = [..._posts];
      final liked = !p.likedByMe;
      _posts[index] = p.copyWith(
        likedByMe: liked,
        likeCount: liked
            ? p.likeCount + 1
            : (p.likeCount - 1).clamp(0, 1 << 30),
      );
    });
    try {
      final liked = await _repo.togglePostLike(p.id);
      if (!mounted) return;
      setState(() {
        _posts = [..._posts];
        _posts[index] = prev.copyWith(
          likedByMe: liked,
          likeCount: liked
              ? (prev.likedByMe ? prev.likeCount : prev.likeCount + 1)
              : (prev.likedByMe
                    ? (prev.likeCount - 1).clamp(0, 1 << 30)
                    : prev.likeCount),
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _posts = [..._posts];
        _posts[index] = prev;
      });
    }
  }

  Future<void> _toggleSave(int index) async {
    final p = _posts[index];
    final prev = p;
    setState(() {
      _posts = [..._posts];
      _posts[index] = p.copyWith(savedByMe: !p.savedByMe);
    });
    try {
      final saved = await _repo.togglePostSave(p.id);
      if (!mounted) return;
      setState(() {
        _posts = [..._posts];
        _posts[index] = prev.copyWith(savedByMe: saved);
      });
      if (saved && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('در علاقه‌مندی‌ها ذخیره شد'),
            action: SnackBarAction(
              label: 'مشاهده علاقه‌مندی‌ها',
              onPressed: () {
                Navigator.of(context).popUntil((r) => r.isFirst);
                AppShellNav.goToFavorites();
              },
            ),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _posts = [..._posts];
        _posts[index] = prev;
      });
    }
  }

  void _openPost(RepPost post) {
    Navigator.of(context)
        .push(
          MaterialPageRoute(
            builder: (_) =>
                RepPostDetailPage(postId: post.id, initialPost: post),
          ),
        )
        .then((_) {
          if (mounted) _load();
        });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('تلاش مجدد')),
            ],
          ),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
      children: [
        if (_posts.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 36),
            child: Column(
              children: [
                Icon(
                  Icons.article_outlined,
                  size: 44,
                  color: AppColors.textMuted,
                ),
                const SizedBox(height: 10),
                Text(
                  'هنوز مطلبی منتشر نشده است.',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
                ),
              ],
            ),
          )
        else
          for (var i = 0; i < _posts.length; i++) ...[
            _FeedPostCard(
              post: _posts[i],
              name: widget.name,
              initial: widget.initial,
              photoUrl: widget.photoUrl,
              onOpen: () => _openPost(_posts[i]),
              onLike: () => _toggleLike(i),
              onSave: () => _toggleSave(i),
            ),
            const SizedBox(height: 12),
          ],
        const SizedBox(height: 6),
        _ProfileMenuList(onMenu: widget.onMenu),
      ],
    );
  }
}

class _FeedPostCard extends StatelessWidget {
  const _FeedPostCard({
    required this.post,
    required this.name,
    required this.initial,
    required this.onOpen,
    required this.onLike,
    required this.onSave,
    this.photoUrl,
  });

  final RepPost post;
  final String name;
  final String initial;
  final String? photoUrl;
  final VoidCallback onOpen;
  final VoidCallback onLike;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: Colors.white.withValues(alpha: 0.78),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onOpen,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (post.isPinned)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'گفتگوی هفته',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                    backgroundImage: appCachedImageProvider(photoUrl),
                    child: photoUrl == null || photoUrl!.isEmpty
                        ? Text(
                            initial,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          )
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      name,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if ((post.title ?? '').trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    post.title!,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ),
              () {
                final rawBody = post.body.trim().isEmpty ? post.preview : post.body;
                final cleanText = RichBodyCodec.plainPreview(rawBody, max: 180);
                final firstImg =
                    RichBodyCodec.firstImageUrl(post.body) ?? post.attachmentUrl;
                final imgCount = RichBodyCodec.imageCount(post.body);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (cleanText.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: RichBodyView(
                          body: rawBody,
                          showImages: false,
                          maxTextBlocks: 1,
                          textStyle: textTheme.bodyMedium?.copyWith(height: 1.55),
                        ),
                      ),
                    if (firstImg != null && firstImg.trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: AspectRatio(
                            aspectRatio: 16 / 9,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                AppCachedNetworkImage(
                                  imageUrl: firstImg.trim(),
                                  fit: BoxFit.cover,
                                  errorWidget: Container(
                                    color: AppColors.backgroundAccent,
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.broken_image_outlined,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ),
                                if (imgCount > 1)
                                  Positioned(
                                    bottom: 8,
                                    left: 8,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.65),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.photo_library_outlined,
                                            size: 13,
                                            color: Colors.white,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${toPersianNumber(imgCount)} تصویر',
                                            style: textTheme.labelSmall?.copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              }(),
              const SizedBox(height: 8),
              Row(
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: onLike,
                    icon: Icon(
                      post.likedByMe ? Icons.favorite : Icons.favorite_border,
                      size: 20,
                      color: post.likedByMe
                          ? Colors.redAccent
                          : AppColors.textMuted,
                    ),
                  ),
                  Text(
                    toPersianNumber(post.likeCount),
                    style: textTheme.labelSmall,
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: onSave,
                    icon: Icon(
                      post.savedByMe ? Icons.bookmark : Icons.bookmark_border,
                      size: 20,
                      color: post.savedByMe
                          ? AppColors.primary
                          : AppColors.textMuted,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.chat_bubble_outline,
                    size: 16,
                    color: AppColors.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    toPersianNumber(post.commentCount),
                    style: textTheme.labelSmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VideosTab extends StatefulWidget {
  const _VideosTab({required this.repUserId});

  final int? repUserId;

  @override
  State<_VideosTab> createState() => _VideosTabState();
}

class _VideosTabState extends State<_VideosTab> {
  final _repo = RepresentativesRepository();
  final _vsRepo = VirtualSessionsRepository();
  List<RepPost> _videos = const [];
  List<RepPost> _lives = const [];
  List<VirtualSessionItem> _repSessions = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = widget.repUserId;
    if (id == null || id <= 0) {
      setState(() {
        _videos = const [];
        _lives = const [];
        _repSessions = const [];
        _loading = false;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repFutures = await Future.wait([
        _repo.fetchRepVideosAndLives(id),
        _vsRepo
            .fetchFeed(repUserId: id)
            .then((feed) => feed.where((s) => s.repUserId == id).toList())
            .catchError((_) => <VirtualSessionItem>[]),
      ]);
      if (!mounted) return;
      final data = repFutures[0] as ({List<RepPost> videos, List<RepPost> lives});
      final vsList = repFutures[1] as List<VirtualSessionItem>;
      setState(() {
        _videos = data.videos;
        _lives = data.lives;
        _repSessions = vsList;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'بارگذاری ویدیوها و لایوها ناموفق بود.';
        _loading = false;
      });
    }
  }

  Future<void> _openVideo(RepPost post) async {
    final vs = _repSessions
        .where(
          (s) =>
              s.id == post.id ||
              int.tryParse((post.mediaUrl ?? '').trim()) == s.id,
        )
        .firstOrNull;

    if (post.isLiveNow || (vs?.isLive ?? false)) {
      final parsedId = vs?.id ?? int.tryParse((post.mediaUrl ?? '').trim());
      if (parsedId != null) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => CitizenLiveSessionPage(sessionId: parsedId),
          ),
        );
        return;
      }
      try {
        final feed = await _vsRepo.fetchFeed();
        final match = feed
            .where((s) => s.repUserId == post.repUserId && s.isLive)
            .firstOrNull;
        if (!mounted) return;
        if (match != null) {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => CitizenLiveSessionPage(sessionId: match.id),
            ),
          );
          return;
        }
      } catch (_) {}
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const VirtualSessionsFeedPage(),
        ),
      );
      return;
    }

    var url = (post.mediaUrl ?? '').trim();
    if (vs?.recordingUrl != null && vs!.recordingUrl!.trim().isNotEmpty) {
      url = vs.recordingUrl!.trim();
    } else if ((post.attachmentUrl ?? '').trim().isNotEmpty &&
        (url.isEmpty || int.tryParse(url) != null)) {
      url = post.attachmentUrl!.trim();
    }

    if (url.isEmpty || int.tryParse(url) != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('آدرس ویدیو در دسترس نیست.'),
        ),
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RepVideoPlayerPage(
          videoUrl: url,
          title: vs?.title ?? post.title,
          caption: vs?.description ?? post.body,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('تلاش مجدد')),
            ],
          ),
        ),
      );
    }

    // ادغام جلسات زنده
    final liveNow = <RepPost>[];
    for (final s in _repSessions.where((s) => s.isLive)) {
      final match = _lives
          .where(
            (l) =>
                l.id == s.id ||
                int.tryParse((l.mediaUrl ?? '').trim()) == s.id,
          )
          .firstOrNull;
      liveNow.add(
        match ??
            RepPost(
              id: s.id,
              repUserId: s.repUserId,
              title: s.title,
              body: s.description ?? '',
              kind: 'live',
              liveStatus: 'live',
              mediaUrl: '${s.id}',
              scheduledAt: s.scheduledAt,
              remindedByMe: s.remindedByMe,
            ),
      );
    }
    for (final l in _lives.where((l) => l.isLiveNow)) {
      if (!liveNow.any(
        (p) =>
            p.id == l.id ||
            int.tryParse((p.mediaUrl ?? '').trim()) == l.id,
      )) {
        liveNow.add(l);
      }
    }

    // ادغام جلسات زمان‌بندی‌شده
    final scheduledCards = <_UpcomingLiveCard>[];
    for (final s in _repSessions.where((s) => s.isScheduled)) {
      final match = _lives
          .where(
            (l) =>
                l.id == s.id ||
                int.tryParse((l.mediaUrl ?? '').trim()) == s.id,
          )
          .firstOrNull;
      scheduledCards.add(
        _UpcomingLiveCard(
          session: s,
          post: match,
          onRemind: () => _toggleRemindForSession(sessionId: s.id, post: match),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => VirtualSessionDetailPage(sessionId: s.id),
              ),
            );
          },
        ),
      );
    }
    for (final l in _lives.where((l) => l.isLiveScheduled)) {
      final already = scheduledCards.any(
        (c) =>
            c.sessionId == l.id ||
            (int.tryParse((l.mediaUrl ?? '').trim()) ?? -1) == c.sessionId,
      );
      final rawWhen = (l.scheduledAt ?? '').trim();
      if (!already && rawWhen.isNotEmpty) {
        scheduledCards.add(
          _UpcomingLiveCard(
            post: l,
            onRemind: () => _toggleRemindForSession(post: l),
            onTap: () {
              final parsedId = int.tryParse((l.mediaUrl ?? '').trim()) ?? l.id;
              if (parsedId > 0) {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => VirtualSessionDetailPage(sessionId: parsedId),
                  ),
                );
              }
            },
          ),
        );
      }
    }

    // ادغام آرشیو
    final archived = <RepPost>[..._lives.where((l) => l.isLiveArchived)];
    for (final s in _repSessions.where(
      (s) => s.isEnded && (s.recordingUrl ?? '').trim().isNotEmpty,
    )) {
      if (!archived.any(
        (l) =>
            l.id == s.id ||
            int.tryParse((l.mediaUrl ?? '').trim()) == s.id,
      )) {
        archived.add(
          RepPost(
            id: s.id,
            repUserId: s.repUserId,
            title: s.title,
            body: s.description ?? '',
            kind: 'live',
            liveStatus: 'ended',
            mediaUrl: s.recordingUrl,
            attachmentUrl: s.recordingUrl,
            createdAt: s.endedAt ?? s.createdAt,
          ),
        );
      }
    }

    final empty =
        liveNow.isEmpty &&
        scheduledCards.isEmpty &&
        archived.isEmpty &&
        _videos.isEmpty;

    if (empty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 48, 16, 32),
          children: [
            Icon(Icons.videocam_outlined, size: 48, color: AppColors.textMuted),
            const SizedBox(height: 12),
            Text(
              'هنوز ویدیو یا لایوی منتشر نشده است.',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        children: [
          if (scheduledCards.isNotEmpty) ...[
            for (final card in scheduledCards) ...[
              card,
              const SizedBox(height: 12),
            ],
          ],
          if (liveNow.isNotEmpty) ...[
            _MediaSectionHeader(
              title: 'در حال برگزاری',
              accent: AppColors.moduleRose,
              icon: Icons.sensors_rounded,
            ),
            const SizedBox(height: 10),
            for (final live in liveNow) ...[
              _LiveMediaCard(post: live, onOpen: () => _openVideo(live)),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 8),
          ],
          if (_videos.isNotEmpty) ...[
            const _MediaSectionHeader(
              title: 'ویدیوها',
              accent: AppColors.moduleBlue,
              icon: Icons.videocam_rounded,
            ),
            const SizedBox(height: 10),
            for (final v in _videos) ...[
              _VideoListCard(
                title: (v.title ?? '').trim().isNotEmpty
                    ? v.title!.trim()
                    : (v.mediaLabel ?? 'ویدیو'),
                subtitle: v.body.trim().isEmpty ? 'بدون کپشن' : v.body.trim(),
                meta: 'ویدیو',
                onOpen: () => _openVideo(v),
              ),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 8),
          ],
          if (archived.isNotEmpty) ...[
            const _MediaSectionHeader(
              title: 'لایوهای ذخیره‌شده',
              accent: AppColors.accent,
              icon: Icons.history_rounded,
            ),
            const SizedBox(height: 10),
            for (final live in archived) ...[
              _LiveMediaCard(post: live, onOpen: () => _openVideo(live)),
              const SizedBox(height: 12),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _toggleRemindForSession({int? sessionId, RepPost? post}) async {
    final id =
        sessionId ?? int.tryParse((post?.mediaUrl ?? '').trim()) ?? post?.id;
    if (id == null || id <= 0) return;
    try {
      final reminded = await _vsRepo.toggleReminder(id);
      if (!mounted) return;
      setState(() {
        _repSessions = _repSessions
            .map((s) => s.id == id ? s.copyWith(remindedByMe: reminded) : s)
            .toList();
        _lives = _lives
            .map(
              (l) => (l.id == id ||
                      int.tryParse((l.mediaUrl ?? '').trim()) == id)
                  ? l.copyWith(remindedByMe: reminded)
                  : l,
            )
            .toList();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(reminded ? 'یادآوری ثبت شد.' : 'یادآوری لغو شد.'),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ثبت یادآوری ناموفق بود.')),
      );
    }
  }
}

class _UpcomingLiveCard extends StatelessWidget {
  const _UpcomingLiveCard({
    this.post,
    this.session,
    required this.onRemind,
    this.onTap,
  }) : assert(post != null || session != null);

  final RepPost? post;
  final VirtualSessionItem? session;
  final VoidCallback onRemind;
  final VoidCallback? onTap;

  int get sessionId =>
      session?.id ??
      int.tryParse((post?.mediaUrl ?? '').trim()) ??
      post?.id ??
      0;

  String get title {
    final t = (session?.title ?? post?.title ?? '').trim();
    return t.isNotEmpty ? t : 'گفتگوی بعدی';
  }

  String get scheduledRaw =>
      (session?.scheduledAt ?? post?.scheduledAt ?? '').trim();

  bool get isLive => session?.isLive ?? (post?.isLiveNow ?? false);

  bool get reminded =>
      session?.remindedByMe ?? post?.remindedByMe ?? false;

  int get liveParticipants => session?.liveParticipants ?? 0;

  static String _formatScheduled(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final dt = DateTime.tryParse(raw.replaceFirst(' ', 'T'))?.toLocal();
    if (dt == null) return toPersianDigits(raw);
    final date = JalaliDates.format(dt);
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$date • ساعت ${toPersianDigits('$hour:$minute')}';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final when = _formatScheduled(scheduledRaw);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          if (onTap != null) {
            onTap!();
            return;
          }
          if (sessionId > 0) {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => isLive
                    ? CitizenLiveSessionPage(sessionId: sessionId)
                    : VirtualSessionDetailPage(sessionId: sessionId),
              ),
            );
          } else {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const VirtualSessionsFeedPage(),
              ),
            );
          }
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF8E7),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE8D9A8)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.event_rounded,
                    size: 18,
                    color: Color(0xFF8A6A00),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'گفتگوی بعدی',
                    style: textTheme.labelMedium?.copyWith(
                      color: const Color(0xFF8A6A00),
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  if (isLive)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEE2E2),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const _PulsingRedDot(),
                          const SizedBox(width: 5),
                          Text(
                            'در حال برگزاری • ${toPersianNumber(liveParticipants)} بیننده',
                            style: textTheme.labelSmall?.copyWith(
                              color: const Color(0xFFDC2626),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (when.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        when,
                        style: textTheme.labelSmall?.copyWith(
                          color: const Color(0xFF8A6A00),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  color: AppColors.primaryDark,
                ),
              ),
              if (when.isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 16,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      when,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onRemind,
                  icon: Icon(
                    reminded
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_none_rounded,
                  ),
                  label: Text(
                    reminded ? 'یادآوری شد ✓' : 'یادآوری کن 🔔',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// نقطه قرمز ضربان‌دار برای نشان دادن وضعیت زنده (Live).
class _PulsingRedDot extends StatefulWidget {
  const _PulsingRedDot();

  @override
  State<_PulsingRedDot> createState() => _PulsingRedDotState();
}

class _PulsingRedDotState extends State<_PulsingRedDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scaleAnimation;
  late final Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.25).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
    _opacityAnimation = Tween<double>(begin: 0.55, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        return Opacity(
          opacity: _opacityAnimation.value,
          child: Transform.scale(
            scale: _scaleAnimation.value,
            child: child,
          ),
        );
      },
      child: Container(
        width: 8,
        height: 8,
        decoration: const BoxDecoration(
          color: Color(0xFFDC2626),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class _MediaSectionHeader extends StatelessWidget {
  const _MediaSectionHeader({
    required this.title,
    required this.accent,
    required this.icon,
  });

  final String title;
  final Color accent;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: accent),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w900,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _LiveMediaCard extends StatelessWidget {
  const _LiveMediaCard({required this.post, required this.onOpen});

  final RepPost post;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isLive = post.isLiveNow;
    final title = (post.title ?? '').trim().isNotEmpty
        ? post.title!.trim()
        : (post.mediaLabel ?? 'لایو');
    final subtitle = post.body.trim().isEmpty
        ? 'بدون توضیح'
        : RichBodyCodec.plainPreview(post.body.trim(), max: 120);
    final duration = post.liveDurationMin;
    final metaParts = <String>[
      if (isLive) 'در حال برگزاری' else 'آرشیو لایو',
      if (duration != null && duration > 0)
        '${toPersianNumber(duration)} دقیقه',
    ];

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isLive
                  ? AppColors.moduleRose.withValues(alpha: 0.45)
                  : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isLive)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.moduleRose.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: AppColors.moduleRose,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'زنده',
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.moduleRose,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    Text(
                      title,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      metaParts.join(' · '),
                      style: textTheme.labelSmall?.copyWith(
                        color: isLive
                            ? AppColors.moduleRose
                            : AppColors.textMuted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _Thumb(onTap: onOpen, width: 96, height: 72, live: isLive),
            ],
          ),
        ),
      ),
    );
  }
}

class _AboutTab extends StatelessWidget {
  const _AboutTab({
    required this.representative,
    required this.districtLabel,
    required this.specialField,
    required this.periodLabel,
    required this.followerCount,
    required this.postCount,
    required this.videoCount,
    required this.metaLoaded,
    required this.onMenu,
    this.publicIntro,
    this.bio,
    this.officeHours,
    this.commissionLabel,
    this.interestTags = const [],
  });

  final Representative representative;
  final String districtLabel;
  final String specialField;
  final String? publicIntro;
  final String? bio;
  final String? officeHours;
  final String? commissionLabel;
  final List<String> interestTags;
  final String periodLabel;
  final int followerCount;
  final int postCount;
  final int videoCount;
  final bool metaLoaded;
  final void Function(_ProfileMenuKind) onMenu;

  String get _introBody {
    final intro = (publicIntro ?? '').trim();
    if (intro.isNotEmpty) return intro;
    final district = (representative.electoralDistrict ?? '').trim();
    final bits = <String>[
      '${representative.fullName}، $districtLabel',
      if (representative.periodNo > 0)
        'در دوره ${toPersianNumber(representative.periodNo)} مجلس شورای اسلامی',
      if (district.isNotEmpty) 'نماینده مردم $district',
    ];
    return '${bits.join(' ')}.';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hours = (officeHours ?? '').trim();
    final bioText = (bio ?? '').trim().isNotEmpty
        ? bio!.trim()
        : (publicIntro ?? '').trim();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
      children: [
        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.person_outline_rounded,
                    size: 20,
                    color: AppColors.primaryDark,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'درباره ${representative.fullName}',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _introBody,
                style: textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.65,
                ),
              ),
              const SizedBox(height: 14),
              _AboutRow(
                label: 'آدرس دفتر',
                value: hours.isNotEmpty ? toPersianDigits(hours) : 'هنوز ثبت نشده',
              ),
              _AboutRow(
                label: 'زندگی‌نامه',
                value: bioText.isNotEmpty ? bioText : 'هنوز ثبت نشده',
              ),
              if (interestTags.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: interestTags
                      .map(
                        (t) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            t,
                            style: textTheme.labelMedium?.copyWith(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ],
          ),
        ),
        if (hours.isNotEmpty) ...[
          const SizedBox(height: 14),
          _SectionCard(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.headset_mic_outlined,
                    color: AppColors.primaryDark,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'پاسخ‌گویی دفتر',
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        toPersianDigits(hours),
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        _SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'آمار صفحه',
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 12),
              if (!metaLoaded)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        value: toPersianNumber(followerCount),
                        label: 'دنبال‌کننده',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatTile(
                        value: toPersianNumber(postCount),
                        label: 'مطلب',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _StatTile(
                        value: toPersianNumber(videoCount),
                        label: 'ویدیو/لایو',
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        _ProfileMenuList(onMenu: onMenu),
      ],
    );
  }
}

// ─── Feed cards ──────────────────────────────────────────────────────────────

class _VideoListCard extends StatelessWidget {
  const _VideoListCard({
    required this.title,
    required this.subtitle,
    required this.meta,
    required this.onOpen,
  });

  final String title;
  final String subtitle;
  final String meta;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      meta,
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _Thumb(onTap: onOpen, width: 96, height: 72),
            ],
          ),
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.onTap,
    this.width = 112,
    this.height = 84,
    this.live = false,
  });

  final VoidCallback onTap;
  final double width;
  final double height;
  final bool live;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(AppAssets.knowMajlis, fit: BoxFit.cover),
              Container(
                color: Colors.black.withValues(alpha: live ? 0.38 : 0.28),
              ),
              Center(
                child: Icon(
                  live ? Icons.sensors_rounded : Icons.play_circle_fill_rounded,
                  color: live ? AppColors.moduleRose : Colors.white,
                  size: 36,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileMenuList extends StatelessWidget {
  const _ProfileMenuList({required this.onMenu});

  final void Function(_ProfileMenuKind) onMenu;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _MenuTile(
          title: 'گزارش فعالیت‌ها',
          subtitle: 'نشست‌ها، بازدیدها و پیگیری‌ها',
          icon: ParlinkIcons.chart,
          iconColor: AppColors.accent,
          onTap: () => onMenu(_ProfileMenuKind.reports),
        ),
        const SizedBox(height: 10),
        _MenuTile(
          title: 'درخواست مصاحبه برای رسانه‌ها',
          subtitle: 'ارتباط رسانه‌ای',
          icon: ParlinkIcons.mic,
          iconColor: AppColors.accent,
          onTap: () => onMenu(_ProfileMenuKind.media),
        ),
      ],
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _AboutRow extends StatelessWidget {
  const _AboutRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.backgroundAccent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            toPersianDigits(value),
            style: const TextStyle(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w900,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
