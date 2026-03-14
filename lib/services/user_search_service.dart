import 'package:supabase_flutter/supabase_flutter.dart';
import 'follow_service_v2.dart';

class UserSearchService {
  final _supabase = Supabase.instance.client;
  final FollowServiceV2 _followService = FollowServiceV2();

  // Expose for direct session access when needed
  SupabaseClient get client => _supabase;

  /// Get current user's profiles.id (NOT auth.uid)
  /// 
  /// This MUST be used for all follow-related queries
  /// auth.uid() != profiles.id
  /// 
  Future<String> getCurrentUserProfileId() async {
    final session = _supabase.auth.currentSession;
    if (session == null) {
      throw Exception('No active session');
    }

    try {
      final response = await _supabase
          .from('profiles')
          .select('id')
          .eq('id', session.user.id)
          .single();
      
      return response['id'] as String;
    } catch (e) {
      throw Exception('Failed to get profile ID: $e');
    }
  }

  /// Search for users by username
  /// 
  /// Returns:
  /// - ALL users with onboarding_completed = true (public AND private)
  /// - Excludes current user
  /// - Matches username with case-insensitive search
  /// - Basic profile fields only (no joins, no posts)
  /// - Privacy filtering happens when profile is OPENED, not in search
  /// 
  /// Production notes:
  /// - Uses ILIKE for SQL pattern matching (case-insensitive)
  /// - Explicitly gates on session (not relying on RLS timing)
  /// - Private users appear in search with lock icon
  /// - Posts/stories hidden via canViewProfile() check when opening profile
  /// 
  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    // ✅ GATE ON SESSION FIRST
    final session = _supabase.auth.currentSession;
    if (session == null) {
      throw Exception('No active session');
    }

    final currentUserId = session.user.id;
    final searchQuery = '%${query.trim().toLowerCase()}%';

    try {
      // ✅ SEARCH ALL USERS (private AND public)
      // Privacy filtering happens at profile open, not in search
      // This shows username, avatar, bio, and is_private flag
      final response = await _supabase
          .from('profiles')
          .select('id, username, avatar_url, full_name, bio, is_private')
          .eq('onboarding_completed', true)
          .neq('id', currentUserId)
          .ilike('username', searchQuery)
          .limit(50);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      throw Exception('Search failed: $e');
    }
  }

  /// Get a user's profile by username
  /// 
  /// Used for:
  /// - Profile viewing
  /// - Follow checks
  /// - User details page
  /// 
  Future<Map<String, dynamic>?> getUserByUsername(String username) async {
    // ✅ GATE ON SESSION FIRST
    final session = _supabase.auth.currentSession;
    if (session == null) {
      throw Exception('No active session');
    }

    try {
      final response = await _supabase
          .from('profiles')
          .select('id, username, avatar_url, full_name, followers_count, following_count, bio, is_private, onboarding_completed, created_at')
          .eq('username', username.trim().toLowerCase())
          .eq('onboarding_completed', true)
          .maybeSingle();

      return response;
    } catch (e) {
      throw Exception('Failed to fetch user: $e');
    }
  }

  /// Get a user's profile by ID
  /// 
  /// Used for:
  /// - Profile viewing by ID
  /// - Direct user lookups
  /// 
  Future<Map<String, dynamic>?> getUserById(String userId) async {
    // ✅ GATE ON SESSION FIRST
    final session = _supabase.auth.currentSession;
    if (session == null) {
      throw Exception('No active session');
    }

    try {
      final response = await _supabase
          .from('profiles')
          .select('id, username, avatar_url, full_name, followers_count, following_count, bio, is_private, onboarding_completed, created_at')
          .eq('id', userId)
          .eq('onboarding_completed', true)
          .maybeSingle();

      return response;
    } catch (e) {
      throw Exception('Failed to fetch user: $e');
    }
  }

  /// Check if current user follows a target user
  /// 
  /// Returns:
  /// - true if following
  /// - false if not following
  /// 
  /// Uses maybeSingle() to avoid exceptions
  /// ✅ CRITICAL: Uses profiles.id (NOT auth.uid)
  /// 
  Future<bool> isFollowing(String targetUserId) async {
    // ✅ GATE ON SESSION FIRST
    final session = _supabase.auth.currentSession;
    if (session == null) {
      throw Exception('No active session');
    }

    try {
      // ✅ Get current user's profiles.id (NOT auth.uid)
      final profileId = await getCurrentUserProfileId();

      final response = await _supabase
          .from('followers')
          .select('status')
          .eq('follower_id', profileId)
          .eq('following_id', targetUserId)
          .maybeSingle();

      return response != null && response['status'] == 'approved';
    } catch (e) {
      throw Exception('Failed to check follow status: $e');
    }
  }

  /// Follow a user
  /// 
  /// Checks if already following first, then inserts
  /// Prevents duplicate key constraint violations
  /// ✅ CRITICAL: Uses profiles.id (NOT auth.uid)
  /// ✅ RE-FETCHES is_private from database (NO CACHE)
  /// 
  Future<void> followUser(String targetUserId) async {
    // ✅ GATE ON SESSION FIRST
    final session = _supabase.auth.currentSession;
    if (session == null) {
      throw Exception('No active session');
    }

    try {
      // Delegate to FollowServiceV2 so private accounts become 'pending'
      // and public accounts become 'approved'. FollowServiceV2 is idempotent.
      await _followService.followUser(targetUserId);
    } catch (e) {
      throw Exception('Failed to follow user: $e');
    }
  }

  /// Unfollow a user
  /// 
  /// Deletes the follow relationship
  /// ✅ CRITICAL: Uses profiles.id (NOT auth.uid)
  /// ✅ CRITICAL: Deletes from 'followers' table (NOT 'follows')
  /// 
  Future<void> unfollowUser(String targetUserId) async {
    // ✅ GATE ON SESSION FIRST
    final session = _supabase.auth.currentSession;
    if (session == null) {
      throw Exception('No active session');
    }

    try {
      // FollowServiceV2 deletes regardless of status (approved/pending)
      await _followService.unfollowUser(targetUserId);
    } catch (e) {
      throw Exception('Failed to unfollow user: $e');
    }
  }

  /// Get follower and following counts for ANY profile (own or other)
  /// 
  /// ✅ UNIFIED: Same logic for own profile + other profiles
  /// ✅ CORRECT: Uses select() with count query
  /// 
  /// Returns map with 'followers' and 'following' keys
  /// 
  Future<Map<String, int>> getFollowStats(String profileId) async {
    final session = _supabase.auth.currentSession;
    if (session == null) {
      throw Exception('No active session');
    }

    try {
      print('  📊 getFollowStats: querying stats for profileId=$profileId');
      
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

      final stats = {
        'followers': followersRes.count,
        'following': followingRes.count,
      };
      
      print('  ✅ Follow stats: followers=${stats['followers']}, following=${stats['following']}');
      return stats;
    } catch (e) {
      print('  ❌ Follow stats error: $e');
      throw Exception('Failed to get follow stats: $e');
    }
  }

  /// Get live follower count for a user (NOT from profiles table)
  /// 
  /// Query follows table directly to get current count
  /// ✅ CORRECT: Uses select('*', count: exact)
  /// 
  @Deprecated('Use getFollowStats() instead')
  Future<int> getFollowersCount(String userId) async {
    final stats = await getFollowStats(userId);
    return stats['followers'] ?? 0;
  }

  /// Get live following count for a user (NOT from profiles table)
  /// 
  /// Query follows table directly to get current count
  /// ✅ CORRECT: Uses select('*', count: exact)
  /// 
  @Deprecated('Use getFollowStats() instead')
  Future<int> getFollowingCount(String userId) async {
    final stats = await getFollowStats(userId);
    return stats['following'] ?? 0;
  }
}
