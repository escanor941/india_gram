import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io' show Platform;
import '../../models/post_model.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/profile_controller_provider.dart';
import '../../config/supabase_config.dart';
import '../../utils/constants.dart';
import '../../services/post_delete_service.dart';
import '../../core/animation/micro_animations.dart';
import '../../core/theme/indiagram_theme.dart';
import 'reel_overlay.dart';
import 'reel_bottom_info.dart';
import 'reel_web_placeholder.dart';
import '../comments/comments_bottom_sheet.dart';

class ReelItem extends ConsumerStatefulWidget {
  final PostModel post;
  final bool isActive;

  const ReelItem({
    super.key,
    required this.post,
    required this.isActive,
  });

  @override
  ConsumerState<ReelItem> createState() => _ReelItemState();
}

class _ReelItemState extends ConsumerState<ReelItem> {
  VideoPlayerController? _videoController;
  bool _isInitialized = false;
  bool _isLiked = false;
  bool _showLikeAnimation = false;
  bool _isPaused = false;
  
  // New: Like and comment tracking
  
  int _likeCount = 0;
  final int _commentCount = 0;
  bool _toggleLikeLoading = false;

  @override
  void initState() {
    super.initState();
    _isLiked = widget.post.isLiked;
    // ✅ Initialize video on ANDROID/iOS ONLY (not on web or desktop)
    bool isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    if (isMobile && widget.post.type == PostType.video && widget.post.mediaUrl.isNotEmpty) {
      _initializeVideo();
    }
    
    // Load like and comment counts
    _loadLikeInfo();
    _loadCommentCount();
  }

  /// Load like status and count from provider
  void _loadLikeInfo() {
    // Count and status come from postsProvider in build()
  }

  /// Load comment count from provider
  void _loadCommentCount() {
    // Count comes from postsProvider in build()
  }

  @override
  void didUpdateWidget(ReelItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      _playVideo();
      _startViewCountTimer();
    } else if (!widget.isActive && oldWidget.isActive) {
      _pauseVideo();
    }
  }

  void _initializeVideo() {
    try {
      _videoController = VideoPlayerController.networkUrl(
        Uri.parse(widget.post.mediaUrl),
      );

      _videoController!.initialize().then((_) {
        if (mounted) {
          setState(() {
            _isInitialized = true;
          });

          _videoController!.setLooping(true);

          if (widget.isActive) {
            _playVideo();
            _startViewCountTimer();
          }
        }
      }).catchError((e) {
        debugPrint('❌ Video initialization error: $e');
        if (mounted) {
          setState(() {
            _isInitialized = false;
          });
        }
      });
    } catch (e) {
      debugPrint('❌ Video controller creation error: $e');
      if (mounted) {
        setState(() {
          _isInitialized = false;
        });
      }
    }
  }

  void _playVideo() {
    if (_videoController != null && _isInitialized) {
      final isMuted = ref.read(videoMuteProvider);
      _videoController!.setVolume(isMuted ? 0.0 : 1.0);
      _videoController!.play();
      setState(() {
        _isPaused = false;
      });
    }
  }

  void _pauseVideo() {
    if (_videoController != null && _isInitialized) {
      _videoController!.pause();
      setState(() {
        _isPaused = true;
      });
    }
  }

  void _togglePlayPause() {
    if (_isPaused) {
      _playVideo();
    } else {
      _pauseVideo();
    }
  }

  void _toggleMute() {
    final currentMuteState = ref.read(videoMuteProvider);
    ref.read(videoMuteProvider.notifier).state = !currentMuteState;
    if (_videoController != null) {
      _videoController!.setVolume(currentMuteState ? 1.0 : 0.0);
    }
  }

  void _startViewCountTimer() {
    // View counting handled at feed level
  }

  Future<void> _handleDoubleTap() async {
    if (!_isLiked) {
      setState(() {
        _isLiked = true;
        _showLikeAnimation = true;
      });
      // Like toggle via RPC handled in _handleLikeButton
      _handleLikeButton();

      Future.delayed(const Duration(milliseconds: 920), () {
        if (mounted) {
          setState(() {
            _showLikeAnimation = false;
          });
        }
      });
    }
  }

  void _handleLikeButton() async {
    // Prevent multiple rapid clicks
    if (_toggleLikeLoading) {
      debugPrint('⚠️ Like already in progress, ignoring tap');
      return;
    }

    debugPrint('❤️ LIKE HANDLER CALLED for postId=${widget.post.id}');
    
    // 🔥 Step 1: Update UI instantly
    final wasLiked = _isLiked;
    final previousCount = _likeCount;
    
    setState(() {
      _isLiked = !_isLiked;
      _likeCount = _isLiked
          ? _likeCount + 1
          : (_likeCount > 0 ? _likeCount - 1 : 0);
      _toggleLikeLoading = true;
      // 🔥 Final sanity check: print the toggled state
      print('UI isLiked = $_isLiked');
    });

    try {
      // 🔥 Step 2: Call RPC function on database (atomic, race-condition safe)
      debugPrint('⏳ Calling toggle_like RPC for postId=${widget.post.id}');
      
      await supabase.rpc('toggle_like', params: {
        'p_post_id': widget.post.id,
      });
      
      debugPrint('✅ Like toggled successfully via RPC');
      
      // Success - UI already updated
      if (mounted) {
        setState(() {
          _toggleLikeLoading = false;
        });
      }
    } catch (e) {
      // Error occurred - rollback UI to previous state
      debugPrint('❌ Like toggle failed: $e');
      if (mounted) {
        setState(() {
          _isLiked = wasLiked;
          _likeCount = previousCount;
          _toggleLikeLoading = false;
        });

        _showSnackBar(
          'Failed to update like: $e',
          duration: const Duration(seconds: 2),
        );
      }
    }
  }

  void _showComments() {
    final currentUser = Supabase.instance.client.auth.currentUser;
    if (currentUser == null) {
      _showSnackBar(
        'Please log in to comment',
        duration: const Duration(seconds: 2),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => CommentsBottomSheet(post: widget.post),
    ).then((_) {
      // Reload comment count when modal closes
      _loadCommentCount();
    });
  }

  void _handleShare() {
    // Share functionality (UI only - no tracking)
    _showSnackBar(
      'Share functionality (UI only)',
      duration: const Duration(seconds: 1),
    );
  }

  void _showSnackBar(
    String message, {
    Duration duration = const Duration(seconds: 2),
  }) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: duration,
        ),
      );
  }

  /// Show delete confirmation dialog
  void _showDeleteDialog() {
    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    if (currentUserId == null || currentUserId != widget.post.user.id) {
      return; // Only allow post owner to delete
    }

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Post'),
        content: const Text('Are you sure you want to delete this post? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              await _deletePost();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  /// Delete post from database and update UI
  Future<void> _deletePost() async {
    final deleteService = PostDeleteService();
    
    // Show loading indicator
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );
    
    try {
      // Delete from database
      await deleteService.deletePost(widget.post.id);
      
      // Update local state (instant UI update)
      ref.read(profileControllerProvider).removePost(widget.post.id);
      
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        Navigator.pop(context); // Go back from reel viewer
        _showSnackBar(
          '✅ Post deleted successfully',
          duration: const Duration(seconds: 2),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        _showSnackBar('❌ Failed to delete: $e');
      }
    }
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _togglePlayPause,
      onDoubleTap: _handleDoubleTap,
      onLongPress: _pauseVideo,
      onLongPressEnd: (_) => _playVideo(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 🌐 Desktop/Web: Show placeholder | 📱 Mobile (Android/iOS): Show video
          if (widget.post.type == PostType.video)
            (() {
              bool isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
              return isMobile
                  ? (_isInitialized && _videoController != null
                      ? VideoPlayer(_videoController!)
                      : Container(
                          color: IndiagramTheme.neutralBlack,
                          alignment: Alignment.center,
                          child: const CircularProgressIndicator(
                            valueColor:
                                AlwaysStoppedAnimation<Color>(IndiagramTheme.textMain),
                          ),
                        ))
                  : ReelWebPlaceholder(
                      thumbnailUrl: widget.post.thumbnailUrl.isNotEmpty
                          ? widget.post.thumbnailUrl
                          : widget.post.mediaUrl,
                    );
            })()
          else
            Image.network(
              widget.post.mediaUrl,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: AppConstants.surfaceColor,
                  child: const Center(
                    child: Icon(
                      Icons.broken_image,
                      size: 64,
                      color: AppConstants.textSecondaryColor,
                    ),
                  ),
                );
              },
            ),

          // Gradient Overlays
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 100,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    IndiagramTheme.neutralBlack.withOpacity(0.6),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              height: 200,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    IndiagramTheme.neutralBlack.withOpacity(0.8),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // Right Side Overlay (Buttons)
          Positioned(
            right: 8,
            bottom: 100,
            child: ReelOverlay(
              post: widget.post,
              isLiked: _isLiked,
              likeCount: _likeCount,
              commentCount: _commentCount,
              onLike: _handleLikeButton,
              onComment: _showComments,
              onShare: _handleShare,
              isLoadingLike: _toggleLikeLoading,
            ),
          ),

          // Bottom Info
          Positioned(
            left: 12,
            right: 70,
            bottom: 16,
            child: ReelBottomInfo(
              post: widget.post,
              likeCount: _likeCount,
              commentCount: _commentCount,
            ),
          ),

          // Mute/Unmute Button
          if (widget.post.type == PostType.video)
            Positioned(
              top: 50,
              right: 12,
              child: IconButton(
                onPressed: _toggleMute,
                icon: Icon(
                  ref.watch(videoMuteProvider)
                      ? Icons.volume_off
                      : Icons.volume_up,
                  color: IndiagramTheme.textMain,
                  size: 24,
                ),
              ),
            ),

          // Delete Button (only for post owner)
          if (Supabase.instance.client.auth.currentUser?.id == widget.post.user.id)
            Positioned(
              top: 50,
              left: 12,
              child: IconButton(
                onPressed: _showDeleteDialog,
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: IndiagramTheme.neutralBlack.withOpacity(0.6),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.delete_outline,
                    color: IndiagramTheme.textMain,
                    size: 24,
                  ),
                ),
              ),
            ),

          // Pause Indicator
          if (_isPaused && widget.post.type == PostType.video)
            Center(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: IndiagramTheme.neutralBlack.withOpacity(0.5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.pause,
                  color: IndiagramTheme.textMain,
                  size: 48,
                ),
              ),
            ),

          // Like Animation
          if (_showLikeAnimation)
            Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(milliseconds: 650),
                curve: MicroAnimations.emphasizedCurve,
                builder: (context, value, child) {
                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      Transform.scale(
                        scale: 0.7 + (value * 1.2),
                        child: Opacity(
                          opacity: (1.0 - value).clamp(0, 1),
                          child: Container(
                            width: 170,
                            height: 170,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: IndiagramTheme.saffron.withOpacity(0.9),
                                width: 4,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Transform.scale(
                        scale: 0.48 + (value * 1.0),
                        child: Opacity(
                          opacity: (1.0 - (value * 0.9)).clamp(0, 1),
                          child: const Icon(
                            Icons.favorite,
                            color: IndiagramTheme.saffron,
                            size: 132,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
