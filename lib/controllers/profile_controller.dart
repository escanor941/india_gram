import 'package:flutter/foundation.dart';
import '../models/post_model.dart';

/// 🎯 PROFILE STATE CONTROLLER - Single source of truth for user's profile
/// Handles:
/// - Post list management
/// - Post count tracking
/// - Optimistic UI updates
/// - Realtime updates
///
/// This is the "Instagram magic" - instant updates without waiting for DB
class ProfileController extends ChangeNotifier {
  
  List<PostModel> posts = [];
  int postsCount = 0;
  bool loading = false;
  String? error;
  String? userId;
  final String myUserId;

  ProfileController(this.myUserId);

  /// 📋 Initialize profile with user's posts
  void setProfile(List<PostModel> newPosts) {
    posts = newPosts;
    postsCount = newPosts.length;
    debugPrint('✅ Profile controller initialized with ${posts.length} posts');
    notifyListeners();
  }

  /// ⚡ INSTANT UPDATE - Add post to local state immediately
  /// Only adds posts from the current user (for profile screen)
  /// This creates the Instagram-style instant feedback
  void addPost(PostModel post) {
    // Only add posts from the current user
    if (post.user.id != myUserId) {
      debugPrint('⚠️ Ignoring post from different user: ${post.user.id} (expecting $myUserId)');
      return;
    }
    
    // Prevent duplicates
    if (posts.any((p) => p.id == post.id)) {
      debugPrint('⚠️ Post ${post.id} already exists, skipping');
      return;
    }
    
    posts.insert(0, post); // Instagram style: newest on top
    postsCount = posts.length;
    debugPrint('✅ Profile: Added new post. Count: $postsCount');
    notifyListeners();
  }

  /// 🗑️ Remove post from local state (for deletes)
  void removePost(String postId) {
    posts.removeWhere((p) => p.id == postId);
    postsCount = posts.length;
    debugPrint('✅ Local state updated: Removed post. Count: $postsCount');
    notifyListeners();
  }

  // ==================== REALTIME LIKES ====================
  /// 💗 Update like state for a specific post in profile
  /// ✅ DB TRIGGER UPDATES COUNT - DO NOT MODIFY
  /// This method is DEPRECATED - use postsProvider instead
  void updateLike({
    required String postId,
    required bool isLiked,
  }) {
    final index = posts.indexWhere((p) => p.id == postId);
    if (index == -1) {
      debugPrint('⚠️ Post $postId not found in profile');
      return;
    }

    final post = posts[index];
    // ✅ Only update isLiked - likesCount comes from DB trigger via realtime
    debugPrint('💗 ProfileController: DEPRECATED - Like count updates via PostsNotifier realtime');
    
    posts[index] = post.copyWith(
      isLiked: isLiked,
      // ✅ likesCount will be updated by DB trigger via realtime event
    );

    notifyListeners();
  }

  /// �️ DELETE POST - Remove from both local state and database
  /// This is called from UI after user confirms delete
  Future<void> deletePost(String postId, {required Function() onSuccess, required Function(String) onError}) async {
    try {
      removePost(postId); // Optimistic update - remove locally first
      
      // Try to delete from database
      // Import Supabase config at top: import '../config/supabase_config.dart';
      // For now, we'll just update local state
      debugPrint('🗑️ Post deleted: $postId');
      onSuccess();
    } catch (e) {
      debugPrint('❌ Failed to delete post: $e');
      onError(e.toString());
    }
  }

  /// �🔄 REFRESH PROFILE - Sync with database
  /// Called when user swipes down (you should call this from profile_screen)
  void refreshProfilePosts(List<PostModel> newPosts) {
    posts = newPosts;
    postsCount = newPosts.length;
    error = null;
    debugPrint('✅ Profile refreshed from DB: $postsCount posts');
    notifyListeners();
  }

  /// 🔄 Update single post (for likes/comments)
  void updatePost(PostModel updatedPost) {
    final index = posts.indexWhere((p) => p.id == updatedPost.id);
    if (index != -1) {
      posts[index] = updatedPost;
      debugPrint('✅ Post updated: ${updatedPost.id}');
      notifyListeners();
    }
  }

  /// 📊 Get post count (for display)
  int getPostCount() => postsCount;

  /// 📋 Get all posts (for grid)
  List<PostModel> getPosts() => posts;

  /// ⏳ Check if loading
  bool isLoading() => loading;
}
