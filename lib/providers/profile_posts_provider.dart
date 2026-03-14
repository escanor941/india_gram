import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/post_model.dart';
import '../models/user_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

/// Profile Posts Provider - Manages posts for a specific user's profile
/// Automatically syncs when posts are added/deleted

final profilePostsNotifierProvider = 
    StateNotifierProvider.family<ProfilePostsNotifier, List<PostModel>, String>((ref, profileId) {
  return ProfilePostsNotifier(profileId);
});

class ProfilePostsNotifier extends StateNotifier<List<PostModel>> {
  final String profileId;

  ProfilePostsNotifier(this.profileId) : super([]) {
    _loadPosts();
  }

  Future<void> _loadPosts() async {
    try {
      debugPrint('📥 Loading posts for profile: $profileId');
      
      // ✅ FIXED: Simple query without nested select to avoid join issues
      final response = await Supabase.instance.client
          .from('posts')
          .select()
          .eq('user_id', profileId)
          .order('created_at', ascending: false);

      debugPrint('📭 Query response: ${response.runtimeType}, length: ${response.length}');

      if (response.isEmpty) {
        state = [];
        debugPrint('📭 No posts found for profile');
        return;
      }

      // Fetch user data once
      final userResponse = await Supabase.instance.client
          .from('users')
          .select()
          .eq('id', profileId)
          .single();

      final user = UserModel(
        id: profileId,
        username: userResponse['username'] as String? ?? 'Unknown',
        displayName: userResponse['full_name'] as String? ?? '',
        profileImageUrl: userResponse['avatar_url'] as String? ?? '',
      );

      final posts = <PostModel>[];
      for (final postData in response) {
        try {
          final post = PostModel(
            id: postData['id'] as String,
            user: user,
            type: _parsePostType(postData['post_type'] as String),
            mediaUrl: postData['media_url'] as String? ?? '',
            thumbnailUrl: postData['thumbnail_url'] as String? ?? '',
            caption: postData['caption'] as String? ?? '',
            hashtags: (postData['hashtags'] as List<dynamic>?)?.cast<String>() ?? [],
            audioName: postData['audio_name'] as String? ?? 'Original Audio',
            likesCount: postData['likes_count'] as int? ?? 0,
            commentsCount: postData['comments_count'] as int? ?? 0,
            sharesCount: postData['shares_count'] as int? ?? 0,
            viewsCount: postData['views_count'] as int? ?? 0,
            isLiked: false,
            createdAt: DateTime.parse(postData['created_at'] as String),
            aspectRatio: (postData['aspect_ratio'] as num?)?.toDouble() ?? 9 / 16,
          );
          posts.add(post);
        } catch (e) {
          debugPrint('⚠️ Failed to parse post: $e');
        }
      }
      
      state = posts;
      debugPrint('✅ Loaded ${posts.length} posts for profile $profileId');
    } catch (e) {
      debugPrint('❌ Error loading profile posts: $e');
      state = [];
    }
  }

  PostType _parsePostType(String type) {
    switch (type.toLowerCase()) {
      case 'video':
        return PostType.video;
      case 'image':
        return PostType.image;
      case 'text':
        return PostType.text;
      default:
        return PostType.image;
    }
  }

  /// Add a post to the profile (optimistic update)
  void addPost(PostModel post) {
    if (post.user.id == profileId) {
      state = [post, ...state];
      debugPrint('✅ Post added to profile posts: ${post.id}');
    }
  }

  /// Remove a post from the profile
  void removePost(String postId) {
    state = state.where((p) => p.id != postId).toList();
    debugPrint('✅ Post removed from profile posts: $postId');
  }

  /// Refresh posts from database
  Future<void> refresh() async {
    await _loadPosts();
  }
}
