import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

/// Feed Service using RPC (RECOMMENDED APPROACH)
/// 
/// This is the BEST way to fetch the home feed:
/// ✅ Faster - Single database call
/// ✅ Safer - RLS policies apply
/// ✅ Works with followers - Shows approved followed users' posts
/// ✅ Scalable - Handles thousands of followers
///
/// Uses the `get_home_feed` RPC function created in Supabase.
/// 
/// Fetches:
/// - ✅ Your own posts
/// - ✅ Posts from users you follow (if status = 'approved')
/// - ✅ Ordered by creation date (newest first)
class FeedServiceRPC {
  final SupabaseClient _supabase = SupabaseConfig.client;

  /// Load home feed using RPC
  /// 
  /// Returns posts from your followed users + your own posts
  /// 
  /// Example:
  /// ```dart
  /// final feed = await feedService.loadHomeFeed();
  /// // Returns List of posts with username and avatar_url
  /// ```
  Future<List<Map<String, dynamic>>> loadHomeFeed({
    int limit = 20,
  }) async {
    try {
      final myId = SupabaseConfig.currentUserId;
      
      if (myId == null) {
        throw Exception('User not authenticated');
      }

      // Call the RPC function
      final res = await _supabase.rpc(
        'get_home_feed',
        params: {
          'uid': myId,
          'p_limit': limit,
        },
      );

      // Convert to List<Map>
      if (res == null) {
        return [];
      }

      return List<Map<String, dynamic>>.from(res);
    } catch (e) {
      debugPrint('❌ Failed to load home feed: $e');
      rethrow;
    }
  }

  /// Load home feed with pagination
  /// 
  /// For infinite scroll, track the last created_at timestamp
  /// and pass it as `lastCursor`
  /// 
  /// Example:
  /// ```dart
  /// DateTime lastCursor = DateTime.now();
  /// 
  /// // Load first page
  /// var posts = await feedService.loadHomeFeedPaginated(limit: 20);
  /// lastCursor = DateTime.parse(posts.last['created_at']);
  /// 
  /// // Load next page
  /// posts = await feedService.loadHomeFeedPaginated(
  ///   limit: 20,
  ///   lastCursor: lastCursor,
  /// );
  /// ```
  Future<List<Map<String, dynamic>>> loadHomeFeedPaginated({
    int limit = 20,
    DateTime? lastCursor,
  }) async {
    try {
      final myId = SupabaseConfig.currentUserId;
      
      if (myId == null) {
        throw Exception('User not authenticated');
      }

      // For now, use the basic RPC (pagination in next version)
      // TODO: Update get_home_feed RPC to support pagination with lastCursor
      final res = await _supabase.rpc(
        'get_home_feed',
        params: {
          'uid': myId,
          'p_limit': limit,
        },
      );

      if (res == null) {
        return [];
      }

      return List<Map<String, dynamic>>.from(res);
    } catch (e) {
      debugPrint('❌ Failed to load paginated feed: $e');
      rethrow;
    }
  }
}

// Helper extension for debugging
extension FeedDebug on List<Map<String, dynamic>> {
  /// Print feed summary for debugging
  void printSummary() {
    debugPrint('📰 Feed Summary:');
    debugPrint('  Total posts: $length');
    for (var i = 0; i < length && i < 3; i++) {
      final post = this[i];
      debugPrint('  [$i] ${post['username']} - ${post['caption']?.substring(0, 30)}...');
    }
  }
}
