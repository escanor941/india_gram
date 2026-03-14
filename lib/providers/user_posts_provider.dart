import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/supabase_config.dart';

/// 📋 USER POSTS PROVIDER - Loads posts for a specific user ID
/// Single source of truth for all user posts (home feed AND profile)
/// 
/// Returns List<Map<String, dynamic>> - SAME FORMAT as postsProvider for consistency
class UserPostsNotifier extends StateNotifier<List<Map<String, dynamic>>> {
  UserPostsNotifier() : super([]);

  /// Load posts for a specific user
  Future<void> loadUserPosts(String userId) async {
    try {
      final currentUserId = SupabaseConfig.currentUserId;
      if (currentUserId == null) {
        state = [];
        return;
      }

      final supabase = SupabaseConfig.client;

      // 🔥 Get all posts for this user
      final res = await supabase
          .from('posts')
          .select()
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      if (res.isEmpty) {
        state = [];
        return;
      }

      // ✅ Convert to Map format and check like status for current user
      final posts = <Map<String, dynamic>>[];
      for (final postData in res) {
        final postId = postData['id'] as String;

        // Check if current user liked this post
        final likeRes = await supabase
            .from('likes')
            .select('post_id')
            .eq('post_id', postId)
            .eq('user_id', currentUserId)
            .maybeSingle();

        posts.add({
          'id': postId,
          'user_id': postData['user_id'],
          'post_type': postData['post_type'],
          'caption': postData['caption'],
          'media_url': postData['media_url'],
          'likes_count': postData['likes_count'] ?? 0,
          'comments_count': postData['comments_count'] ?? 0,
          'views_count': postData['views_count'] ?? 0,
          'created_at': postData['created_at'],
          'is_liked': likeRes != null,  // ✅ Actual like status
          'profiles': {
            'username': postData['username'] ?? 'Unknown',
            'profile_photo_url': postData['profile_photo_url'] ?? '',
            'is_verified': postData['is_verified'] ?? false,
          },
        });
      }

      state = posts;
      print('✅ [UserPosts] Loaded ${posts.length} posts for user: $userId');
    } catch (e) {
      print('❌ [UserPosts] Error loading posts: $e');
      state = [];
    }
  }

  /// Update a post in this user's posts
  void updatePost(String postId, Map<String, dynamic> updates) {
    final index = state.indexWhere((p) => p['id'] == postId);
    if (index == -1) return;

    final post = state[index];
    state = [
      ...state.sublist(0, index),
      {...post, ...updates},
      ...state.sublist(index + 1),
    ];
    print('🔄 [UserPosts] Updated post: $postId');
  }

  /// Clear posts for this user
  void clear() {
    state = [];
  }
}

/// 📋 USER POSTS PROVIDER - Watch posts for a specific user
final userPostsProvider =
    StateNotifierProvider<UserPostsNotifier, List<Map<String, dynamic>>>((ref) {
  return UserPostsNotifier();
});
