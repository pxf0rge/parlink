import 'dart:async';

import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:parlink_web/core/api.dart';
import 'package:parlink_web/core/theme.dart';
import 'package:parlink_web/core/utils.dart';
import 'package:parlink_web/features/virtual_session/citizen_chat_sheet.dart';
import 'package:parlink_web/features/virtual_session/citizen_qa_sheet.dart';
import 'package:parlink_web/features/virtual_session/virtual_session_models.dart';
import 'package:parlink_web/features/virtual_session/virtual_sessions_repository.dart';

/// اتاق پخش زنده یک‌به‌چند برای شهروند در نسخه وب (مشترک LiveKit).
class CitizenLiveSessionPage extends StatefulWidget {
  const CitizenLiveSessionPage({required this.sessionId, super.key});

  final int sessionId;

  @override
  State<CitizenLiveSessionPage> createState() => _CitizenLiveSessionPageState();
}

class _CitizenLiveSessionPageState extends State<CitizenLiveSessionPage> {
  final _repository = VirtualSessionsRepository();

  Room? _room;
  EventsListener<RoomEvent>? _listener;
  VideoTrack? _remoteVideoTrack;

  bool _loading = true;
  String? _error;
  bool _isFull = false;
  VirtualSessionItem? _session;
  int _viewerCount = 0;
  bool _audioMuted = false;
  Timer? _statusPollingTimer;

  @override
  void initState() {
    super.initState();
    _connectLiveRoom();
  }

  @override
  void dispose() {
    _statusPollingTimer?.cancel();
    _cleanUp();
    _repository.leave(widget.sessionId);
    super.dispose();
  }

  Future<void> _cleanUp() async {
    try {
      await _room?.disconnect();
      await _room?.dispose();
    } catch (_) {}
  }

  Future<void> _connectLiveRoom() async {
    setState(() {
      _loading = true;
      _error = null;
      _isFull = false;
    });

    try {
      final joinData = await _repository.join(widget.sessionId);
      final sessionRaw = joinData['session'] as Map<String, dynamic>? ?? const {};
      final session = VirtualSessionItem.fromJson(sessionRaw);
      final media = joinData['media'] as Map<String, dynamic>? ?? const {};

      _session = session;
      _viewerCount = session.liveParticipants;

      final mode = media['mode']?.toString() ?? 'none';
      if (mode == 'livekit') {
        final url = media['url']?.toString() ?? '';
        final token = media['token']?.toString() ?? '';

        if (url.isNotEmpty && token.isNotEmpty) {
          final room = Room();
          _room = room;
          _listener = room.createListener();

          _listener?.on<TrackSubscribedEvent>((event) {
            if (event.track is VideoTrack) {
              setState(() => _remoteVideoTrack = event.track as VideoTrack);
            }
          });

          _listener?.on<TrackUnsubscribedEvent>((event) {
            if (event.track is VideoTrack) {
              setState(() => _remoteVideoTrack = null);
            }
          });

          await room.connect(url, token);

          for (final p in room.remoteParticipants.values) {
            for (final pub in p.videoTrackPublications) {
              if (pub.track != null) {
                _remoteVideoTrack = pub.track;
                break;
              }
            }
          }
        }
      }

      _startStatusPolling();

      if (!mounted) return;
      setState(() => _loading = false);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'SESSION_FULL') {
        setState(() {
          _isFull = true;
          _loading = false;
        });
      } else {
        setState(() {
          _error = e.message;
          _loading = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
      });
    }
  }

  void _startStatusPolling() {
    _statusPollingTimer?.cancel();
    _statusPollingTimer = Timer.periodic(const Duration(seconds: 6), (_) async {
      try {
        final fresh = await _repository.fetchSession(widget.sessionId);
        if (!mounted) return;
        setState(() {
          _session = fresh;
          _viewerCount = fresh.liveParticipants;
        });

        if (fresh.isEnded) {
          _statusPollingTimer?.cancel();
          _showEndedModal('جلسه توسط نماینده به پایان رسید.');
        }
      } catch (_) {}
    });
  }

  void _showEndedModal(String message) {
    if (!mounted) return;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('پایان جلسه'),
        content: Text(message),
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: const Text('بازگشت به برنامه'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleLeave() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('خروج از جلسه'),
        content: const Text('آیا مایلید از پخش زنده این جلسه خارج شوید؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('انصراف'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('خروج'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isFull) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.people_alt_rounded,
                    color: AppColors.accent, size: 64),
                const SizedBox(height: 16),
                const Text(
                  'ظرفیت جلسه تکمیل شده است',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                const Text(
                  'تعداد شرکت‌کنندگان این جلسه به سقف مجاز رسیده است.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('بازگشت'),
                ),
              ],
            ),
          ),
        ),
      );
    }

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
                      'در حال اتصال به جلسه زنده...',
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
                            onPressed: _connectLiveRoom,
                            child: const Text('تلاش مجدد'),
                          ),
                        ],
                      ),
                    ),
                  )
                : Stack(
                    children: [
                      // Video Stage
                      Positioned.fill(
                        child: _remoteVideoTrack != null
                            ? VideoTrackRenderer(
                                _remoteVideoTrack!,
                                fit: VideoViewFit.contain,
                              )
                            : Container(
                                color: const Color(0xFF111827),
                                child: Center(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      CircleAvatar(
                                        radius: 46,
                                        backgroundColor: AppColors.primary
                                            .withValues(alpha: 0.15),
                                        backgroundImage: _session?.repAvatar !=
                                                    null &&
                                                _session!.repAvatar!.isNotEmpty
                                            ? NetworkImage(_session!.repAvatar!)
                                            : null,
                                        child: _session?.repAvatar == null ||
                                                _session!.repAvatar!.isEmpty
                                            ? Text(
                                                _session?.repName.isNotEmpty ==
                                                        true
                                                    ? _session!
                                                        .repName.characters.first
                                                    : 'ن',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 28,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              )
                                            : null,
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        _session?.repName ?? 'نماینده مجلس',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 17,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        _session?.electoralDistrict != null
                                            ? 'نماینده مردم ${_session!.electoralDistrict!}'
                                            : 'پخش زنده گفتگو',
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                      ),

                      // Top Navigation & Stats Bar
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
                                onPressed: _handleLeave,
                              ),
                            ),
                            const SizedBox(width: 10),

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

                            const Spacer(),

                            CircleAvatar(
                              backgroundColor: Colors.black54,
                              child: IconButton(
                                icon: Icon(
                                  _audioMuted
                                      ? Icons.volume_off_rounded
                                      : Icons.volume_up_rounded,
                                  color: Colors.white,
                                ),
                                onPressed: () {
                                  setState(() => _audioMuted = !_audioMuted);
                                },
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Bottom Info Bar
                      Positioned(
                        bottom: 20,
                        left: 16,
                        right: 16,
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 600),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.65),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.white12),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.chat_bubble_outline_rounded,
                                      color: Colors.white70, size: 20),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      _session?.title ?? 'جلسه مجازی',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  FilledButton.icon(
                                    onPressed: () => CitizenChatSheet.show(context, widget.sessionId),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: Colors.white24,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    ),
                                    icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                                    label: const Text('گفتگو', style: TextStyle(fontSize: 12.5)),
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton.icon(
                                    onPressed: () => CitizenQaSheet.show(context, widget.sessionId),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.primary,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    ),
                                    icon: const Icon(Icons.help_outline_rounded, size: 16),
                                    label: const Text('پرسش و پاسخ', style: TextStyle(fontSize: 12.5)),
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
