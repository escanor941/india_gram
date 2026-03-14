import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/comment_model.dart';
import '../../providers/comment_provider.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../common/tappable_username.dart';

class CommentItem extends ConsumerWidget {
  final CommentModel comment;
  final String postId;

  const CommentItem({
    super.key,
    required this.comment,
    required this.postId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingMedium,
        vertical: 8,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // User Avatar
          CircleAvatar(
            radius: 18,
            backgroundImage: comment.user.profileImageUrl.isNotEmpty
              ? NetworkImage(comment.user.profileImageUrl)
              : null,
            onBackgroundImageError:
              comment.user.profileImageUrl.isNotEmpty ? (_, __) {} : null,
            child: comment.user.profileImageUrl.isNotEmpty
                ? null
                : Container(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppConstants.surfaceColor,
                    ),
                    child: const Icon(
                      Icons.person,
                      size: 18,
                      color: AppConstants.textSecondaryColor,
                    ),
                  ),
          ),
          const SizedBox(width: 12),

          // Comment Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Username and Time
                Row(
                  children: [
                    TappableUsername(
                      username: comment.user.username,
                      profileId: comment.user.id,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    if (comment.user.isVerified) ...[
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.verified,
                        color: Colors.blue,
                        size: 14,
                      ),
                    ],
                    const SizedBox(width: 8),
                    Text(
                      Helpers.formatTimeAgo(comment.createdAt),
                      style: const TextStyle(
                        color: AppConstants.textSecondaryColor,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),

                // Comment Text
                Text(
                  comment.text,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 8),

                // Actions
                Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        ref
                            .read(commentsProvider(postId).notifier)
                            .toggleLike(comment.id);
                      },
                      child: const Text(
                        'Reply',
                        style: TextStyle(
                          color: AppConstants.textSecondaryColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    if (comment.likesCount > 0)
                      Text(
                        '${comment.likesCount} ${comment.likesCount == 1 ? 'like' : 'likes'}',
                        style: const TextStyle(
                          color: AppConstants.textSecondaryColor,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          // Like Button
          Column(
            children: [
              IconButton(
                onPressed: () {
                  ref
                      .read(commentsProvider(postId).notifier)
                      .toggleLike(comment.id);
                },
                icon: Icon(
                  comment.isLiked ? Icons.favorite : Icons.favorite_border,
                  size: 18,
                  color: comment.isLiked ? Colors.red : AppConstants.textSecondaryColor,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
