import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/post_model.dart';
import '../../core/theme/indiagram_theme.dart';
import '../../utils/profile_navigation.dart';
import '../like_button.dart';
import '../video_post_widget.dart';
import '../common/tappable_username.dart';

/// 🎯 POST CARD - Single reusable widget everywhere (Feed/Profile/Detail)
/// ✅ Uses ONLY provider data (source of truth)
/// ✅ Sends like/unlike/comment actions via services
/// ✅ Counts update automatically via realtime
class PostCard extends ConsumerWidget {
  final PostModel post;
  final VoidCallback onComment;
  final VoidCallback onShare;
  final VoidCallback? onProfileTap;

  const PostCard({
    super.key,
    required this.post,
    required this.onComment,
    required this.onShare,
    this.onProfileTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final captionTextColor = Theme.of(context).colorScheme.onSurface;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        /// HEADER - Username + Avatar
        ListTile(
          leading: GestureDetector(
            onTap: onProfileTap,
            child: CircleAvatar(
              backgroundImage: post.user.profileImageUrl.isNotEmpty
                  ? NetworkImage(post.user.profileImageUrl)
                  : null,
              child: post.user.profileImageUrl.isEmpty
                  ? const Icon(Icons.person)
                  : null,
            ),
          ),
          title: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onProfileTap ?? () => ProfileNavigation.openProfile(context, post.user.id),
            child: Text(
              post.user.username,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: IndiagramTheme.textMain,
              ),
            ),
          ),
          trailing: const Icon(Icons.more_vert, color: IndiagramTheme.textMain),
        ),

        /// MEDIA - Image/Video
        if (post.mediaUrl.isNotEmpty)
          if (post.type == PostType.video)
            VideoPostWidget(videoUrl: post.mediaUrl)
          else
            AspectRatio(
              aspectRatio: post.aspectRatio,
              child: Container(
                color: IndiagramTheme.surface,
                child: Image.network(
                  post.mediaUrl,
                  fit: BoxFit.cover,
                ),
              ),
            ),

        /// ACTION BAR - Like, Comment, Share, Save
        SizedBox(
          height: 40,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                /// ❤️ LIKE BUTTON (only needs postId now)
                LikeButton(postId: post.id),

                const SizedBox(width: 16),

                /// 💬 COMMENT BUTTON
                GestureDetector(
                  onTap: onComment,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.chat_bubble_outline,
                        size: 24,
                        color: IndiagramTheme.textMain,
                      ),
                      if (post.commentsCount > 0)
                        Text(
                          '${post.commentsCount}',
                          style: const TextStyle(
                            fontSize: 10,
                            color: IndiagramTheme.textSoft,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                ),

                const SizedBox(width: 16),

                /// 📤 SHARE BUTTON
                GestureDetector(
                  onTap: onShare,
                  child: const Icon(
                    Icons.send,
                    size: 24,
                    color: IndiagramTheme.textMain,
                  ),
                ),

                const Spacer(),

                /// 📌 SAVE BUTTON
                const Icon(
                  Icons.bookmark_border,
                  size: 24,
                  color: IndiagramTheme.textMain,
                ),
              ],
            ),
          ),
        ),

        /// LIKES + CAPTION
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              /// 👍 Like Count
              Text(
                '${post.likesCount} ${post.likesCount == 1 ? 'like' : 'likes'}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: captionTextColor,
                  height: 1.3,
                ),
              ),

              const SizedBox(height: 4),

              /// 📝 Caption with Username
              if (post.caption.isNotEmpty)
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
                        username: post.user.username,
                        profileId: post.user.id,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: captionTextColor,
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),
                      const TextSpan(text: ' '),
                      TextSpan(text: post.caption),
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
