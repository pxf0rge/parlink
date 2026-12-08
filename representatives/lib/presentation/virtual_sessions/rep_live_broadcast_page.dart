import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:parlink_representatives/core/api/virtual_sessions_api.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:parlink_representatives/core/utils/persian_digits.dart';
import 'package:parlink_representatives/domain/models/virtual_session.dart';
import 'package:parlink_representatives/presentation/virtual_sessions/rep_chat_sheet.dart';
import 'package:parlink_representatives/presentation/virtual_sessions/rep_qa_sheet.dart';

/// صفحه پخش زنده جلسه مجازی برای نماینده (ناشر LiveKit).
class RepLiveBroadcastPage extends StatefulWidget {
  const RepLiveBroadcastPage({
    required this.sessionId,
    required this.sessionTitle,
    super.key,
  });

  final int sessionId;
  final String sessionTitle;

  @override
  State<RepLiveBroadcastPage> createState() => _RepLiveBroadcastPageState();
}

class _RepLiveBroadcastPageState extends State<RepLiveBroadcastPage>
    with SingleTickerProviderStateMixin {
  Room? _room;
  EventsListener<RoomEvent>? _listener;
  LocalVideoTrack? _localVideoTrack;

  VirtualSession? _session;
  bool _loading = true;
  String? _error;
  bool _isFallbackMode = false;
  int _viewerCount = 0;
  bool _micEnabled = true;
  bool _cameraEnabled = true;
  CameraPosition _cameraPosition = CameraPosition.front;
  Timer? _metricsTimer;
  Timer? _overlayTimer;
  Timer? _liveFeedTimer;
  int _lastChatId = 0;
  int _lastQuestionId = 0;
  String? _liveOverlayAuthor;
  String? _liveOverlayText;
  bool _liveOverlayIsQa = false;

  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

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

    _initBroadcast();
    _liveFeedTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _pollLiveFeed(),
    );
  }

  @override
  void dispose() {
    _metricsTimer?.cancel();
    _overlayTimer?.cancel();
    _liveFeedTimer?.cancel();
    _pulseController.dispose();
    _cleanUpLiveKit();
    VirtualSessionsApi.leave(widget.sessionId);
    super.dispose();
  }

  Future<void> _pollLiveFeed() async {
    if (!mounted) return;
    try {
      final msgs = await VirtualSessionsApi.fetchMessages(widget.sessionId, limit: 10);
      final qs = await VirtualSessionsApi.fetchQuestions(widget.sessionId);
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

  Future<void> _cleanUpLiveKit() async {
    try {
      await _listener?.dispose();
      await _localVideoTrack?.stop();
      await _room?.disconnect();
      await _room?.dispose();
    } catch (_) {}
  }

  Future<void> _initBroadcast() async {
    setState(() {
      _loading = true;
      _error = null;
      _isFallbackMode = false;
    });

    try {
      // ۱. بررسی وضعیت جلسه و شروع آن در صورت زمان‌بندی‌شده بودن
      final fetched = await VirtualSessionsApi.fetchSession(widget.sessionId);
      if (fetched != null) {
        _session = fetched;
        _viewerCount = fetched.liveParticipants;
        if (fetched.isScheduled) {
          final started = await VirtualSessionsApi.start(widget.sessionId);
          if (started != null) {
            _session = started;
          }
        }
      }

      // ۲. درخواست صدور دسترسی مدیا و توکن SFU
      final joinData = await VirtualSessionsApi.join(widget.sessionId);
      if (joinData == null) {
        if (!mounted) return;
        setState(() {
          _error = 'امکان برقراری ارتباط با سرور جلسات وجود ندارد.';
          _loading = false;
        });
        return;
      }

      final media = joinData['media'] as Map<String, dynamic>? ?? const {};
      final sessionRaw = joinData['session'] as Map<String, dynamic>? ?? const {};
      if (sessionRaw.isNotEmpty) {
        _viewerCount = (sessionRaw['liveParticipants'] as num?)?.toInt() ?? _viewerCount;
      }

      final mode = media['mode']?.toString() ?? 'none';

      // ۳. مدیریت چرخه حیات اتاق LiveKit
      if (mode == 'livekit') {
        final url = media['url']?.toString() ?? '';
        final token = media['token']?.toString() ?? '';

        if (url.isNotEmpty && token.isNotEmpty) {
          try {
            final room = Room();
            _room = room;
            _listener = room.createListener();

            _listener?.on<ParticipantConnectedEvent>((_) => _updateViewerCount());
            _listener?.on<ParticipantDisconnectedEvent>((_) => _updateViewerCount());
            _listener?.on<RoomDisconnectedEvent>((_) {
              if (mounted) {
                setState(() => _isFallbackMode = true);
              }
            });

            await room.connect(url, token);

            if (!kIsWeb) {
              final statuses = await [
                Permission.camera,
                Permission.microphone,
              ].request();
              final camOk = statuses[Permission.camera]?.isGranted ?? false;
              final micOk = statuses[Permission.microphone]?.isGranted ?? false;
              if ((!camOk || !micOk) && mounted) {
                ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                  const SnackBar(
                    content: Text(
                      'دسترسی به دوربین و میکروفون برای شروع پخش زنده لازم است.',
                      style: TextStyle(fontFamily: 'Vazirmatn'),
                    ),
                    backgroundColor: AppColors.error,
                    duration: Duration(seconds: 4),
                  ),
                );
              }
            }

            await room.localParticipant?.setCameraEnabled(_cameraEnabled);
            await room.localParticipant?.setMicrophoneEnabled(_micEnabled);

            final track = room.localParticipant?.videoTrackPublications.firstOrNull?.track;
            if (track != null) {
              _localVideoTrack = track;
            }
          } catch (e) {
            debugPrint('SFU connection failed: $e');
            _isFallbackMode = true;
            if (mounted) {
              ScaffoldMessenger.maybeOf(context)?.showSnackBar(
                const SnackBar(
                  content: Text(
                    'خطا در برقراری ارتباط با سرور SFU. تصویر برای بینندگان ارسال نمی‌شود.',
                    style: TextStyle(fontFamily: 'Vazirmatn'),
                  ),
                  backgroundColor: AppColors.error,
                  duration: Duration(seconds: 4),
                ),
              );
            }
            await _initFallbackCamera();
          }
        } else {
          _isFallbackMode = true;
          if (mounted) {
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              const SnackBar(
                content: Text(
                  'اطلاعات اتصال سرور پخش زنده ناقص است.',
                  style: TextStyle(fontFamily: 'Vazirmatn'),
                ),
                backgroundColor: AppColors.error,
              ),
            );
          }
          await _initFallbackCamera();
        }
      } else {
        _isFallbackMode = true;
        if (mounted) {
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(
            const SnackBar(
              content: Text(
                'سرور پخش زنده برای این جلسه غیرفعال است.',
                style: TextStyle(fontFamily: 'Vazirmatn'),
              ),
              backgroundColor: AppColors.error,
            ),
          );
        }
        await _initFallbackCamera();
      }

      _startMetricsPolling();

      if (!mounted) return;
      setState(() => _loading = false);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(
            'خطا در ورود به جلسه پخش زنده: $e',
            style: const TextStyle(fontFamily: 'Vazirmatn'),
          ),
          backgroundColor: AppColors.error,
        ),
      );
      setState(() {
        _isFallbackMode = true;
        _loading = false;
      });
      _startMetricsPolling();
    }
  }

  Future<void> _initFallbackCamera() async {
    try {
      if (_cameraEnabled && _localVideoTrack == null) {
        if (!kIsWeb) {
          final res = await Permission.camera.request();
          if (!res.isGranted) return;
        }
        final track = await LocalVideoTrack.createCameraTrack(
          CameraCaptureOptions(cameraPosition: _cameraPosition),
        );
        _localVideoTrack = track;
      }
    } catch (e) {
      debugPrint('Local camera preview error: $e');
    }
  }

  void _startMetricsPolling() {
    _metricsTimer?.cancel();
    _metricsTimer = Timer.periodic(const Duration(seconds: 6), (_) async {
      final fresh = await VirtualSessionsApi.fetchSession(widget.sessionId);
      if (!mounted || fresh == null) return;
      setState(() {
        _session = fresh;
        if (_room == null || _isFallbackMode) {
          _viewerCount = fresh.liveParticipants;
        }
      });
      if (fresh.isEnded && mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          const SnackBar(
            content: Text(
              'جلسه توسط سرور پایان یافته است.',
              style: TextStyle(fontFamily: 'Vazirmatn'),
            ),
            backgroundColor: AppColors.primary,
          ),
        );
        Navigator.maybeOf(context)?.pop();
      }
    });
  }

  void _updateViewerCount() {
    if (_room != null && !_isFallbackMode) {
      final count = _room!.remoteParticipants.length;
      if (mounted) {
        setState(() => _viewerCount = count);
      }
    }
  }

  Future<void> _toggleMic() async {
    final next = !_micEnabled;
    setState(() => _micEnabled = next);
    try {
      if (_room != null) {
        if (next && !kIsWeb) {
          final res = await Permission.microphone.request();
          if (!res.isGranted) return;
        }
        await _room?.localParticipant?.setMicrophoneEnabled(next);
      }
    } catch (e) {
      debugPrint('Toggle mic error: $e');
    }
  }

  Future<void> _toggleCamera() async {
    final next = !_cameraEnabled;
    setState(() => _cameraEnabled = next);
    try {
      if (_room != null) {
        if (next && !kIsWeb) {
          final res = await Permission.camera.request();
          if (!res.isGranted) return;
        }
        await _room?.localParticipant?.setCameraEnabled(next);
        final track = _room?.localParticipant?.videoTrackPublications.firstOrNull?.track;
        if (track != null) {
          _localVideoTrack = track;
        } else if (!next) {
          _localVideoTrack = null;
        }
      } else {
        if (next) {
          if (!kIsWeb) {
            final res = await Permission.camera.request();
            if (!res.isGranted) return;
          }
          final track = await LocalVideoTrack.createCameraTrack(
            CameraCaptureOptions(cameraPosition: _cameraPosition),
          );
          _localVideoTrack = track;
        } else {
          await _localVideoTrack?.stop();
          _localVideoTrack = null;
        }
      }
    } catch (e) {
      debugPrint('Toggle camera error: $e');
    }
    if (mounted) setState(() {});
  }

  Future<void> _flipCamera() async {
    if (!_cameraEnabled) return;
    final next = _cameraPosition == CameraPosition.front
        ? CameraPosition.back
        : CameraPosition.front;
    setState(() => _cameraPosition = next);
    try {
      final track = _localVideoTrack ??
          _room?.localParticipant?.videoTrackPublications.firstOrNull?.track;
      if (track != null) {
        await track.setCameraPosition(next);
        if (mounted) setState(() {});
      }
    } catch (e) {
      debugPrint('Flip camera error: $e');
    }
  }

  Future<bool> _showExitConfirmationDialog() async {
    final choice = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: const Color(0xFF1C222B),
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.amber, size: 26),
              SizedBox(width: 8),
              Text(
                'خروج از پخش زنده',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          content: const Text(
            'آیا مایل به ترک اتاق پخش زنده هستید؟\n'
            'می‌توانید موقتاً خارج شوید (پخش ادامه می‌یابد) یا جلسه را به طور کامل خاتمه دهید.',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              color: Colors.white70,
              fontSize: 14,
              height: 1.6,
            ),
          ),
          actionsAlignment: MainAxisAlignment.spaceBetween,
          actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('cancel'),
              child: const Text(
                'ادامه پخش',
                style: TextStyle(fontFamily: 'Vazirmatn', color: Colors.white60),
              ),
            ),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white24),
              ),
              onPressed: () => Navigator.of(ctx).pop('leave'),
              child: const Text(
                'خروج موقت',
                style: TextStyle(fontFamily: 'Vazirmatn'),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () => Navigator.of(ctx).pop('end'),
              child: const Text(
                'پایان جلسه و خروج',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (!mounted) return false;

    if (choice == 'end') {
      setState(() => _loading = true);
      await VirtualSessionsApi.end(widget.sessionId);
      return true;
    } else if (choice == 'leave') {
      return true;
    }
    return false;
  }

  Future<void> _handleEndBroadcast() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          backgroundColor: const Color(0xFF1C222B),
          title: const Row(
            children: [
              Icon(Icons.stop_circle_rounded, color: AppColors.error, size: 26),
              SizedBox(width: 8),
              Text(
                'پایان جلسه مجازی',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          content: const Text(
            'آیا از خاتمه دادن به این جلسه مجازی اطمینان دارید؟ تمام بینندگان از جلسه خارج شده و وضعیت جلسه پایان‌یافته خواهد شد.',
            style: TextStyle(
              fontFamily: 'Vazirmatn',
              color: Colors.white70,
              fontSize: 14,
              height: 1.6,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text(
                'انصراف',
                style: TextStyle(fontFamily: 'Vazirmatn', color: Colors.white60),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text(
                'پایان جلسه',
                style: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    setState(() => _loading = true);
    try {
      await VirtualSessionsApi.end(widget.sessionId);
    } catch (e) {
      debugPrint('End session error: $e');
    }
    if (!mounted) return;
    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'جلسه با موفقیت به پایان رسید.',
          style: TextStyle(fontFamily: 'Vazirmatn'),
        ),
        backgroundColor: AppColors.primary,
      ),
    );
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = Navigator.of(context);
        final shouldLeave = await _showExitConfirmationDialog();
        if (shouldLeave && mounted) {
          nav.pop();
        }
      },
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: Colors.black,
          body: SafeArea(
            child: _loading
                ? const Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: AppColors.primary),
                        SizedBox(height: 16),
                        Text(
                          'در حال اتصال به اتاق پخش زنده...',
                          style: TextStyle(
                            color: Colors.white70,
                            fontFamily: 'Vazirmatn',
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  )
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: AppColors.error,
                                size: 52,
                              ),
                              const SizedBox(height: 14),
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontFamily: 'Vazirmatn',
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 20),
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                ),
                                onPressed: _initBroadcast,
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text(
                                  'تلاش مجدد',
                                  style: TextStyle(fontFamily: 'Vazirmatn'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : Stack(
                        children: [
                          // ۱. نمایش تصویر دوربین یا پس‌زمینه خاموش بودن دوربین
                          Positioned.fill(
                            child: _localVideoTrack != null && _cameraEnabled
                                ? VideoTrackRenderer(
                                    _localVideoTrack!,
                                    fit: VideoViewFit.cover,
                                    mirrorMode: _cameraPosition == CameraPosition.front
                                        ? VideoViewMirrorMode.mirror
                                        : VideoViewMirrorMode.off,
                                  )
                                : Container(
                                    color: const Color(0xFF0F141C),
                                    child: Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Container(
                                            width: 104,
                                            height: 104,
                                            decoration: BoxDecoration(
                                              color: AppColors.primary
                                                  .withValues(alpha: 0.15),
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: AppColors.primary,
                                                width: 2,
                                              ),
                                            ),
                                            child: const Icon(
                                              Icons.videocam_off_rounded,
                                              color: Colors.white70,
                                              size: 50,
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          const Text(
                                            'دوربین خاموش است',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontFamily: 'Vazirmatn',
                                              fontSize: 16,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            _micEnabled
                                                ? 'میکروفون فعال است و صدای شما پخش می‌شود'
                                                : 'میکروفون نیز قطع است',
                                            style: TextStyle(
                                              color: Colors.white
                                                  .withValues(alpha: 0.6),
                                              fontFamily: 'Vazirmatn',
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                          ),

                          // ۲. نوار بالایی: دکمه خروج، نشانگر پخش زنده، بینندگان، عنوان جلسه
                          Positioned(
                            top: 16,
                            right: 16,
                            left: 16,
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    // دکمه خروج با تایید
                                    CircleAvatar(
                                      backgroundColor: Colors.black54,
                                      child: IconButton(
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          color: Colors.white,
                                        ),
                                        tooltip: 'خروج از جلسه',
                                        onPressed: () async {
                                          final nav = Navigator.of(context);
                                          final leave =
                                              await _showExitConfirmationDialog();
                                          if (leave && mounted) {
                                            nav.pop();
                                          }
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 10),

                                    // نشانگر در حال پخش با انیمیشن نبض قرمز
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black54,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        border: Border.all(
                                          color: Colors.redAccent
                                              .withValues(alpha: 0.6),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          AnimatedBuilder(
                                            animation: _pulseAnimation,
                                            builder: (context, child) =>
                                                Container(
                                              width: 8,
                                              height: 8,
                                              decoration: BoxDecoration(
                                                color: Colors.redAccent
                                                    .withValues(
                                                  alpha: _pulseAnimation.value,
                                                ),
                                                shape: BoxShape.circle,
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.redAccent
                                                        .withValues(
                                                      alpha:
                                                          _pulseAnimation.value *
                                                              0.8,
                                                    ),
                                                    blurRadius: 6,
                                                    spreadRadius: 2,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          const Text(
                                            'پخش زنده',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontFamily: 'Vazirmatn',
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),

                                    // تعداد بینندگان
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black54,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        border: Border.all(
                                          color: Colors.white12,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.visibility_rounded,
                                            color: Colors.white70,
                                            size: 14,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${toPersianNumber(_viewerCount)} نفر',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontFamily: 'Vazirmatn',
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    const Spacer(),

                                    // خاموش / روشن کردن دوربین
                                    _buildCircleControl(
                                      icon: _cameraEnabled
                                          ? Icons.videocam_rounded
                                          : Icons.videocam_off_rounded,
                                      isActive: _cameraEnabled,
                                      tooltip: _cameraEnabled
                                          ? 'خاموش کردن دوربین'
                                          : 'روشن کردن دوربین',
                                      onTap: _toggleCamera,
                                    ),
                                    if (_cameraEnabled) ...[
                                      const SizedBox(width: 8),
                                      _buildCircleControl(
                                        icon: Icons.flip_camera_ios_rounded,
                                        isActive: true,
                                        tooltip: 'تغییر دوربین جلو و عقب',
                                        onTap: _flipCamera,
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black54,
                                      borderRadius:
                                          BorderRadius.circular(999),
                                      border: Border.all(
                                        color: Colors.white12,
                                      ),
                                    ),
                                    child: Text(
                                      _session?.title ?? widget.sessionTitle,
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontFamily: 'Vazirmatn',
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),

                                // برچسب اطلاع‌رسانی حالت محلی / بدون SFU
                                if (_isFallbackMode) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.amber.shade900
                                          .withValues(alpha: 0.85),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: Colors.amber.shade300
                                            .withValues(alpha: 0.4),
                                      ),
                                    ),
                                    child: const Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.wifi_off_rounded,
                                          color: Colors.white,
                                          size: 14,
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          'سرور مدیا SFU در دسترس نیست — جلسه در حالت شبیه‌سازی زنده فعال است.',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 11,
                                            fontFamily: 'Vazirmatn',
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),

                          // ۲.۵. نوتیف غیب‌شونده گفتگو و پرسش‌وپاسخ زنده
                          if (_liveOverlayText != null)
                            Positioned(
                              bottom: 98,
                              left: 20,
                              right: 20,
                              child: GestureDetector(
                                onTap: () => RepChatAndQaSheet.show(
                                  context,
                                  widget.sessionId,
                                  initialTab: _liveOverlayIsQa ? 1 : 0,
                                ),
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
                                            ? Icons.help_outline_rounded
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
                          ),

                          // ۳. نوار ابزار پایین: میکروفون، گفتگو و پرسش‌های زنده، پایان جلسه
                          Positioned(
                            bottom: 24,
                            left: 12,
                            right: 12,
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.8),
                                  borderRadius: BorderRadius.circular(32),
                                  border: Border.all(color: Colors.white12),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black54,
                                      blurRadius: 18,
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // قطع / وصل میکروفون
                                    _buildCircleControl(
                                      icon: _micEnabled
                                          ? Icons.mic_rounded
                                          : Icons.mic_off_rounded,
                                      isActive: _micEnabled,
                                      tooltip: _micEnabled
                                          ? 'قطع میکروفون'
                                          : 'وصل میکروفون',
                                      onTap: _toggleMic,
                                    ),
                                    const SizedBox(width: 10),

                                    // دکمه یکپارچه گفتگوی زنده و پرسش‌های شهروندان
                                    _buildCircleControl(
                                      icon: Icons.forum_outlined,
                                      isActive: true,
                                      tooltip: 'گفتگوی زنده و پرسش‌های شهروندان',
                                      onTap: () => RepChatAndQaSheet.show(
                                        context,
                                        widget.sessionId,
                                      ),
                                    ),
                                    const SizedBox(width: 12),

                                    // دکمه قرمز پایان جلسه
                                    FilledButton.icon(
                                      onPressed: _handleEndBroadcast,
                                      style: FilledButton.styleFrom(
                                        backgroundColor: AppColors.error,
                                        foregroundColor: Colors.white,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(24),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.call_end_rounded,
                                        size: 20,
                                      ),
                                      label: const Text(
                                        'پایان جلسه',
                                        style: TextStyle(
                                          fontFamily: 'Vazirmatn',
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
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

  Widget _buildCircleControl({
    required IconData icon,
    required bool isActive,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: isActive
                ? Colors.white.withValues(alpha: 0.16)
                : AppColors.error.withValues(alpha: 0.85),
            shape: BoxShape.circle,
            border: Border.all(
              color: isActive ? Colors.white24 : Colors.transparent,
            ),
          ),
          child: Icon(
            icon,
            color: Colors.white,
            size: 24,
          ),
        ),
      ),
    );
  }
}

/// پنل یکپارچه گفتگوی زنده متنی و پرسش‌های شهروندان در پخش زنده.
class RepChatAndQaSheet extends StatelessWidget {
  const RepChatAndQaSheet({
    required this.sessionId,
    this.initialTab = 0,
    super.key,
  });

  final int sessionId;
  final int initialTab;

  static Future<void> show(
    BuildContext context,
    int sessionId, {
    int initialTab = 0,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RepChatAndQaSheet(
        sessionId: sessionId,
        initialTab: initialTab,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: DefaultTabController(
          length: 2,
          initialIndex: initialTab,
          child: Column(
            children: [
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 12, bottom: 8),
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const TabBar(
                labelColor: AppColors.primaryDark,
                unselectedLabelColor: AppColors.textMuted,
                indicatorColor: AppColors.primary,
                labelStyle: TextStyle(
                  fontFamily: 'Vazirmatn',
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
                tabs: [
                  Tab(
                    icon: Icon(Icons.chat_bubble_outline_rounded, size: 18),
                    text: 'گفتگوی زنده',
                  ),
                  Tab(
                    icon: Icon(Icons.help_outline_rounded, size: 18),
                    text: 'پرسش‌های شهروندان',
                  ),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    RepChatSheet(sessionId: sessionId, embedded: true),
                    RepQaSheet(sessionId: sessionId, embedded: true),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
