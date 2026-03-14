import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/animation/micro_animations.dart';
import '../../../core/theme/indiagram_theme.dart';
import '../../../core/widgets/app_image.dart';
import '../../../models/post_model.dart';
import '../../../providers/post_provider.dart';
import '../../../widgets/comments/comments_bottom_sheet.dart';
import '../../../widgets/video_post_widget.dart';

class FeedCard extends ConsumerStatefulWidget {
  final String postId;

  const FeedCard({super.key, required this.postId});

  @override
  ConsumerState<FeedCard> createState() => _FeedCardState();
}

class _FeedCardState extends ConsumerState<FeedCard> {
  bool _showLikeBurst = false;

  Future<void> _triggerLikeBurst() async {
    if (!mounted) return;
    setState(() => _showLikeBurst = true);
    await Future<void>.delayed(const Duration(milliseconds: 640));
    if (mounted) {
      setState(() => _showLikeBurst = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final posts = ref.watch(postsProvider);
    final notifier = ref.read(postsProvider.notifier);

    try {
      final post = posts.firstWhere((p) => p.id == widget.postId);

      Future<void> onLike({bool fromDoubleTap = false}) async {
        if (post.isLiked) {
          notifier.unlike(post.id);
        } else {
          notifier.like(post.id);
        }

        if (fromDoubleTap || !post.isLiked) {
          await _triggerLikeBurst();
        }
      }

      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: MicroAnimations.normal,
        curve: MicroAnimations.emphasizedCurve,
        child: Container(
          margin: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: IndiagramTheme.surface,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: IndiagramTheme.neutralBlack.withValues(alpha: 0.6),
                blurRadius: 14,
                offset: const Offset(0, 6),
              )
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Header(post: post),
              Stack(
                alignment: Alignment.center,
                children: [
                  GestureDetector(
                    onDoubleTap: () => onLike(fromDoubleTap: true),
                    child: _Media(post: post),
                  ),
                  if (_showLikeBurst)
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 620),
                      curve: MicroAnimations.emphasizedCurve,
                      builder: (context, value, _) {
                        return Opacity(
                          opacity: (1 - value).clamp(0, 1),
                          child: Transform.scale(
                            scale: 0.45 + (value * 1.25),
                            child: const Icon(
                              Icons.favorite,
                              color: IndiagramTheme.saffron,
                              size: 104,
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
              _Actions(post: post, onLikeTap: () => onLike()),
              _Info(post: post),
            ],
          ),
        ),
        builder: (context, value, child) {
          final safeOpacity = value.clamp(0.0, 1.0);
          return Opacity(
            opacity: safeOpacity,
            child: Transform.translate(
              offset: Offset(0, (1 - value) * 24),
              child: child,
            ),
          );
        },
      );
    } catch (e) {
      return const SizedBox();
    }
  }
}

class _Header extends StatelessWidget {
  final dynamic post;

  const _Header({required this.post});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          // Avatar
          AppImage(
            url: post.user.profileImageUrl,
            width: 36,
            height: 36,
            borderRadius: BorderRadius.circular(18),
          ),
          const SizedBox(width: 10),
          // Username
          Expanded(
            child: Text(
              post.user.username,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
          const Icon(Icons.more_vert, size: 20),
        ],
      ),
    );
  }
}

class _Media extends StatelessWidget {
  final dynamic post;

  const _Media({required this.post});

  @override
  Widget build(BuildContext context) {
    final isVideo = post.type == PostType.video;

    if (isVideo) {
      return VideoPostWidget(
        videoUrl: post.mediaUrl as String,
        autoPlay: false,
      );
    }

    final previewUrl = post.mediaUrl as String;

    return AspectRatio(
      aspectRatio: post.aspectRatio ?? 1,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AppImage(
            url: previewUrl,
            fit: BoxFit.cover,
          ),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  final dynamic post;
  final VoidCallback onLikeTap;

  const _Actions({required this.post, required this.onLikeTap});

  @override
  Widget build(BuildContext context) {
    void openComments() {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => CommentsBottomSheet(
          post: post as PostModel,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 6,
      ),
      child: Row(
        children: [
          // LIKE
          GestureDetector(
            onTap: onLikeTap,
            child: AnimatedScale(
              scale: post.isLiked ? 1.42 : 1,
              duration: const Duration(milliseconds: 320),
              curve: MicroAnimations.emphasizedCurve,
              child: Icon(
                post.isLiked ? Icons.favorite : Icons.favorite_border,
                color: post.isLiked
                    ? IndiagramTheme.saffron
                    : IndiagramTheme.textMain,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: 16),
          // COMMENT
          GestureDetector(
            onTap: openComments,
            child: const Icon(
              Icons.comment_outlined,
              size: 24,
              color: IndiagramTheme.textMain,
            ),
          ),
          const SizedBox(width: 16),
          // SHARE
          const Icon(
            Icons.send_outlined,
            size: 24,
            color: IndiagramTheme.textMain,
          ),
          const Spacer(),
          // SAVE
          const Icon(
            Icons.bookmark_border,
            size: 24,
            color: IndiagramTheme.textMain,
          ),
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  final dynamic post;

  const _Info({required this.post});

  @override
  Widget build(BuildContext context) {
    final captionTextColor = Theme.of(context).colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Likes
          Text(
            '${post.likesCount} likes',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 6),
          // Caption
          RichText(
            text: TextSpan(
              style: TextStyle(
                color: captionTextColor,
                fontSize: 13,
              ),
              children: [
                TextSpan(
                  text: '${post.user.username} ',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: captionTextColor,
                  ),
                ),
                TextSpan(
                  text: post.caption,
                  style: TextStyle(
                    fontSize: 13,
                    color: captionTextColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          // Comments
          if (post.commentsCount > 0)
            GestureDetector(
              onTap: () {
                showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => CommentsBottomSheet(
                    post: post as PostModel,
                  ),
                );
              },
              child: Text(
                'View all ${post.commentsCount} comments',
                style: const TextStyle(
                  color: IndiagramTheme.textSoft,
                  fontSize: 12,
                ),
              ),
            ),
          if (post.commentsCount > 0) const SizedBox(height: 6),
          // Time
          Text(
            _timeAgo(post.createdAt),
            style: const TextStyle(
              color: IndiagramTheme.textSoft,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  String _timeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);

    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    }
    return '${diff.inDays}d ago';
  }
}
