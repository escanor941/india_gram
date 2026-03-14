import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import 'follow_service_v2.dart';

/// Follow Service - handles all follow/unfollow operations
/// 
/// Operations:
/// - Follow a user
/// - Unfollow a user
/// - Check if following
/// - Get follower/following counts
/// - Get list of followers
/// - Get list of following
class FollowService {
  final SupabaseClient _supabase = SupabaseConfig.client;
  final FollowServiceV2 _followServiceV2 = FollowServiceV2();

  /// Get follower and following counts for ANY profile (own or other)
  /// 
  /// ✅ UNIFIED: Same logic for own profile + other profiles
  /// ✅ CORRECT: Uses select() with count query
  /// 
  /// Returns map with 'followers' and 'following' keys
  /// 
  Future<Map<String, int>> getFollowStats(String profileId) async {
    try {
      // Get followers count
      final followersRes = await _supabase
          .from('followers')
          .select('*')
          .eq('following_id', profileId)
          .eq('status', 'approved')
          .count(CountOption.exact);

      // Get following count
      final followingRes = await _supabase
          .from('followers')
          .select('*')
          .eq('follower_id', profileId)
          .eq('status', 'approved')
          .count(CountOption.exact);

      return {
        'followers': followersRes.count,
        'following': followingRes.count,
      };
    } catch (e) {
      throw Exception('Failed to get follow stats: $e');
    }
  }

  /// Get current user's profiles.id (NOT auth.uid)
  /// 
  /// This MUST be used for all follow-related queries
  /// auth.uid() != profiles.id
  /// 
  Future<String?> getCurrentUserProfileId() async {
    final userId = SupabaseConfig.currentUserId;
    if (userId == null) return null;

    try {
      final response = await _supabase
          .from('profiles')
          .select('id')
          .eq('id', userId)
          .single();
      
      return response['id'] as String?;
    } catch (e) {
      return null;
    }
  }

  /// Follow a user
  /// 
  /// Throws if:
  /// - Trying to follow self
  /// - Already following (duplicate)
  /// - User not authenticated
  /// - Network error
  /// ✅ CRITICAL: Uses profiles.id (NOT auth.uid)
  Future<void> followUser(String userIdToFollow) async {
    // Delegate to V2 so status is correct (pending/approved) and notifications are sent
    await _followServiceV2.followUser(userIdToFollow);
  }

  /// Unfollow a user
  /// 
  /// Throws if:
  /// - User not authenticated
  /// - Network error
  /// ✅ CRITICAL: Uses profiles.id (NOT auth.uid)
  Future<void> unfollowUser(String userIdToUnfollow) async {
    await _followServiceV2.unfollowUser(userIdToUnfollow);
  }

  /// Check if current user follows another user
  /// 
  /// Returns true if following, false otherwise
  /// ✅ CRITICAL: Uses profiles.id (NOT auth.uid)
  Future<bool> isFollowing(String userId) async {
    final currentUserId = SupabaseConfig.currentUserId;
    
    if (currentUserId == null) {
      return false;
    }

    // ✅ Get current user's profiles.id (NOT auth.uid)
    final profileId = await getCurrentUserProfileId();
    if (profileId == null) {
      return false;
    }

    try {
      final response = await _supabase
          .from('followers')
          .select('status')
          .eq('follower_id', profileId)
          .eq('following_id', userId)
          .maybeSingle();

      return response != null && response['status'] == 'approved';
    } catch (e) {
      throw Exception('Failed to check follow status: $e');
    }
  }

  /// Toggle follow status (follow if not following, unfollow if following)
  /// 
  /// Returns true if now following, false if now unfollowing
  Future<bool> toggleFollow(String userId) async {
    final isCurrentlyFollowing = await isFollowing(userId);
    
    if (isCurrentlyFollowing) {
      await unfollowUser(userId);
      return false; // Now unfollowing
    } else {
      await followUser(userId);
      return true; // Now following
    }
  }

  /// Get follower count for a user
  /// 
  /// Uses the denormalized count field on profiles table for performance
  Future<int> getFollowerCount(String userId) async {
    try {
      final response = await _supabase
          .from('profiles')
          .select('followers_count')
          .eq('id', userId)
          .single();

      return (response['followers_count'] as int?) ?? 0;
    } catch (e) {
      throw Exception('Failed to get follower count: $e');
    }
  }

  /// Get following count for a user
  /// 
  /// Uses the denormalized count field on profiles table for performance
  Future<int> getFollowingCount(String userId) async {
    try {
      final response = await _supabase
          .from('profiles')
          .select('following_count')
          .eq('id', userId)
          .single();

      return (response['following_count'] as int?) ?? 0;
    } catch (e) {
      throw Exception('Failed to get following count: $e');
    }
  }

  /// Get list of followers for a user
  /// 
  /// Returns list of profiles that follow the given user
  Future<List<Map<String, dynamic>>> getFollowers(
    String userId, {
    int limit = 50,
  }) async {
    try {
      final response = await _supabase
          .from('followers')
          .select('''
            id,
            created_at,
            profiles:follower_id(
              id,
              username,
              profile_photo_url
            )
          ''')
          .eq('following_id', userId)
          .order('created_at', ascending: false)
          .limit(limit);

      return List<Map<String, dynamic>>.from(response as List);
    } catch (e) {
      throw Exception('Failed to get followers: $e');
    }
  }

  /// Get list of users that someone is following
  /// 
  /// Returns list of profiles that the given user follows
  Future<List<Map<String, dynamic>>> getFollowing(
    String userId, {
    int limit = 50,
  }) async {
    try {
      final response = await _supabase
          .from('followers')
          .select('''
            id,
            created_at,
            profiles:following_id(
              id,
              username,
              profile_photo_url
            )
          ''')
          .eq('follower_id', userId)
          .order('created_at', ascending: false)
          .limit(limit);

      return List<Map<String, dynamic>>.from(response as List);
    } catch (e) {
      throw Exception('Failed to get following: $e');
    }
  }

  /// Check if a follow relationship exists (for any two users)
  /// 
  /// Useful for non-authenticated contexts or checking relationships
  /// between other users
  Future<bool> doesUserFollowUser({
    required String followerId,
    required String followingId,
  }) async {
    try {
      final response = await _supabase
          .from('followers')
          .select()
          .eq('follower_id', followerId)
          .eq('following_id', followingId)
          .maybeSingle();

      return response != null;
    } catch (e) {
      throw Exception('Failed to check follow relationship: $e');
    }
  }
}
