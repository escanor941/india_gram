import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';
import '../../models/post_model.dart';
import '../../models/user_model.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/post_provider.dart';
import '../../utils/constants.dart';
import '../../core/theme/indiagram_theme.dart';
import '../../core/animation/micro_animations.dart';
import '../../widgets/comments/comments_bottom_sheet.dart';

class ReelsScreen extends ConsumerStatefulWidget {
  final bool isTabActive;
  final String? initialPostId;

  const ReelsScreen({
    super.key,
    this.isTabActive = true,
    this.initialPostId,
  });

  @override
  ConsumerState<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends ConsumerState<ReelsScreen> {
  static const int _pageSize = 8;

  late final PageController _pageController;
  int _currentIndex = 0;
  final List<Map<String, dynamic>> _reels = [];
  bool _isInitialLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _pendingInitialPostId;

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

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _pendingInitialPostId = widget.initialPostId;
    _fetchReels(reset: true);
  }

  @override
  void didUpdateWidget(covariant ReelsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialPostId != null &&
        widget.initialPostId != oldWidget.initialPostId) {
      _pendingInitialPostId = widget.initialPostId;
      _tryJumpToPendingInitialPost();
    }
  }

  Future<void> _fetchReels({bool reset = false}) async {
    if (_isLoadingMore) return;
    if (!reset && !_hasMore) return;

    setState(() {
      if (reset) {
        _isInitialLoading = true;
        _hasMore = true;
      } else {
        _isLoadingMore = true;
      }
    });

    final supabase = Supabase.instance.client;

    try {
      final from = reset ? 0 : _reels.length;
      final to = from + _pageSize - 1;

      final response = await supabase
          .from('posts')
          .select(
            'id, user_id, media_url, caption, created_at, thumbnail_url, likes_count, comments_count, views_count, author:profiles!posts_user_id_fkey(username, profile_photo_url, is_private)',
          )
          .eq('post_type', 'video')
          .eq('author.is_private', false)
          .order('created_at', ascending: false)
          .range(from, to);

      final rows = List<Map<String, dynamic>>.from(response as List);
      final mappedPosts = rows.map(_mapRowToPostModel).toList();
      ref.read(postsProvider.notifier).upsertPosts(mappedPosts);

      if (!mounted) return;

      setState(() {
        if (reset) {
          _reels
            ..clear()
            ..addAll(rows);
          _currentIndex = 0;
        } else {
          _reels.addAll(rows);
        }
        _hasMore = rows.length == _pageSize;
      });

      _tryJumpToPendingInitialPost();

      if (_pendingInitialPostId != null && _hasMore) {
        _fetchReels();
      }
    } catch (e) {
      _showSnackBar('Error loading reels: $e');
    } finally {
      if (!mounted) return;
      setState(() {
        _isInitialLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  void _tryJumpToPendingInitialPost() {
    final targetId = _pendingInitialPostId;
    if (targetId == null || _reels.isEmpty) return;

    final targetIndex =
        _reels.indexWhere((item) => item['id']?.toString() == targetId);
    if (targetIndex == -1) {
      if (!_hasMore) {
        _pendingInitialPostId = null;
        ref.read(selectedDiscoverReelIdProvider.notifier).state = null;
      }
      return;
    }

    _pendingInitialPostId = null;
    ref.read(selectedDiscoverReelIdProvider.notifier).state = null;

    if (_currentIndex != targetIndex) {
      setState(() => _currentIndex = targetIndex);
      if (_pageController.hasClients) {
        _pageController.jumpToPage(targetIndex);
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_pageController.hasClients) {
            _pageController.jumpToPage(targetIndex);
          }
        });
      }
    }
  }

  PostModel _mapRowToPostModel(Map<String, dynamic> row) {
    final author =
        (row['author'] as Map<String, dynamic>? ?? <String, dynamic>{});

    return PostModel(
      id: row['id'].toString(),
      user: UserModel(
        id: row['user_id'].toString(),
        username: (author['username'] ?? 'unknown').toString(),
        displayName: '',
        profileImageUrl: (author['profile_photo_url'] ?? '').toString(),
      ),
      type: PostType.video,
      mediaUrl: (row['media_url'] ?? '').toString(),
      thumbnailUrl: (row['thumbnail_url'] ?? '').toString(),
      caption: (row['caption'] ?? '').toString(),
      likesCount: row['likes_count'] as int? ?? 0,
      commentsCount: row['comments_count'] as int? ?? 0,
      viewsCount: row['views_count'] as int? ?? 0,
      isLiked: false,
      createdAt: DateTime.tryParse((row['created_at'] ?? '').toString()) ??
          DateTime.now(),
      aspectRatio: 9 / 16,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isInitialLoading) {
      return const ColoredBox(
        color: IndiagramTheme.background,
        child: Center(
          child: CircularProgressIndicator(
            color: IndiagramTheme.saffron,
          ),
        ),
      );
    }

    if (_reels.isEmpty) {
      return ColoredBox(
        color: IndiagramTheme.background,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.video_library_outlined,
                color: AppConstants.textSecondaryColor,
                size: 48,
              ),
              const SizedBox(height: 16),
              const Text(
                'No public reels yet',
                style: TextStyle(
                  color: IndiagramTheme.textMain,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: IndiagramTheme.saffron,
                  foregroundColor: IndiagramTheme.neutralBlack,
                ),
                onPressed: () => _fetchReels(reset: true),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return ColoredBox(
      color: IndiagramTheme.background,
      child: Stack(
        children: [
          PageView.builder(
            controller: _pageController,
            scrollDirection: Axis.vertical,
            onPageChanged: (index) {
              setState(() => _currentIndex = index);
              if (index >= _reels.length - 2) {
                _fetchReels();
              }
            },
            itemCount: _reels.length,
            itemBuilder: (context, index) {
              return ReelItem(
                reel: _reels[index],
                isVisible: widget.isTabActive && index == _currentIndex,
              );
            },
          ),
          if (_isLoadingMore)
            Positioned(
              bottom: 24,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: IndiagramTheme.surface.withValues(alpha: 0.92),
                    shape: BoxShape.circle,
                  ),
                  child: const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: IndiagramTheme.saffron,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 🎬 INDIVIDUAL REEL ITEM
class ReelItem extends ConsumerStatefulWidget {
  final Map<String, dynamic> reel;
  final bool isVisible;

  const ReelItem({
    super.key,
    required this.reel,
    required this.isVisible,
  });

  @override
  ConsumerState<ReelItem> createState() => _ReelItemState();
}

class _ReelItemState extends ConsumerState<ReelItem> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;
  bool _isMuted = false;
  bool _hasCountedView = false;
  bool _isLikeActionInFlight = false;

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
          backgroundColor: IndiagramTheme.surface,
          content: Text(
            message,
            style: const TextStyle(color: IndiagramTheme.textMain),
          ),
          duration: duration,
        ),
      );
  }

  @override
  void initState() {
    super.initState();
    _initializeVideo();
  }

  void _initializeVideo() {
    _controller =
        VideoPlayerController.network(widget.reel['media_url'] as String)
          ..initialize().then((_) {
            if (mounted) {
              setState(() => _isInitialized = true);
              _controller.setLooping(true);
              _controller.setVolume(_isMuted ? 0 : 1);
              if (widget.isVisible) {
                _controller.play();
                _countViewIfNeeded();
              }
            }
          }).catchError((e) {
            debugPrint('❌ Video load error: $e');
          });
  }

  Future<void> _countViewIfNeeded() async {
    if (_hasCountedView) return;
    final reelId = widget.reel['id'];
    if (reelId == null) return;

    _hasCountedView = true;
    try {
      await Supabase.instance.client.rpc(
        'record_post_view_once_per_day',
        params: {'p_post_id': reelId.toString()},
      );
    } catch (e) {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) {
        debugPrint('⚠️ Failed to record reel view (no auth user): $e');
        return;
      }

      try {
        await Supabase.instance.client.rpc(
          'record_post_view',
          params: {
            'p_user_id': userId,
            'p_post_id': reelId.toString(),
          },
        );
      } catch (inner) {
        debugPrint('⚠️ Failed to record reel view: $inner');
      }
    }
  }

  void _toggleMute() {
    if (!_isInitialized) return;
    setState(() => _isMuted = !_isMuted);
    _controller.setVolume(_isMuted ? 0 : 1);
  }

  @override
  void didUpdateWidget(ReelItem oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Play when visible, pause when not
    if (widget.isVisible && !_controller.value.isPlaying && _isInitialized) {
      _controller.play();
      _countViewIfNeeded();
    } else if (!widget.isVisible && _controller.value.isPlaying) {
      _controller.pause();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final postId = widget.reel['id']?.toString() ?? '';
    final syncedPost =
        ref.watch(postsProvider).firstWhereOrNull((p) => p.id == postId);
    final postsNotifier = ref.read(postsProvider.notifier);
    final rawProfile = widget.reel['author'];
    final profile = rawProfile is List
        ? (rawProfile.isNotEmpty
            ? rawProfile.first as Map<String, dynamic>
            : <String, dynamic>{})
        : (rawProfile as Map<String, dynamic>? ?? <String, dynamic>{});
    final username = syncedPost?.user.username ??
        profile['username'] as String? ??
        'Unknown';
    final caption =
        syncedPost?.caption ?? (widget.reel['caption'] as String? ?? '');
    final likesCount =
        syncedPost?.likesCount ?? (widget.reel['likes_count'] as int? ?? 0);
    final commentsCount = syncedPost?.commentsCount ??
        (widget.reel['comments_count'] as int? ?? 0);
    final isLiked = syncedPost?.isLiked ?? false;

    return Stack(
      fit: StackFit.expand,
      children: [
        // VIDEO PLAYER
        _isInitialized
            ? SizedBox.expand(
                child: FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _controller.value.size.width == 0
                        ? 1
                        : _controller.value.size.width,
                    height: _controller.value.size.height == 0
                        ? 1
                        : _controller.value.size.height,
                    child: VideoPlayer(_controller),
                  ),
                ),
              )
            : Container(
                color: AppConstants.surfaceColor,
                child: const Center(
                  child: CircularProgressIndicator(
                    color: IndiagramTheme.saffron,
                  ),
                ),
              ),

        // Subtle Indiagram overlays for readability/theme
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xA0090013),
                    Colors.transparent,
                  ],
                ),
              ),
              child: SizedBox(height: 140),
            ),
          ),
        ),
        const Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Color(0xCC090013),
                  ],
                ),
              ),
              child: SizedBox(height: 260),
            ),
          ),
        ),

        // CAPTION OVERLAY (bottom-left)
        Positioned(
          bottom: 80,
          left: 16,
          right: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Username
              Text(
                username,
                style: const TextStyle(
                  color: IndiagramTheme.textMain,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              // Caption
              if (caption.isNotEmpty)
                Text(
                  caption,
                  style: const TextStyle(
                    color: IndiagramTheme.textMain,
                    fontSize: 14,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),

        // PLAY/PAUSE INDICATOR (center)
        if (!_isInitialized)
          const Center(
            child: Icon(
              Icons.play_arrow,
              color: IndiagramTheme.textSoft,
              size: 64,
            ),
          ),

        // ACTION BUTTONS (right side)
        Positioned(
          right: 12,
          bottom: 80,
          child: Column(
            children: [
              // Like button
              _ReelActionButton(
                icon: isLiked ? Icons.favorite : Icons.favorite_border,
                iconColor:
                    isLiked ? IndiagramTheme.saffron : IndiagramTheme.textMain,
                countText: likesCount > 0 ? '$likesCount' : null,
                onTap: () async {
                  if (_isLikeActionInFlight) return;
                  setState(() => _isLikeActionInFlight = true);
                  try {
                    if (isLiked) {
                      await postsNotifier.unlike(postId);
                    } else {
                      await postsNotifier.like(postId);
                    }
                  } catch (e) {
                    _showSnackBar('Failed to update like: $e');
                  } finally {
                    if (mounted) {
                      setState(() => _isLikeActionInFlight = false);
                    }
                  }
                },
              ),
              const SizedBox(height: 12),
              // Comment button
              _ReelActionButton(
                icon: Icons.chat_bubble_outline,
                countText: commentsCount > 0 ? '$commentsCount' : null,
                onTap: () {
                  if (syncedPost == null) {
                    _showSnackBar('Comments unavailable for this reel yet');
                    return;
                  }

                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => CommentsBottomSheet(post: syncedPost),
                  );
                },
              ),
              const SizedBox(height: 12),
              // Share button
              _ReelActionButton(
                icon: Icons.share_outlined,
                onTap: () {
                  _showSnackBar('📤 Share coming soon');
                },
              ),
              const SizedBox(height: 12),
              // Mute toggle button
              _ReelActionButton(
                icon: _isMuted ? Icons.volume_off : Icons.volume_up,
                onTap: _toggleMute,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

extension _ListFirstWhereOrNull<T> on List<T> {
  T? firstWhereOrNull(bool Function(T) test) {
    for (final item in this) {
      if (test(item)) return item;
    }
    return null;
  }
}

class _ReelActionButton extends StatefulWidget {
  final IconData icon;
  final Color? iconColor;
  final String? countText;
  final VoidCallback onTap;

  const _ReelActionButton({
    required this.icon,
    this.iconColor,
    this.countText,
    required this.onTap,
  });

  @override
  State<_ReelActionButton> createState() => _ReelActionButtonState();
}

class _ReelActionButtonState extends State<_ReelActionButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: Colors.transparent,
          child: AnimatedScale(
            scale: _pressed ? 0.93 : 1,
            duration: MicroAnimations.veryFast,
            curve: MicroAnimations.pulseCurve,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: widget.onTap,
              onTapDown: (_) => _setPressed(true),
              onTapUp: (_) => _setPressed(false),
              onTapCancel: () => _setPressed(false),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: IndiagramTheme.surface.withValues(alpha: 0.86),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: IndiagramTheme.purple.withValues(alpha: 0.55),
                    width: 1,
                  ),
                ),
                child: Icon(
                  widget.icon,
                  color: widget.iconColor ?? IndiagramTheme.textMain,
                  size: 22,
                ),
              ),
            ),
          ),
        ),
        if (widget.countText != null) ...[
          const SizedBox(height: 4),
          AnimatedOpacity(
            opacity: _pressed ? 0.85 : 1,
            duration: MicroAnimations.veryFast,
            child: Text(
              widget.countText!,
              style: const TextStyle(
                fontSize: 10,
                color: IndiagramTheme.textSoft,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
