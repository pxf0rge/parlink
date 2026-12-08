import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:parlink/core/network/api_exception.dart';
import 'package:parlink/core/theme/app_colors.dart';
import 'package:parlink/core/utils/persian_digits.dart';
import 'package:parlink/core/widgets/app_cached_image.dart';
import 'package:parlink/core/widgets/parlink_icons.dart';
import 'package:parlink/features/virtual_session/data/virtual_sessions_repository.dart';
import 'package:parlink/features/virtual_session/domain/virtual_session_model.dart';
import 'package:parlink/features/virtual_session/presentation/widgets/citizen_chat_sheet.dart';
import 'package:parlink/features/virtual_session/presentation/widgets/citizen_qa_sheet.dart';

/// صفحه تماشای زنده جلسه مجازی برای شهروند (یک به چند).
class CitizenLiveSessionPage extends StatefulWidget {
  const CitizenLiveSessionPage({
    required this.sessionId,
    super.key,
  });

  final int sessionId;

  @override
  State<CitizenLiveSessionPage> createState() => _CitizenLiveSessionPageState();
}

class _CitizenLiveSessionPageState extends State<CitizenLiveSessionPage>
    with TickerProviderStateMixin {
  final VirtualSessionsRepository _repo = VirtualSessionsRepository();

  bool _isLoading = true;
  String? _joinErrorCode;
  String? _errorMessage;

  VirtualSessionItem? _session;
  Map<String, dynamic>? _media;
  String _mediaMode = 'none';

  Room? _room;
  EventsListener<RoomEvent>? _roomListener;
  VideoTrack? _remoteVideoTrack;
  bool _isVideoMutedByRep = false;
  bool _isSpeakerMuted = false;

  Timer? _pollTimer;
  Timer? _liveFeedTimer;
  Timer? _overlayTimer;
  int _lastChatId = 0;
  int _lastQuestionId = 0;
  String? _liveOverlayAuthor;
  String? _liveOverlayText;
  bool _liveOverlayIsQa = false;
  bool _isSessionEndedHandled = false;
  bool _hasLeft = false;

  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;
  late final AnimationController _soundWaveController;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.35, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _soundWaveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();

    _joinSession();
    _liveFeedTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _pollLiveFeed(),
    );
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _liveFeedTimer?.cancel();
    _overlayTimer?.cancel();
    _pulseController.dispose();
    _soundWaveController.dispose();

    _roomListener?.cancelAll();
    _room?.disconnect();
    _room?.dispose();

    if (!_hasLeft) {
      _repo.leave(widget.sessionId).ignore();
    }

    super.dispose();
  }

  Future<void> _pollLiveFeed() async {
    if (!mounted || _isSessionEndedHandled) return;
    try {
      final msgs = await _repo.fetchMessages(widget.sessionId, limit: 10);
      final qs = await _repo.fetchQuestions(widget.sessionId);
      if (!mounted) return;
      if (msgs.isNotEmpty) {
        final latest = msgs.last;
        if (_lastChatId == 0) {
          _lastChatId = latest.id;
        } else if (latest.id > _lastChatId) {
          _lastChatId = latest.id;
          _showLiveOverlay(latest.authorName, latest.body, isQa: false);
        }
      }
      if (qs.isNotEmpty) {
        final latestQ = qs.last;
        if (_lastQuestionId == 0) {
          _lastQuestionId = latestQ.id;
        } else if (latestQ.id > _lastQuestionId) {
          _lastQuestionId = latestQ.id;
          _showLiveOverlay(latestQ.authorName, latestQ.body, isQa: true);
        }
      }
    } catch (_) {}
  }

  void _showLiveOverlay(String author, String text, {required bool isQa}) {
    _overlayTimer?.cancel();
    setState(() {
      _liveOverlayAuthor = author;
      _liveOverlayText = text;
      _liveOverlayIsQa = isQa;
    });
    _overlayTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) {
        setState(() => _liveOverlayText = null);
      }
    });
  }

  Future<void> _joinSession() async {
    setState(() {
      _isLoading = true;
      _joinErrorCode = null;
      _errorMessage = null;
    });

    try {
      final joinData = await _repo.join(widget.sessionId);
      if (!mounted) return;

      final rawSession = joinData['session'];
      if (rawSession is Map<String, dynamic>) {
        _session = VirtualSessionItem.fromJson(rawSession);
      }

      final media = joinData['media'];
      if (media is Map<String, dynamic>) {
        _media = media;
        _mediaMode = (media['mode'] ?? 'none').toString();
      }

      setState(() {
        _isLoading = false;
      });

      _startWatcherTimer();

      if (_mediaMode == 'livekit') {
        await _initLiveKit();
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _joinErrorCode = e.code;
        _errorMessage = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _joinErrorCode = 'UNKNOWN_ERROR';
        _errorMessage = 'خطا در ورود به جلسه پخش زنده.';
      });
    }
  }

  Future<void> _initLiveKit() async {
    final url = _media?['url']?.toString();
    final token = _media?['token']?.toString();

    if (url == null || url.isEmpty || token == null || token.isEmpty) {
      return;
    }

    try {
      final room = Room(
        roomOptions: const RoomOptions(
          adaptiveStream: true,
          dynacast: true,
        ),
      );
      _room = room;

      final listener = room.createListener();
      _roomListener = listener;

      listener
        ..on<TrackSubscribedEvent>((event) {
          if (!mounted) return;
          if (event.track is VideoTrack) {
            setState(() {
              _remoteVideoTrack = event.track as VideoTrack;
              _isVideoMutedByRep = false;
            });
          }
          if (event.track is AudioTrack && _isSpeakerMuted) {
            event.publication.disable().ignore();
          }
        })
        ..on<TrackUnsubscribedEvent>((event) {
          if (!mounted) return;
          if (event.track == _remoteVideoTrack) {
            setState(() {
              _remoteVideoTrack = null;
            });
          }
        })
        ..on<TrackMutedEvent>((event) {
          if (!mounted) return;
          if (event.publication.kind == TrackType.VIDEO &&
              event.publication.track == _remoteVideoTrack) {
            setState(() {
              _isVideoMutedByRep = true;
            });
          }
        })
        ..on<TrackUnmutedEvent>((event) {
          if (!mounted) return;
          if (event.publication.kind == TrackType.VIDEO &&
              event.publication.track == _remoteVideoTrack) {
            setState(() {
              _isVideoMutedByRep = false;
            });
          }
        })
        ..on<RoomDisconnectedEvent>((event) {
          if (!mounted) return;
          setState(() {
            _remoteVideoTrack = null;
          });
        });

      await room.connect(url, token);

      if (!mounted) return;
      _scanExistingRemoteTracks();
    } catch (_) {
      // Fallback gracefully to placeholder live stage if SFU is offline.
    }
  }

  void _scanExistingRemoteTracks() {
    final room = _room;
    if (room == null) return;

    for (final participant in room.remoteParticipants.values) {
      for (final publication in participant.trackPublications.values) {
        if (publication.kind == TrackType.VIDEO &&
            publication.track is VideoTrack) {
          setState(() {
            _remoteVideoTrack = publication.track as VideoTrack;
            _isVideoMutedByRep = publication.muted;
          });
          return;
        }
      }
    }
  }

  void _startWatcherTimer() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 6), (_) async {
      if (!mounted || _isSessionEndedHandled) return;

      try {
        final updated = await _repo.fetchSession(widget.sessionId);
        if (!mounted || _isSessionEndedHandled) return;

        if (updated.isEnded || updated.status != 'live') {
          _isSessionEndedHandled = true;
          _pollTimer?.cancel();
          await _onSessionEndedByRepresentative();
        } else {
          setState(() {
            _session = updated;
          });
        }
      } catch (_) {
        // Polling errors are ignored to avoid interrupting the stream.
      }
    });
  }

  Future<void> _onSessionEndedByRepresentative() async {
    await _disconnectRoom();

    if (!mounted) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.info_outline_rounded, color: AppColors.accent, size: 26),
              SizedBox(width: 8),
              Text(
                'پایان جلسه',
                style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: const Text(
            'جلسه توسط نماینده به پایان رسید.',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              color: AppColors.textPrimary,
              height: 1.5,
            ),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              ),
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text(
                'متوجه شدم',
                style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _disconnectRoom() async {
    try {
      await _roomListener?.cancelAll();
      await _room?.disconnect();
      await _room?.dispose();
    } catch (_) {}
    _room = null;
    _roomListener = null;
    _remoteVideoTrack = null;
  }

  Future<void> _toggleSpeaker() async {
    setState(() {
      _isSpeakerMuted = !_isSpeakerMuted;
    });

    final room = _room;
    if (room != null) {
      for (final participant in room.remoteParticipants.values) {
        for (final pub in participant.trackPublications.values) {
          if (pub.kind == TrackType.AUDIO) {
            if (_isSpeakerMuted) {
              await pub.disable();
            } else {
              await pub.enable();
            }
          }
        }
      }
    }
  }

  Future<void> _confirmAndExit() async {
    final shouldLeave = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Row(
            children: [
              Icon(Icons.logout_rounded, color: Colors.redAccent, size: 24),
              SizedBox(width: 8),
              Text(
                'خروج از جلسه',
                style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: const Text(
            'آیا مایل به خروج از پخش زنده جلسه هستید؟',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 14,
              color: AppColors.textPrimary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text(
                'انصراف',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text(
                'خروج از جلسه',
                style: TextStyle(fontFamily: 'Vazirmatn', fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );

    if (shouldLeave == true && mounted) {
      _hasLeft = true;
      _pollTimer?.cancel();
      await _disconnectRoom();
      try {
        await _repo.leave(widget.sessionId);
      } catch (_) {}
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }


  void _showSessionDetailsSheet() {
    final session = _session;
    if (session == null) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: Color(0xFF1E293B),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                session.title,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.person_outline_rounded,
                      color: AppColors.primaryLight, size: 18),
                  const SizedBox(width: 6),
                  Text(
                    session.repName,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontSize: 14,
                      color: Colors.white,
                    ),
                  ),
                  if (session.electoralDistrict != null &&
                      session.electoralDistrict!.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        session.electoralDistrict!,
                        style: const TextStyle(
                          fontFamily: 'Vazirmatn',
                          fontSize: 11,
                          color: Colors.white70,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (session.description != null &&
                  session.description!.trim().isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  session.description!,
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 13,
                    color: Colors.white70,
                    height: 1.6,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _InfoStat(
                      label: 'حاضران آنلاین',
                      value: '${toPersianNumber(session.liveParticipants)} نفر',
                    ),
                    if (session.maxParticipants != null &&
                        session.maxParticipants! > 0)
                      _InfoStat(
                        label: 'سقف ظرفیت',
                        value: '${toPersianNumber(session.maxParticipants!)} نفر',
                      ),
                    _InfoStat(
                      label: 'وضعیت',
                      value: session.statusLabel,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (_isLoading || _joinErrorCode != null) {
          Navigator.of(context).pop();
          return;
        }
        await _confirmAndExit();
      },
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: const Color(0xFF0F172A),
          body: _buildBody(),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return _buildLoadingState();
    }

    if (_joinErrorCode != null) {
      return _buildErrorState();
    }

    return Stack(
      children: [
        // Center Stage (Video track or audio soundwave avatar)
        Positioned.fill(
          child: _buildCenterStage(),
        ),

        // Gradient overlay for top header readability
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 140,
          child: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black87,
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),

        // Top Header
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            child: _buildTopHeader(),
          ),
        ),

        // Live Chat / Q&A disappearing notification overlay
        if (_liveOverlayText != null)
          Positioned(
            bottom: 84,
            left: 16,
            right: 16,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              child: Container(
                key: ValueKey('$_liveOverlayAuthor:$_liveOverlayText'),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.72),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _liveOverlayIsQa
                        ? AppColors.accent.withValues(alpha: 0.6)
                        : Colors.white24,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _liveOverlayIsQa
                          ? Icons.quiz_outlined
                          : Icons.chat_bubble_outline_rounded,
                      color: _liveOverlayIsQa ? AppColors.accent : Colors.white70,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${_liveOverlayAuthor ?? 'شهروند'}: $_liveOverlayText',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontFamily: 'Vazirmatn',
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

        // Bottom Bar
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: _buildBottomBar(),
        ),
      ],
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryLight),
              strokeWidth: 3,
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'در حال اتصال به جلسه زنده...',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'لطفاً چند لحظه شکیبا باشید',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 13,
              color: Colors.white60,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    final code = _joinErrorCode;

    if (code == 'SESSION_FULL') {
      return _buildSpecialErrorCard(
        icon: Icons.group_off_rounded,
        iconColor: AppColors.accent,
        title: 'ظرفیت جلسه تکمیل شده است',
        description:
            'به دلیل محدودیت حداکثر نفرات تعیین‌شده برای این جلسه، امکان ورود وجود ندارد. می‌توانید پس از پایان جلسه، فایل ضبط‌شده را مشاهده کنید.',
        actionLabel: 'بازگشت به فهرست جلسات',
        onAction: () => Navigator.of(context).pop(),
      );
    }

    if (code == 'SESSION_NOT_LIVE') {
      return _buildSpecialErrorCard(
        icon: Icons.videocam_off_rounded,
        iconColor: AppColors.secondary,
        title: 'جلسه در حال حاضر فعال نیست',
        description:
            'این جلسه هنوز توسط نماینده آغاز نشده یا به پایان رسیده است.',
        actionLabel: 'بازگشت',
        onAction: () => Navigator.of(context).pop(),
      );
    }

    return _buildSpecialErrorCard(
      icon: Icons.error_outline_rounded,
      iconColor: Colors.redAccent,
      title: 'خطا در ورود به جلسه',
      description: _errorMessage ?? 'برقراری ارتباط با پخش زنده ناموفق بود.',
      actionLabel: 'تلاش مجدد',
      onAction: _joinSession,
      secondaryActionLabel: 'بازگشت',
      onSecondaryAction: () => Navigator.of(context).pop(),
    );
  }

  Widget _buildSpecialErrorCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String description,
    required String actionLabel,
    required VoidCallback onAction,
    String? secondaryActionLabel,
    VoidCallback? onSecondaryAction,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: 36),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 13,
                  color: Colors.white70,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  onPressed: onAction,
                  child: Text(
                    actionLabel,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              if (secondaryActionLabel != null && onSecondaryAction != null) ...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: onSecondaryAction,
                  child: Text(
                    secondaryActionLabel,
                    style: const TextStyle(
                      fontFamily: 'Vazirmatn',
                      color: Colors.white60,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopHeader() {
    final session = _session;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // Exit button with confirmation
              InkWell(
                onTap: _confirmAndExit,
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.close_rounded, color: Colors.white, size: 18),
                      SizedBox(width: 4),
                      Text(
                        'خروج',
                        style: TextStyle(
                          fontFamily: 'Vazirmatn',
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 10),

              // Pulsing Live badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.red.withValues(alpha: 0.4),
                      blurRadius: 8,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _pulseAnimation,
                      builder: (context, child) => Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: _pulseAnimation.value),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'پخش زنده',
                      style: TextStyle(
                        fontFamily: 'Vazirmatn',
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              // Live viewer count
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white24),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.people_alt_rounded,
                        color: Colors.white70, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      '${toPersianNumber(session?.liveParticipants ?? 0)} نفر',
                      style: const TextStyle(
                        fontFamily: 'Vazirmatn',
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Representative bar card
          if (session != null)
            GestureDetector(
              onTap: _showSessionDetailsSheet,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white12),
                ),
                child: Row(
                  children: [
                    _buildRepAvatar(size: 38),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            session.repName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            session.electoralDistrict ?? session.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontFamily: 'Vazirmatn',
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: Colors.white70,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCenterStage() {
    if (_remoteVideoTrack != null && !_isVideoMutedByRep) {
      return VideoTrackRenderer(
        _remoteVideoTrack!,
        fit: VideoViewFit.contain,
      );
    }

    return _buildAudioAndFallbackStage();
  }

  Widget _buildAudioAndFallbackStage() {
    final session = _session;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Concentric pulsing rings around avatar
          AnimatedBuilder(
            animation: _soundWaveController,
            builder: (context, child) {
              final val = _soundWaveController.value;
              return Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 160 + (val * 30),
                    height: 160 + (val * 30),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primary.withValues(alpha: (1 - val) * 0.4),
                        width: 2,
                      ),
                    ),
                  ),
                  Container(
                    width: 130 + (val * 20),
                    height: 130 + (val * 20),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.primaryLight.withValues(alpha: (1 - val) * 0.6),
                        width: 1.5,
                      ),
                    ),
                  ),
                  _buildRepAvatar(size: 96),
                ],
              );
            },
          ),

          const SizedBox(height: 24),

          // Rep Name
          Text(
            session?.repName ?? 'نماینده مجلس',
            style: const TextStyle(
              fontFamily: 'Vazirmatn',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),

          if (session?.electoralDistrict != null &&
              session!.electoralDistrict!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              session.electoralDistrict!,
              style: const TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 13,
                color: Colors.white70,
              ),
            ),
          ],

          const SizedBox(height: 20),

          // Acoustic soundwave animation bars
          _buildSoundWaveBars(),

          const SizedBox(height: 14),

          // Status subtitle
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _isVideoMutedByRep
                      ? Icons.videocam_off_rounded
                      : Icons.mic_rounded,
                  color: AppColors.primaryLight,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  _isVideoMutedByRep
                      ? 'دوربین نماینده خاموش است — پخش صوتی فعال'
                      : (_mediaMode == 'livekit'
                          ? 'پخش صوتی زنده در جریان است'
                          : 'بستر ارتباطی زنده (حالت صوتی)'),
                  style: const TextStyle(
                    fontFamily: 'Vazirmatn',
                    fontSize: 12,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSoundWaveBars() {
    return AnimatedBuilder(
      animation: _soundWaveController,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(5, (index) {
            final offset = index * 0.22;
            final progress = (_soundWaveController.value + offset) % 1.0;
            final heightFactor = math.sin(progress * math.pi);
            final barHeight = 8.0 + (heightFactor * 22.0);

            return Container(
              width: 5,
              height: barHeight,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: AppColors.primaryLight.withValues(
                  alpha: 0.6 + (heightFactor * 0.4),
                ),
                borderRadius: BorderRadius.circular(4),
              ),
            );
          }),
        );
      },
    );
  }

  Widget _buildRepAvatar({required double size}) {
    final avatar = _session?.repAvatar;

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.primary, width: 2),
        color: const Color(0xFF1E293B),
      ),
      child: ClipOval(
        child: avatar != null && avatar.isNotEmpty
            ? AppCachedNetworkImage(
                imageUrl: avatar,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    _avatarPlaceholder(size),
              )
            : _avatarPlaceholder(size),
      ),
    );
  }

  Widget _avatarPlaceholder(double size) {
    return Container(
      color: AppColors.primary.withValues(alpha: 0.2),
      child: Center(
        child: Icon(
          Icons.person_rounded,
          color: AppColors.primaryLight,
          size: size * 0.55,
        ),
      ),
    );
  }

  Widget _buildBottomBar() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withValues(alpha: 0.95),
        border: const Border(
          top: BorderSide(color: Colors.white12, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            children: [
              // Audio Speaker Mute Toggle
              _BottomBarActionButton(
                icon: _isSpeakerMuted
                    ? Icons.volume_off_rounded
                    : Icons.volume_up_rounded,
                iconColor: _isSpeakerMuted ? Colors.redAccent : AppColors.primaryLight,
                label: _isSpeakerMuted ? 'صدا قطع' : 'صدا وصل',
                onTap: _toggleSpeaker,
                isActive: !_isSpeakerMuted,
              ),

              const SizedBox(width: 8),

              // پرسش و پاسخ زنده
              Expanded(
                child: _BottomBarFeatureButton(
                  icon: Icons.quiz_outlined,
                  label: 'پرسش‌وپاسخ',
                  badgeText: 'Q&A',
                  onTap: () => CitizenQaSheet.show(context, widget.sessionId),
                ),
              ),

              const SizedBox(width: 6),

              // گفتگوی زنده متنی
              Expanded(
                child: _BottomBarFeatureButton(
                  icon: ParlinkIcons.chat,
                  label: 'گفتگو',
                  badgeText: 'چت',
                  onTap: () => CitizenChatSheet.show(context, widget.sessionId),
                ),
              ),

              const SizedBox(width: 6),

              // Session details button
              IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white10,
                  foregroundColor: Colors.white70,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                tooltip: 'اطلاعات جلسه',
                icon: const Icon(Icons.info_outline_rounded, size: 20),
                onPressed: _showSessionDetailsSheet,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomBarActionButton extends StatelessWidget {
  const _BottomBarActionButton({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.onTap,
    required this.isActive,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final VoidCallback onTap;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primary.withValues(alpha: 0.15)
              : Colors.red.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isActive
                ? AppColors.primary.withValues(alpha: 0.3)
                : Colors.red.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: iconColor, size: 18),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Vazirmatn',
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: iconColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomBarFeatureButton extends StatelessWidget {
  const _BottomBarFeatureButton({
    required this.icon,
    required this.label,
    required this.badgeText,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String badgeText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white70, size: 16),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: const TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoStat extends StatelessWidget {
  const _InfoStat({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 11,
            color: Colors.white60,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Vazirmatn',
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}
