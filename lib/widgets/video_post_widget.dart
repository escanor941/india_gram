import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';
import 'dart:io' show Platform;
import '../core/theme/indiagram_theme.dart';

/// 🎬 VIDEO POST WIDGET - For Feed and Profile Posts
/// ✅ Proper architecture with controller initialization in initState()
class VideoPostWidget extends StatefulWidget {
  final String videoUrl;
  final bool autoPlay;
  final bool loop;

  const VideoPostWidget({
    super.key,
    required this.videoUrl,
    this.autoPlay = false,
    this.loop = true,
  });

  @override
  State<VideoPostWidget> createState() => _VideoPostWidgetState();
}

class _VideoPostWidgetState extends State<VideoPostWidget> {
  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _isPlaying = false;

  @override
  void initState() {
    super.initState();
    // ✅ Initialize video on ANDROID/iOS ONLY (not on web or desktop)
    bool isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    if (isMobile) {
      _initializeController();
    }
  }

  /// ✅ INITIALIZE CONTROLLER IN initState (NOT IN build)
  void _initializeController() {
    _controller = VideoPlayerController.networkUrl(
      Uri.parse(widget.videoUrl),
    )..initialize().then((_) {
        if (!mounted) return;
        setState(() {
          _initialized = true;
        });

        // Set looping and auto-play options
        _controller?.setLooping(widget.loop);

        if (widget.autoPlay) {
          _controller?.play();
          _isPlaying = true;
        }
      }).catchError((e) {
        debugPrint('❌ Video initialization error: $e');
        if (mounted) {
          setState(() {
            _initialized = false;
          });
        }
      });
  }

  @override
  void dispose() {
    // Only dispose if controller was initialized
    _controller?.dispose();
    super.dispose();
  }

  /// 🎬 TOGGLE PLAY/PAUSE ON TAP
  void _togglePlayPause() {
    if (_controller == null) return; // Safety check
    setState(() {
      _isPlaying ? _controller!.pause() : _controller!.play();
      _isPlaying = !_isPlaying;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Check if on mobile platform
    bool isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    
    // 🖥️ Desktop/Web: Show placeholder
    if (!isMobile) {
      return AspectRatio(
        aspectRatio: 1,
        child: Container(
          color: IndiagramTheme.overlayBlack26,
          child: const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.play_circle_fill, color: IndiagramTheme.overlayWhite54, size: 48),
                SizedBox(height: 8),
                Text('Video unavailable\non this platform', 
                  textAlign: TextAlign.center,
                  style: TextStyle(color: IndiagramTheme.overlayWhite54, fontSize: 12)),
              ],
            ),
          ),
        ),
      );
    }
    
    // ⏳ LOADING STATE
    if (!_initialized) {
      return AspectRatio(
        aspectRatio: 1,
        child: Container(
          color: IndiagramTheme.neutralBlack,
          child: const Center(
            child: CircularProgressIndicator(),
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: _togglePlayPause,
      child: AspectRatio(
        aspectRatio: _controller?.value.aspectRatio ?? 1,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_controller != null) VideoPlayer(_controller!),

            // ▶️ PLAY/PAUSE OVERLAY (optional)
            if (!_isPlaying)
              Center(
                child: Container(
                  decoration: BoxDecoration(
                    color: IndiagramTheme.neutralBlack.withOpacity(0.3),
                    shape: BoxShape.circle,
                  ),
                  padding: const EdgeInsets.all(12),
                  child: const Icon(
                    Icons.play_arrow,
                    color: IndiagramTheme.textMain,
                    size: 36,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
