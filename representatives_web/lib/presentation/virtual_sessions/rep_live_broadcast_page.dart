import 'dart:async';

import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:parlink_representatives_web/core/api/virtual_sessions_api.dart';
import 'package:parlink_representatives_web/core/theme/app_colors.dart';
import 'package:parlink_representatives_web/core/utils/persian_digits.dart';
import 'package:parlink_representatives_web/core/widgets/common.dart';
import 'package:parlink_representatives_web/presentation/virtual_sessions/rep_chat_sheet.dart';
import 'package:parlink_representatives_web/presentation/virtual_sessions/rep_qa_sheet.dart';

/// صفحه پخش زنده جلسه مجازی برای نماینده در وب (ناشر LiveKit).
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

class _RepLiveBroadcastPageState extends State<RepLiveBroadcastPage> {
  Room? _room;
  EventsListener<RoomEvent>? _listener;
  LocalVideoTrack? _localVideoTrack;

  bool _loading = true;
  String? _error;
  int _viewerCount = 0;
  bool _micEnabled = true;
  bool _cameraEnabled = true;
  CameraPosition _cameraPosition = CameraPosition.front;
  Timer? _metricsTimer;

  @override
  void initState() {
    super.initState();
    _initBroadcast();
  }

  @override
  void dispose() {
    _metricsTimer?.cancel();
    _cleanUpLiveKit();
    VirtualSessionsApi.leave(widget.sessionId);
    super.dispose();
  }

  Future<void> _cleanUpLiveKit() async {
    try {
      await _localVideoTrack?.stop();
      await _room?.disconnect();
      await _room?.dispose();
    } catch (_) {}
  }

  Future<void> _initBroadcast() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final joinData = await VirtualSessionsApi.join(widget.sessionId);
      if (joinData == null) {
        if (!mounted) return;
        setState(() {
          _error = 'امکان برقراری ارتباط با سرور وجود ندارد.';
          _loading = false;
        });
        return;
      }

      final media = joinData['media'] as Map<String, dynamic>? ?? const {};
      final sessionRaw = joinData['session'] as Map<String, dynamic>? ?? const {};
      _viewerCount = (sessionRaw['liveParticipants'] as num?)?.toInt() ?? 0;

      final mode = media['mode']?.toString() ?? 'none';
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

            await room.connect(url, token);

            if (_cameraEnabled) {
              final track = await LocalVideoTrack.createCameraTrack(
                CameraCaptureOptions(cameraPosition: _cameraPosition),
              );
              _localVideoTrack = track;
              await room.localParticipant?.publishVideoTrack(track);
            }

            if (_micEnabled) {
              await room.localParticipant?.setMicrophoneEnabled(true);
            }
          } catch (e) {
            _error = 'خطا در اتصال به سرور پخش زنده (SFU).';
            if (mounted) {
              showToast(context, 'خطا در برقراری ارتباط با سرور پخش زنده: $e');
            }
          }
        } else {
          _error = 'اطلاعات اتصال سرور پخش زنده ناقص است.';
          if (mounted) {
            showToast(context, _error!);
          }
        }
      } else {
        _error = 'سرور پخش زنده برای این جلسه غیرفعال است.';
        if (mounted) {
          showToast(context, _error!);
        }
      }

      _startMetricsPolling();

      if (!mounted) return;
      setState(() => _loading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'خطا در بارگذاری جلسه پخش زنده: $e';
        _loading = false;
      });
      if (mounted) {
        showToast(context, _error!);
      }
    }
  }

  void _startMetricsPolling() {
    _metricsTimer?.cancel();
    _metricsTimer = Timer.periodic(const Duration(seconds: 8), (_) async {
      final fresh = await VirtualSessionsApi.fetchSession(widget.sessionId);
      if (fresh != null && mounted) {
        setState(() => _viewerCount = fresh.liveParticipants);
      }
    });
  }

  void _updateViewerCount() {
    final count = _room?.remoteParticipants.length ?? 0;
    if (mounted) {
      setState(() => _viewerCount = count);
    }
  }

  Future<void> _toggleMic() async {
    final next = !_micEnabled;
    setState(() => _micEnabled = next);
    try {
      await _room?.localParticipant?.setMicrophoneEnabled(next);
    } catch (_) {}
  }

  Future<void> _toggleCamera() async {
    final next = !_cameraEnabled;
    setState(() => _cameraEnabled = next);
    try {
      if (next) {
        final track = await LocalVideoTrack.createCameraTrack(
          CameraCaptureOptions(cameraPosition: _cameraPosition),
        );
        _localVideoTrack = track;
        await _room?.localParticipant?.publishVideoTrack(track);
      } else {
        await _localVideoTrack?.stop();
        _localVideoTrack = null;
      }
    } catch (_) {}
  }

  Future<void> _flipCamera() async {
    if (!_cameraEnabled) return;
    final next = _cameraPosition == CameraPosition.front
        ? CameraPosition.back
        : CameraPosition.front;
    setState(() => _cameraPosition = next);
    try {
      if (_localVideoTrack != null) {
        await _localVideoTrack?.setCameraPosition(next);
      }
    } catch (_) {}
  }

  Future<void> _handleEndBroadcast() async {
    final confirmed = await confirmDialog(
      context,
      title: 'پایان پخش زنده',
      message: 'آیا از خاتمه دادن به این جلسه مجازی اطمینان دارید؟ تمام بینندگان از جلسه خارج خواهند شد.',
      confirmLabel: 'پایان جلسه',
    );
    if (!confirmed || !mounted) return;

    await VirtualSessionsApi.end(widget.sessionId);
    if (!mounted) return;
    showToast(context, 'جلسه با موفقیت به پایان رسید.');
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      'در حال اتصال به اتاق پخش زنده...',
                      style: TextStyle(color: Colors.white70),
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
                          const Icon(Icons.error_outline_rounded,
                              color: Colors.redAccent, size: 48),
                          const SizedBox(height: 12),
                          Text(
                            _error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white),
                          ),
                          const SizedBox(height: 16),
                          FilledButton(
                            onPressed: _initBroadcast,
                            child: const Text('تلاش مجدد'),
                          ),
                        ],
                      ),
                    ),
                  )
                : Stack(
                    children: [
                      // Video Stage / Preview
                      Positioned.fill(
                        child: _localVideoTrack != null && _cameraEnabled
                            ? VideoTrackRenderer(
                                _localVideoTrack!,
                                fit: VideoViewFit.cover,
                              )
                            : Container(
                                color: const Color(0xFF161B22),
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 100,
                                        height: 100,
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
                                          size: 48,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      const Text(
                                        'دوربین خاموش است',
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                      ),

                      // Top Controls Overlay
                      Positioned(
                        top: 16,
                        left: 16,
                        right: 16,
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: Colors.black54,
                              child: IconButton(
                                icon: const Icon(Icons.close_rounded,
                                    color: Colors.white),
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                            ),
                            const SizedBox(width: 12),

                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.redAccent,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.circle,
                                      color: Colors.white, size: 8),
                                  SizedBox(width: 5),
                                  Text(
                                    'پخش زنده',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),

                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.black54,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.visibility_rounded,
                                      color: Colors.white70, size: 14),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${toPersianNumber(_viewerCount)} نفر',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Bottom Broadcast Toolbar
                      Positioned(
                        bottom: 24,
                        left: 20,
                        right: 20,
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 500),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 12),
                              decoration: BoxDecoration(
                                color: Colors.black87,
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: Colors.white12),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  IconButton.filledTonal(
                                    onPressed: _toggleMic,
                                    style: IconButton.styleFrom(
                                      backgroundColor: _micEnabled
                                          ? Colors.white24
                                          : Colors.redAccent,
                                      foregroundColor: Colors.white,
                                    ),
                                    icon: Icon(_micEnabled
                                        ? Icons.mic_rounded
                                        : Icons.mic_off_rounded),
                                  ),
                                  IconButton.filledTonal(
                                    onPressed: _toggleCamera,
                                    style: IconButton.styleFrom(
                                      backgroundColor: _cameraEnabled
                                          ? Colors.white24
                                          : Colors.redAccent,
                                      foregroundColor: Colors.white,
                                    ),
                                    icon: Icon(_cameraEnabled
                                        ? Icons.videocam_rounded
                                        : Icons.videocam_off_rounded),
                                    tooltip: 'دوربین',
                                  ),
                                  IconButton.filledTonal(
                                    onPressed: _cameraEnabled ? _flipCamera : null,
                                    style: IconButton.styleFrom(
                                      backgroundColor: Colors.white24,
                                      foregroundColor: Colors.white,
                                    ),
                                    icon: const Icon(Icons.flip_camera_ios_rounded),
                                    tooltip: 'چرخش دوربین',
                                  ),
                                  IconButton.filledTonal(
                                    onPressed: () => RepChatSheet.show(context, widget.sessionId),
                                    style: IconButton.styleFrom(
                                      backgroundColor: Colors.white24,
                                      foregroundColor: Colors.white,
                                    ),
                                    icon: const Icon(Icons.chat_bubble_outline_rounded),
                                    tooltip: 'گفتگوی زنده متنی',
                                  ),
                                  IconButton.filledTonal(
                                    onPressed: () => RepQaSheet.show(context, widget.sessionId),
                                    style: IconButton.styleFrom(
                                      backgroundColor: Colors.white24,
                                      foregroundColor: Colors.white,
                                    ),
                                    icon: const Icon(Icons.help_outline_rounded),
                                    tooltip: 'پرسش و پاسخ (Q&A)',
                                  ),
                                  FilledButton.icon(
                                    onPressed: _handleEndBroadcast,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: Colors.redAccent,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 12),
                                    ),
                                    icon: const Icon(Icons.stop_circle_rounded,
                                        size: 18),
                                    label: const Text('پایان جلسه'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
