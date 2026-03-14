import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../widgets/like_button.dart';
import '../../providers/post_provider.dart';
import '../../models/post_model.dart';
import '../../core/theme/indiagram_theme.dart';
import '../utils/profile_navigation.dart';
import 'common/tappable_username.dart';

/// 📋 FEED POST ITEM - Map version of PostCard
/// Used for screens that have raw Map data (Profile, Post Detail)
/// Maintains identical layout to PostCard for consistency
class FeedPostItem extends ConsumerStatefulWidget {
  final Map<String, dynamic> post;
  final String myProfileId;

  const FeedPostItem({
    super.key,
    required this.post,
    required this.myProfileId,
  });

  @override
  ConsumerState<FeedPostItem> createState() => _FeedPostItemState();
}

class _FeedPostItemState extends ConsumerState<FeedPostItem> {
  @override
  Widget build(BuildContext context) {
    final captionTextColor = Theme.of(context).colorScheme.onSurface;

    final postId = widget.post['id']?.toString();
    final posts = ref.watch(postsProvider);
    PostModel? providerPost;
    if (postId != null) {
      for (final post in posts) {
        if (post.id == postId) {
          providerPost = post;
          break;
        }
      }
    }

    final effectiveLikeCount = providerPost?.likesCount ??
        (widget.post['likes_count'] as int?) ??
        0;

    // Extract data from Map (handle both old nested and new flat formats)
    final profile = widget.post['profiles'] as Map<String, dynamic>?;
    
    final username = (profile?['username'] as String?) ?? 
                     (widget.post['username'] as String?) ?? 
                     'Unknown';
    final avatarUrl = (profile?['avatar_url'] as String?) ?? 
                      (widget.post['avatar_url'] as String?);
    final profileId = (profile?['id'] as String?) ?? 
                      (widget.post['user_id'] as String?);
    
    final mediaUrl = widget.post['media_url'] as String?;
    final postType = widget.post['post_type'] as String?;
    final thumbnailUrl = widget.post['thumbnail_url'] as String?;
    final isVideo = postType == 'video';
    final caption = widget.post['caption'] as String? ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        /// HEADER (Username + Avatar + More)
        ListTile(
          leading: GestureDetector(
            onTap: profileId != null
                ? () {
                    ProfileNavigation.openProfile(context, profileId);
                  }
                : null,
            child: CircleAvatar(
              backgroundImage: avatarUrl != null && avatarUrl.isNotEmpty
                  ? CachedNetworkImageProvider(avatarUrl)
                  : null,
              child: avatarUrl == null || avatarUrl.isEmpty
                  ? const Icon(Icons.person)
                  : null,
            ),
          ),
          title: TappableUsername(
            username: username,
            profileId: profileId,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: IndiagramTheme.textMain,
            ),
          ),
          trailing: const Icon(Icons.more_vert, color: IndiagramTheme.textMain),
        ),

        /// MEDIA (Image or Video thumbnail)
        if (mediaUrl != null && mediaUrl.isNotEmpty)
          AspectRatio(
            aspectRatio: isVideo ? (4 / 5) : 1,
            child: Container(
              color: IndiagramTheme.surface,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // For videos: only show thumbnail (never mediaUrl as it's .mp4)
                  // For images: show mediaUrl
                  if (!isVideo || (thumbnailUrl != null && thumbnailUrl.isNotEmpty))
                    CachedNetworkImage(
                      imageUrl: isVideo ? thumbnailUrl! : mediaUrl,
                      fit: BoxFit.cover,
                      placeholder: (context, url) => Container(
                        color: IndiagramTheme.surface,
                        child: const Center(
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(IndiagramTheme.textSoft),
                          ),
                        ),
                      ),
                      errorWidget: (context, url, error) => Center(
                        child: Icon(
                          isVideo ? Icons.videocam_off : Icons.image_not_supported,
                          color: IndiagramTheme.textSoft,
                          size: 50,
                        ),
                      ),
                    )
                  else
                    // Video without thumbnail - show placeholder
                    const Center(
                      child: Icon(
                        Icons.videocam,
                        color: IndiagramTheme.textSoft,
                        size: 50,
                      ),
                    ),
                  // Play button overlay for videos
                  if (isVideo)
                    Center(
                      child: Container(
                        decoration: const BoxDecoration(
                          color: IndiagramTheme.overlayBlack54,
                          shape: BoxShape.circle,
                        ),
                        padding: const EdgeInsets.all(16),
                        child: const Icon(
                          Icons.play_arrow,
                          color: IndiagramTheme.textMain,
                          size: 40,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

        /// ACTION BAR (Like, Comment, Share, Save)
        SizedBox(
          height: 40,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                LikeButton(
                  postId: widget.post['id'].toString(),
                ),
                const SizedBox(width: 16),
                GestureDetector(
                  onTap: () {
                    debugPrint('🎯 [FeedPostItem] 💬 Comment pressed: ${widget.post['id']}');
                    // TODO: Navigate to comments
                  },
                  child: const Icon(Icons.chat_bubble_outline,
                      size: 24, color: IndiagramTheme.textMain),
                ),
                const SizedBox(width: 16),
                GestureDetector(
                  onTap: () {
                    debugPrint('🎯 [FeedPostItem] 📤 Share pressed: ${widget.post['id']}');
                    // TODO: Share
                  },
                  child: const Icon(Icons.send, size: 24, color: IndiagramTheme.textMain),
                ),
                const Spacer(),
                const Icon(Icons.bookmark_border, size: 24, color: IndiagramTheme.textMain),
              ],
            ),
          ),
        ),

        /// LIKE COUNT + CAPTION (Combined Container)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// Like Count
              Text(
                '$effectiveLikeCount ${effectiveLikeCount == 1 ? 'like' : 'likes'}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: captionTextColor,
                  height: 1.3,
                ),
              ),

              const SizedBox(height: 4),

              /// Caption with Username
              if (caption.isNotEmpty)
                Text.rich(
                  TextSpan(
                    style: TextStyle(
                      color: captionTextColor,
                      fontSize: 14,
                      height: 1.4,
                    ),
                    children: [
                      tappableUsernameSpan(
                        context: context,
                        username: username,
                        profileId: profileId,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: captionTextColor,
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),
                      const TextSpan(text: ' '),
                      TextSpan(text: caption),
                    ],
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  softWrap: true,
                ),
            ],
          ),
        ),

        const SizedBox(height: 8),
      ],
    );
  }
}

