import 'package:supabase_flutter/supabase_flutter.dart';

class PeopleToFollowService {
  final _supabase = Supabase.instance.client;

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

  /// Fetch people to follow (profiles not yet followed by current user)
  /// 
  /// Returns:
  /// - Profiles with onboarding_completed = true
  /// - Excludes current user
  /// - Excludes already-followed users
  /// - Limited to 50 results
  /// 
  /// ✅ CRITICAL: Uses profiles.id (NOT auth.uid) for follow queries
  /// RLS-safe: Uses session gate + only fetches public completed profiles
  Future<List<Map<String, dynamic>>> fetchPeopleToFollow() async {
    // ✅ GATE 1: Check session
    final session = _supabase.auth.currentSession;
    if (session == null) {
      throw Exception('No active session');
    }

    // ✅ Get current user's profiles.id (NOT auth.uid)
    final currentUserId = await getCurrentUserProfileId();

    try {
      // Step 1: Get list of users already followed by current user
      final followingList = await _supabase
          .from('followers')
          .select('following_id')
          .eq('follower_id', currentUserId);

      // Extract the IDs into a list
      final followingIds =
          List<String>.from(followingList.map((f) => f['following_id']));

      // Step 2: Fetch profiles not in the following list
      var query = _supabase
          .from('profiles')
          .select(
              'id, username, full_name, avatar_url, bio, followers_count, following_count, onboarding_completed, created_at')
          .eq('onboarding_completed', true)
          .neq('id', session.user.id); // Exclude auth.uid for safety

      // Exclude already-followed users
      if (followingIds.isNotEmpty) {
        query = query.not('id', 'in', '(${followingIds.map((id) => "'$id'").join(',')})');
      }

      final response =
          await query.order('created_at', ascending: false).limit(50);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      throw Exception('Failed to fetch people to follow: $e');
    }
  }

  /// Follow a user
  /// 
  /// Creates entry in follows table
  /// Updates following_count and followers_count
  /// ✅ CRITICAL: Uses profiles.id (NOT auth.uid)
  /// 
  Future<void> followUser(String userId) async {
    // ✅ GATE: Check session
    final session = _supabase.auth.currentSession;
    if (session == null) {
      throw Exception('No active session');
    }

    // ✅ Get current user's profiles.id (NOT auth.uid)
    final currentUserId = await getCurrentUserProfileId();

    try {
      // Check if relationship already exists (pending or approved)
      final existing = await _supabase
          .from('followers')
          .select('status')
          .eq('follower_id', currentUserId)
          .eq('following_id', userId)
          .maybeSingle();

      if (existing != null) {
        return;
      }

      // Determine privacy -> status
      final target = await _supabase
          .from('profiles')
          .select('is_private')
          .eq('id', userId)
          .maybeSingle();
      final bool isPrivate = target?['is_private'] == true;
      final status = isPrivate ? 'pending' : 'approved';

      await _supabase.from('followers').insert({
        'follower_id': currentUserId,
        'following_id': userId,
        'status': status,
        'created_at': DateTime.now().toIso8601String(),
      });

      // Only approved follows affect counters
      if (status == 'approved') {
        await _supabase.rpc('increment_followers', params: {'target_id': userId});
        await _supabase.rpc('increment_following', params: {'target_id': currentUserId});
      }
    } catch (e) {
      throw Exception('Failed to follow user: $e');
    }
  }

  /// Unfollow a user
  /// 
  /// Removes entry from follows table
  /// Updates following_count and followers_count
  /// ✅ CRITICAL: Uses profiles.id (NOT auth.uid)
  /// 
  Future<void> unfollowUser(String userId) async {
    // ✅ GATE: Check session
    final session = _supabase.auth.currentSession;
    if (session == null) {
      throw Exception('No active session');
    }

    // ✅ Get current user's profiles.id (NOT auth.uid)
    final currentUserId = await getCurrentUserProfileId();

    try {
      // Determine if this relationship was approved (pending should not affect counters)
      final existing = await _supabase
          .from('followers')
          .select('status')
          .eq('follower_id', currentUserId)
          .eq('following_id', userId)
          .maybeSingle();

      await _supabase
          .from('followers')
          .delete()
          .eq('follower_id', currentUserId)
          .eq('following_id', userId);

      if (existing != null && existing['status'] == 'approved') {
        await _supabase.rpc('decrement_followers', params: {'target_id': userId});
        await _supabase.rpc('decrement_following', params: {'target_id': currentUserId});
      }
    } catch (e) {
      throw Exception('Failed to unfollow user: $e');
    }
  }

  /// Check if current user follows a specific user
  /// 
  Future<bool> isFollowing(String userId) async {
    // ✅ GATE: Check session
    final session = _supabase.auth.currentSession;
    if (session == null) {
      return false;
    }

    final currentUserId = await getCurrentUserProfileId();

    try {
      final result = await _supabase
          .from('followers')
          .select('status')
          .eq('follower_id', currentUserId)
          .eq('following_id', userId)
          .maybeSingle();

      return result != null && result['status'] == 'approved';
    } catch (e) {
      return false;
    }
  }
}
