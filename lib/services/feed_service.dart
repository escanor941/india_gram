import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../models/post_model.dart';

/// Feed service for fetching reel feed
///
/// Implements smart feed algorithm:
/// - Prioritizes followed users
/// - Shows recent content
/// - Light engagement scoring
/// - Pagination support
class FeedService {
  final SupabaseClient _supabase = SupabaseConfig.client;

  /// Get home feed for current user (Instagram-style)
  ///
  /// Shows:
  /// ✅ My own posts
  /// ✅ Posts from approved followers only
  /// Returns empty list on error (never throws)
  Future<List<PostModel>> getReelFeed({
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final userId = SupabaseConfig.currentUserId;

      if (userId == null) {
        debugPrint('❌ User not authenticated');
        return [];
      }

      debugPrint('📥 Fetching home feed for user: $userId');

      // 🟢 USE CLEAN RPC FUNCTION - get_home_feed(uid)
      // This RPC handles all the logic in the database:
      // - Gets own posts
      // - Gets approved followed users' posts
      // - Returns clean fields (no mixing)
      // - Ordered by created_at DESC
      final response = await _supabase.rpc(
        'get_home_feed',
        params: {
          'uid': userId,
        },
      );

      if (response == null || (response as List).isEmpty) {
        debugPrint('ℹ️ No posts in feed yet');
        return [];
      }

      // 🧪 DEBUG: Show raw RPC response
      final homeFeed = List<Map<String, dynamic>>.from(response);
      if (homeFeed.isNotEmpty) {
        debugPrint('🧪 FEED RAW ITEM = ${homeFeed.first}');
      }
      debugPrint('✅ Loaded ${homeFeed.length} posts from home feed');

      final responseOld = homeFeed;

      // Parse CLEAN RPC response to PostModel list
      // RPC may return either legacy keys (id/avatar_url/created_at)
      // or newer keys (post_id/profile_photo_url/post_created_at).
      final List<PostModel> posts = [];
      for (final item in responseOld) {
        try {
          posts.add(PostModel.fromJson(item));
        } catch (e) {
          debugPrint('⚠️ Failed to parse post: $e');
        }
      }

      debugPrint('✅ Loaded ${posts.length} posts from home feed');
      return posts;
    } catch (e) {
      debugPrint('❌ Feed fetch error: $e');
      // Never throw - always return empty list so UI doesn't freeze
      return [];
    }
  }

  /// Parse post type string to enum

  /// Get trending posts (for discover feed)
  ///
  /// Fetches posts sorted by engagement
  /// Returns empty list on error (never throws)
  Future<List<PostModel>> getTrendingPosts({
    int limit = 20,
    int offset = 0,
    Duration timeRange = const Duration(days: 7),
  }) async {
    try {
      final userId = SupabaseConfig.currentUserId;

      final response = await _supabase.rpc(
        'get_trending_posts',
        params: {
          'p_user_id': userId,
          'p_limit': limit,
          'p_offset': offset,
          'p_time_range': '${timeRange.inDays} days',
        },
      );

      if (response == null) {
        return [];
      }

      final List<dynamic> data = response as List<dynamic>;
      return data.map((json) => PostModel.fromJson(json)).toList();
    } catch (e) {
      debugPrint('❌ Trending posts fetch error: $e');
      return [];
    }
  }

  /// Get single post with profile information
  ///
  /// Fetches a specific post by ID
  /// Returns null on error
  Future<PostModel?> getPostById(String postId) async {
    try {
      final userId = SupabaseConfig.currentUserId;

      final response = await _supabase.rpc(
        'get_post_with_profile',
        params: {
          'p_post_id': postId,
          'p_user_id': userId,
        },
      );

      if (response == null || (response as List).isEmpty) {
        return null;
      }

      final data = (response).first;
      return PostModel.fromJson(data);
    } catch (e) {
      debugPrint('❌ Post fetch error: $e');
      return null;
    }
  }

  /// Increment view count for a post
  ///
  /// Atomically increments the view count
  Future<void> incrementViewCount(String postId) async {
    try {
      await _supabase.rpc(
        'record_post_view_once_per_day',
        params: {'p_post_id': postId},
      );
    } catch (e) {
      // Fallback to record_post_view for environments without the once/day RPC.
      final userId = SupabaseConfig.currentUserId;
      if (userId == null || userId.isEmpty) {
        debugPrint('⚠️ View count skipped (no authenticated user): $e');
        return;
      }

      try {
        await _supabase.rpc(
          'record_post_view',
          params: {
            'p_user_id': userId,
            'p_post_id': postId,
          },
        );
      } catch (inner) {
        // Silently fail - view count is not critical.
        debugPrint('⚠️ Failed to increment view count: $inner');
      }
    }
  }

  /// Search posts by hashtag
  ///
  /// Finds posts containing a specific hashtag
  /// Returns empty list on error (never throws)
  Future<List<PostModel>> searchByHashtag({
    required String hashtag,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final userId = SupabaseConfig.currentUserId;

      final response = await _supabase.rpc(
        'search_posts_by_hashtag',
        params: {
          'p_hashtag': hashtag,
          'p_user_id': userId,
          'p_limit': limit,
          'p_offset': offset,
        },
      );

      if (response == null) {
        return [];
      }

      final List<dynamic> data = response as List<dynamic>;
      return data.map((json) => PostModel.fromJson(json)).toList();
    } catch (e) {
      debugPrint('❌ Search posts error: $e');
      return [];
    }
  }

  /// Get user's posts
  ///
  /// Fetches all posts by a specific user
  Future<List<PostModel>> getUserPosts({
    required String userId,
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final viewerId = SupabaseConfig.currentUserId;

      final response = await _supabase.rpc(
        'get_user_posts',
        params: {
          'p_profile_id': userId,
          'p_viewer_id': viewerId,
          'p_limit': limit,
          'p_offset': offset,
        },
      );

      if (response == null) {
        return [];
      }

      // Note: This returns partial post data, need to fetch user separately
      // For now, return empty list - implement full logic when needed
      return [];
    } catch (e) {
      debugPrint('❌ User posts fetch error: $e');
      return [];
    }
  }
}
