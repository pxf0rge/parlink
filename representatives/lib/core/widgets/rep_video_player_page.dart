import 'package:flutter/material.dart';
import 'package:parlink_representatives/core/theme/app_colors.dart';
import 'package:video_player/video_player.dart';

/// پخش‌کننده تمام‌صفحه ویدیوی مطلب در صفحه عمومی نماینده.
class RepVideoPlayerPage extends StatefulWidget {
  const RepVideoPlayerPage({
    required this.videoUrl,
    this.title,
    this.caption,
    super.key,
  });

  final String videoUrl;
  final String? title;
  final String? caption;

  @override
  State<RepVideoPlayerPage> createState() => _RepVideoPlayerPageState();
}

class _RepVideoPlayerPageState extends State<RepVideoPlayerPage> {
  late final VideoPlayerController _controller;
  bool _ready = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl))
      ..initialize().then((_) {
        if (!mounted) return;
        setState(() => _ready = true);
        _controller.play();
      }).catchError((Object e) {
        if (!mounted) return;
        setState(() => _error = 'پخش ویدیو ممکن نشد.');
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final caption = (widget.caption ?? '').trim();
    final title = (widget.title ?? '').trim();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          title: Text(title.isNotEmpty ? title : 'ویدیو'),
        ),
        body: Column(
          children: [
            Expanded(
              child: Center(
                child: _error != null
                    ? Text(_error!, style: const TextStyle(color: Colors.white70))
                    : !_ready
                        ? const CircularProgressIndicator(color: Colors.white)
                        : AspectRatio(
                            aspectRatio: _controller.value.aspectRatio == 0
                                ? 16 / 9
                                : _controller.value.aspectRatio,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                VideoPlayer(_controller),
                                Positioned.fill(
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      onTap: () {
                                        setState(() {
                                          if (_controller.value.isPlaying) {
                                            _controller.pause();
                                          } else {
                                            _controller.play();
                                          }
                                        });
                                      },
                                      child: AnimatedOpacity(
                                        opacity:
                                            _controller.value.isPlaying ? 0 : 1,
                                        duration:
                                            const Duration(milliseconds: 200),
                                        child: const Icon(
                                          Icons.play_circle_fill,
                                          size: 64,
                                          color: Colors.white70,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
              ),
            ),
            if (_ready)
              VideoProgressIndicator(
                _controller,
                allowScrubbing: true,
                colors: const VideoProgressColors(
                  playedColor: AppColors.primary,
                  bufferedColor: Colors.white24,
                  backgroundColor: Colors.white12,
                ),
              ),
            if (caption.isNotEmpty)
              Container(
                width: double.infinity,
                color: const Color(0xFF111111),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                child: Text(
                  caption,
                  style: const TextStyle(color: Colors.white70, height: 1.5),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
