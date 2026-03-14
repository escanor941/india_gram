import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/post_model.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/post_provider.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../core/theme/indiagram_theme.dart';

class TrendingReelCard extends ConsumerWidget {
  final PostModel post;

  const TrendingReelCard({
    super.key,
    required this.post,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () {
        // Navigate to home screen and set the selected post
        final posts = ref.read(postsProvider);
        final index = posts.indexWhere((p) => p.id == post.id);
        if (index != -1) {
          ref.read(selectedPostIndexProvider.notifier).state = index;
          ref.read(navigationIndexProvider.notifier).state = 0;
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(
          horizontal: AppConstants.paddingMedium,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: AppConstants.surfaceColor,
          borderRadius: BorderRadius.circular(AppConstants.borderRadius),
        ),
        child: Row(
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(AppConstants.borderRadius),
                bottomLeft: Radius.circular(AppConstants.borderRadius),
              ),
              child: Container(
                width: 100,
                height: 140,
                color: AppConstants.cardColor,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      post.mediaUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: AppConstants.cardColor,
                          child: const Icon(
                            Icons.play_circle_outline,
                            size: 48,
                            color: AppConstants.textSecondaryColor,
                          ),
                        );
                      },
                    ),
                    // Play Icon Overlay
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: IndiagramTheme.neutralBlack.withOpacity(0.5),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.play_arrow,
                          color: IndiagramTheme.textMain,
                          size: 32,
                        ),
                      ),
                    ),
                    // Views Count
                    Positioned(
                      bottom: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: IndiagramTheme.neutralBlack.withOpacity(0.7),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.play_arrow,
                              color: IndiagramTheme.textMain,
                              size: 12,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              Helpers.formatNumber(post.viewsCount),
                              style: const TextStyle(
                                color: IndiagramTheme.textMain,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // User Info
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 12,
                          backgroundImage: NetworkImage(post.user.profileImageUrl),
                          onBackgroundImageError: (_, __) {},
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            post.user.username,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (post.user.isVerified)
                          const Icon(
                            Icons.verified,
                            color: Colors.blue,
                            size: 14,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Caption
                    Text(
                      post.caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.3,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Stats
                    Row(
                      children: [
                        _StatItem(
                          icon: Icons.favorite,
                          count: post.likesCount,
                        ),
                        const SizedBox(width: 16),
                        _StatItem(
                          icon: Icons.comment,
                          count: post.commentsCount,
                        ),
                        const SizedBox(width: 16),
                        _StatItem(
                          icon: Icons.share,
                          count: post.sharesCount,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final IconData icon;
  final int count;

  const _StatItem({
    required this.icon,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 16,
          color: AppConstants.textSecondaryColor,
        ),
        const SizedBox(width: 4),
        Text(
          Helpers.formatNumber(count),
          style: const TextStyle(
            fontSize: 12,
            color: AppConstants.textSecondaryColor,
          ),
        ),
      ],
    );
  }
}
