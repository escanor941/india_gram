import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';
import '../models/story.dart';
import '../core/widgets/app_image.dart';
import '../core/theme/indiagram_theme.dart';

/// 🎬 Upgraded Story Viewer
/// Features:
/// - Tap left/right to navigate
/// - Long press to pause
/// - Swipe down to close
/// - Auto-advance (5 sec for images, video duration for videos)
/// - Marks stories as viewed
/// - Smooth page transitions
class StoryViewer extends StatefulWidget {
  final List<Story> stories;
  final int initialIndex;

  const StoryViewer({
    super.key,
    required this.stories,
    this.initialIndex = 0,
  });

  @override
  State<StoryViewer> createState() => _StoryViewerState();
}

class _StoryViewerState extends State<StoryViewer> {
  late PageController _pageController;
  int index = 0;

  Timer? timer;
  Duration storyDuration = const Duration(seconds: 5);
  VideoPlayerController? _videoController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: widget.initialIndex);
    index = widget.initialIndex;
    _startTimer();
    _markViewed();
    debugPrint('🎬 Story viewer opened with ${widget.stories.length} stories');
  }

  /// Mark current story as viewed
  void _markViewed() async {
    try {
      final story = widget.stories[index];
      final currentUser = Supabase.instance.client.auth.currentUser;

      if (currentUser == null) return;

      await Supabase.instance.client.from('story_views').upsert({
        'story_id': story.id,
        'viewer_id': currentUser.id,
        'viewed_at': DateTime.now().toIso8601String(),
      });

      debugPrint('✅ Story ${story.id} marked as viewed');
    } catch (e) {
      debugPrint('⚠️ Error marking story as viewed: $e');
    }
  }

  /// Start auto-advance timer
  void _startTimer() {
    timer?.cancel();

    final story = widget.stories[index];
    final isVideo = story.mediaType == 'video';

    if (isVideo && _videoController != null && _videoController!.value.isInitialized) {
      // For videos, use video duration
      final duration = _videoController!.value.duration;
      timer = Timer(duration, _next);
      debugPrint('⏱️ Video timer set: ${duration.inSeconds}s');
    } else {
      // For images, use fixed duration
      timer = Timer(storyDuration, _next);
      debugPrint('⏱️ Image timer set: 5s');
    }
  }

  /// Go to next story
  void _next() {
    if (index < widget.stories.length - 1) {
      debugPrint('➡️ Moving to next story');
      _pageController.nextPage(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    } else {
      debugPrint('🔚 Last story, closing viewer');
      Navigator.pop(context);
    }
  }

  /// Go to previous story
  void _prev() {
    if (index > 0) {
      debugPrint('⬅️ Moving to previous story');
      _pageController.previousPage(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  void _pause() {
    debugPrint('⏸️ Paused');
    timer?.cancel();
    _videoController?.pause();
  }

  void _resume() {
    debugPrint('▶️ Resumed');
    _startTimer();
    _videoController?.play();
  }

  bool _isVideo(String mediaType) => mediaType == 'video';

  @override
  void dispose() {
    timer?.cancel();
    _videoController?.dispose();
    _pageController.dispose();
    debugPrint('🔴 Story viewer closed');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: IndiagramTheme.background,
      body: GestureDetector(
        // Long press to pause
        onLongPressStart: (_) => _pause(),
        onLongPressEnd: (_) => _resume(),

        // Tap to navigate
        onTapUp: (details) {
          final width = MediaQuery.of(context).size.width;
          if (details.localPosition.dx < width / 2) {
            _prev();
          } else {
            _next();
          }
        },

        // Swipe down to close
        onVerticalDragEnd: (details) {
          if (details.primaryVelocity! > 0) {
            Navigator.pop(context);
          }
        },

        child: Stack(
          children: [
            // 📖 PAGE VIEW
            PageView.builder(
              controller: _pageController,
              itemCount: widget.stories.length,
              onPageChanged: (i) {
                setState(() {
                  index = i;
                });
                _markViewed();
                _startTimer();
              },
              itemBuilder: (_, i) {
                final story = widget.stories[i];

                if (_isVideo(story.mediaType)) {
                  return _StoryVideoPlayer(
                    url: story.mediaUrl,
                    onControllerReady: (controller) {
                      _videoController = controller;
                      if (i == index) {
                        _startTimer();
                      }
                    },
                  );
                }

                return SizedBox.expand(
                  child: AppImage(
                    url: story.mediaUrl,
                    fit: BoxFit.cover,
                    memCacheHeight: 1200, // Full-screen story optimization
                    errorWidget: const Center(
                      child: Icon(Icons.broken_image, color: IndiagramTheme.textMain),
                    ),
                  ),
                );
              },
            ),

            // ⏳ PROGRESS BARS
            Positioned(
              top: 50,
              left: 8,
              right: 8,
              child: Row(
                children: List.generate(
                  widget.stories.length,
                  (i) => Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      height: 3,
                      decoration: BoxDecoration(
                        color: i < index
                            ? IndiagramTheme.textMain
                            : (i == index
                                ? IndiagramTheme.textMain
                                : IndiagramTheme.textSoft.withOpacity(.35)),
                        borderRadius: BorderRadius.circular(1.5),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // ❌ CLOSE BUTTON
            Positioned(
              top: 40,
              right: 12,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: const BoxDecoration(
                    color: IndiagramTheme.overlayBlack54,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close,
                    color: IndiagramTheme.textMain,
                    size: 24,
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

/// 🎥 Story Video Player Widget
class _StoryVideoPlayer extends StatefulWidget {
  final String url;
  final Function(VideoPlayerController) onControllerReady;

  const _StoryVideoPlayer({
    required this.url,
    required this.onControllerReady,
  });

  @override
  State<_StoryVideoPlayer> createState() => _StoryVideoPlayerState();
}

class _StoryVideoPlayerState extends State<_StoryVideoPlayer> {
  late VideoPlayerController _controller;

  @override
  void initState() {
    super.initState();
    _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    try {
      _controller = VideoPlayerController.networkUrl(
        Uri.parse(widget.url),
      );

      await _controller.initialize();
      _controller.play();
      _controller.setLooping(false);

      widget.onControllerReady(_controller);

      if (mounted) {
        setState(() {});
      }

      debugPrint('✅ Video player initialized: ${widget.url}');
    } catch (e) {
      debugPrint('❌ Error initializing video: $e');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_controller.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation(IndiagramTheme.textSoft),
        ),
      );
    }

    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: _controller.value.size.width,
          height: _controller.value.size.height,
          child: VideoPlayer(_controller),
        ),
      ),
    );
  }
}
