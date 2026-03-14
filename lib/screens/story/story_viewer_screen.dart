import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart';
import '../../models/story.dart';
import '../../controllers/instagram_story_controller.dart';
import '../../providers/story_controller.dart';
import '../../widgets/story/story_progress_bar.dart';
import '../../core/widgets/app_image.dart';
import '../../core/theme/indiagram_theme.dart';

/// 📱 Instagram-style story viewer
/// Features:
/// - Auto-advance every 5 seconds
/// - Tap left/right to navigate
/// - Long press to pause
/// - Progress bars at top
/// - Always visible (never hide after viewing)
class StoryViewerScreen extends StatefulWidget {
  final List<Story> stories;
  final int initialIndex;
  final VoidCallback? onViewed; // ✅ Callback to refresh UI after viewing

  const StoryViewerScreen({
    super.key,
    required this.stories,
    this.initialIndex = 0,
    this.onViewed,
  });

  @override
  State<StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends State<StoryViewerScreen>
    with WidgetsBindingObserver {
  late InstagramStoryController _controller;
  VideoPlayerController? _videoController;
  bool _isAppPaused = false;
  final Set<String> _markedStories = {}; // Track which stories we've marked

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    
    // Hide status bar for immersive fullscreen experience
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    
    _controller = InstagramStoryController(widget.stories);
    _controller.currentIndex = widget.initialIndex;
    
    // ✅ CRITICAL: Listen to story controller changes to mark each story as viewed
    _controller.addListener(_onStoryChanged);
    
    _controller.start();
    
    _markStoryViewed(_controller.currentStory.id);
    
    // Initialize video player if first story is video
    _initializeVideoIfNeeded(_controller.currentStory);
    
    debugPrint('🎬 Story viewer opened (${widget.initialIndex + 1}/${widget.stories.length})');
  }

  /// 🟢 Called when story changes (next/previous/auto-advance)
  void _onStoryChanged() {
    _markStoryViewed(_controller.currentStory.id);
    // Reinitialize video for new story
    _initializeVideoIfNeeded(_controller.currentStory);
  }

  /// Initialize video player for video stories
  Future<void> _initializeVideoIfNeeded(Story story) async {
    // Dispose old video controller
    await _videoController?.dispose();
    _videoController = null;

    // Only initialize if media type is video
    if (story.mediaType != 'video') {
      debugPrint('📸 Story is image, no video player needed');
      return;
    }

    try {
      debugPrint('🎥 Initializing video player for: ${story.mediaUrl}');
      _videoController = VideoPlayerController.networkUrl(
        Uri.parse(story.mediaUrl),
      );
      
      await _videoController!.initialize();
      
      // Play video automatically
      _videoController!.play();
      
      // Loop video
      _videoController!.setLooping(true);
      
      // Pause if app is already paused
      if (_isAppPaused) {
        _videoController!.pause();
      }
      
      if (mounted) {
        setState(() {});
      }
      
      debugPrint('✅ Video player initialized and playing');
    } catch (e) {
      debugPrint('❌ Error initializing video: $e');
    }
  }

  /// 🗑️ Show delete confirmation dialog
  Future<void> _showDeleteConfirmation(String storyId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text(
          'Delete story?',
          style: TextStyle(color: IndiagramTheme.textMain),
        ),
        content: const Text(
          'This cannot be undone.',
          style: TextStyle(color: IndiagramTheme.textSoft),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      debugPrint('🗑️ [DELETE_CONFIRM] User confirmed deletion');
      final storyController = Provider.of<StoryController>(context, listen: false);
      
      // Delete the story
      await storyController.deleteStory(storyId);
      
      // Close the viewer
      if (mounted) {
        debugPrint('🗑️ [DELETE_CONFIRM] Closing story viewer');
        Navigator.pop(context);
      }
    }
  }

  /// 🟢 Internal wrapper to track and deduplicate
  void _markStoryViewed(String storyId) {
    // Skip if already marked
    if (_markedStories.contains(storyId)) {
      debugPrint('⏭️ [_MARK] Story already marked: $storyId');
      return;
    }
    _markedStories.add(storyId);
    debugPrint('📌 [_MARK] Marking story: $storyId (count: ${_markedStories.length})');
    
    // ✅ CRITICAL: Call the simplified method
    final storyController = Provider.of<StoryController>(
      context,
      listen: false,
    );
    
    debugPrint('🟡 [_MARK] Calling storyController.markStoryViewedAndRefresh()...');
    storyController.markStoryViewedAndRefresh(storyId).then((_) {
      debugPrint('✅ [_MARK] View marked and refreshed!');
    }).catchError((e) {
      debugPrint('❌ [_MARK] Error: $e');
    });
  }

  /// Handle app lifecycle (pause/resume)
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _isAppPaused = true;
      _controller.pause();
      _videoController?.pause();
      debugPrint('⏸️ App paused');
    } else if (state == AppLifecycleState.resumed) {
      _isAppPaused = false;
      _controller.resume();
      if (_videoController != null && _controller.currentStory.mediaType == 'video') {
        _videoController!.play();
      }
      debugPrint('▶️ App resumed');
    }
  }

  @override
  void dispose() {
    debugPrint('🔴 [DISPOSE] Story viewer closing');
    _videoController?.dispose();
    _controller.removeListener(_onStoryChanged);
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    
    // Restore normal system UI
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: IndiagramTheme.background,
      // 🔥 NO SafeArea here
      body: SizedBox.expand(
        // 🔥 FORCE FULL SCREEN HEIGHT
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final story = _controller.currentStory;
            debugPrint('📷 Story viewer rendering story: url=${story.mediaUrl}, username=${story.username}');

            return Stack(
              children: [
                // ✅ FULLSCREEN IMAGE (Positioned.fill + SizedBox.expand)
                Positioned.fill(
                  child: GestureDetector(
                    // Swipe down to close
                    onVerticalDragUpdate: (details) {
                      if (details.primaryDelta! > 50) {
                        Navigator.pop(context);
                      }
                    },
                    // Long press to pause
                    onLongPressStart: (_) => _controller.pause(),
                    onLongPressEnd: (_) => _controller.resume(),
                    // Tap left/right to navigate
                    onTapUp: (details) {
                      final width = MediaQuery.of(context).size.width;
                      if (details.localPosition.dx < width / 2) {
                        _controller.previous();
                      } else {
                        _controller.next();
                      }
                    },
                    child: SizedBox.expand(
                      // 🔥 FORCE CONTENT TO FILL HEIGHT
                      child: _controller.currentStory.mediaType == 'video'
                          ? _videoController != null && _videoController!.value.isInitialized
                              ? VideoPlayer(_videoController!)
                              : const Center(
                                  child: CircularProgressIndicator(
                                    valueColor: AlwaysStoppedAnimation(IndiagramTheme.textSoft),
                                  ),
                                )
                          : AppImage(
                              url: _controller.currentStory.mediaUrl,
                              key: ValueKey(_controller.currentStory.mediaUrl),
                              fit: BoxFit.cover,
                              memCacheHeight: 1200, // Full-screen story optimization
                              errorWidget: const Center(
                                child: Icon(Icons.broken_image, color: IndiagramTheme.textMain, size: 48),
                              ),
                            ),
                    ),
                  ),
                ),

                // ✅ TOP OVERLAY (SafeArea ONLY HERE)
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Progress bars
                        StoryProgressBar(
                          count: widget.stories.length,
                          current: _controller.currentIndex,
                          progress: _controller.progress,
                        ),
                        const SizedBox(height: 12),

                        // User info header
                        Row(
                          children: [
                            // User avatar
                            CircleAvatar(
                              radius: 16,
                              backgroundImage: story.avatarUrl != null &&
                                      story.avatarUrl!.isNotEmpty
                                  ? NetworkImage(story.avatarUrl!)
                                  : null,
                              child: story.avatarUrl == null ||
                                      story.avatarUrl!.isEmpty
                                  ? const Icon(Icons.person, size: 16)
                                  : null,
                            ),
                            const SizedBox(width: 8),

                            // Username
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  story.username ?? 'User',
                                  style: const TextStyle(
                                    color: IndiagramTheme.textMain,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14,
                                  ),
                                ),
                                const Text(
                                  'Now',
                                  style: TextStyle(
                                    color: IndiagramTheme.textSoft,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),

                            const Spacer(),

                            // 🗑️ DELETE BUTTON (only if owner)
                            if (story.userId == Supabase.instance.client.auth.currentUser?.id)
                              PopupMenuButton(
                                icon: const Icon(Icons.more_vert, color: IndiagramTheme.textMain),
                                itemBuilder: (_) => [
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        Icon(Icons.delete, color: Colors.red, size: 20),
                                        SizedBox(width: 8),
                                        Text('Delete Story', style: TextStyle(color: Colors.red)),
                                      ],
                                    ),
                                  ),
                                ],
                                onSelected: (value) async {
                                  if (value == 'delete') {
                                    await _showDeleteConfirmation(story.id);
                                  }
                                },
                              ),

                            // Close button
                            IconButton(
                              icon: const Icon(Icons.close, color: IndiagramTheme.textMain),
                              onPressed: () => Navigator.pop(context),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
