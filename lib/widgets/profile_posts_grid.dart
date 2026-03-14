import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/theme/indiagram_theme.dart';
import '../providers/post_provider.dart';
import '../services/post_delete_service.dart';
import '../screens/post/post_theme_detail_screen.dart';

/// 📸 PROFILE POSTS GRID - Instagram-style 3-column grid
/// ✅ Uses postsProvider for single source of truth
/// Filters posts to show only this user's posts
class ProfilePostsGrid extends ConsumerWidget {
  final String profileId;
  final String? postType; // 'image', 'video', or null for all

  const ProfilePostsGrid({
    super.key,
    required this.profileId,
    this.postType,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;

    // 🎯 WATCH postsProvider - Single source of truth
    final allPosts = ref.watch(postsProvider);
    
    // Filter posts for this specific user + selected tab type
    final posts = allPosts.where((p) {
      if (p.user.id != profileId) return false;
      if (postType == null) return true;
      return p.type.name.toLowerCase() == postType!.toLowerCase();
    }).toList();

    // Empty state
    if (posts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.image_not_supported_outlined,
              size: 48,
              color: IndiagramTheme.textSoft,
            ),
            const SizedBox(height: 12),
            Text(
              postType == 'video' ? 'No reels yet' : 'No posts yet',
              style: const TextStyle(
                color: IndiagramTheme.textSoft,
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    // Instagram-style grid
    return GridView.builder(
      padding: EdgeInsets.zero,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 2,
        crossAxisSpacing: 2,
      ),
      itemCount: posts.length,
      itemBuilder: (context, index) {
        final post = posts[index];
        final isVideo = post.type.name.toLowerCase() == 'video';
        final currentUserId = Supabase.instance.client.auth.currentUser?.id;
        final isMyPost = currentUserId == post.user.id;
        final mediaUrl = isVideo ? post.thumbnailUrl : post.mediaUrl;

        return GestureDetector(
          onTap: () {
            debugPrint('👤 PROFILE POST ID = ${post.id}');
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PostThemeDetailScreen(postId: post.id),
              ),
            );
          },
          onLongPress: isMyPost ? () => _showDeleteDialog(context, ref, post.id) : null,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Image/Thumbnail
              Container(
                color: colorScheme.surface,
                child: mediaUrl.isNotEmpty
                    ? Image.network(
                        mediaUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Icon(
                            isVideo ? Icons.videocam : Icons.broken_image,
                            color: IndiagramTheme.textSoft,
                          );
                        },
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return const Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          );
                        },
                      )
                    : Center(
                        child: Icon(
                          isVideo ? Icons.videocam : Icons.image_not_supported,
                          color: IndiagramTheme.textSoft,
                        ),
                      ),
              ),

              // Video indicator overlay (Instagram-style for reels in grid)
              if (isVideo)
                Positioned(
                  right: 6,
                  top: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: colorScheme.scrim.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.play_arrow,
                      color: IndiagramTheme.textMain,
                      size: 18,
                    ),
                  ),
                ),

              // Delete button (top right) - only show for own posts
              if (isMyPost)
                Positioned(
                  top: 4,
                  left: 4,
                  child: GestureDetector(
                    onTap: () => _showDeleteDialog(context, ref, post.id),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: colorScheme.scrim.withValues(alpha: 0.6),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.delete_outline,
                        color: IndiagramTheme.textMain,
                        size: 18,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  /// Show delete confirmation dialog
  void _showDeleteDialog(BuildContext context, WidgetRef ref, String postId) {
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
              await _deletePost(context, ref, postId);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  /// Delete post from database and update UI
  Future<void> _deletePost(BuildContext context, WidgetRef ref, String postId) async {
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
      await deleteService.deletePost(postId);

      // Update central store (instant UI update)
      ref.read(postsProvider.notifier).deletePost(postId);

      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Post deleted successfully'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Failed to delete: $e'),
          ),
        );
      }
    }
  }
}

