import 'package:supabase_flutter/supabase_flutter.dart';
import 'follow_service_v2.dart';

class SuggestedUsersService {
  final _supabase = Supabase.instance.client;
  final FollowServiceV2 _followService = FollowServiceV2();

  /// Fetch suggested users (real, completed onboarding, not self, not already followed)
  Future<List<Map<String, dynamic>>> fetchSuggestedUsers() async {
    // ✅ ALWAYS gate on session first
    final session = _supabase.auth.currentSession;
    if (session == null) {
      throw Exception('No active session');
    }

    final userId = session.user.id;

    // Get users already followed by current user
    final following = await _supabase
        .from('followers')
        .select('following_id')
        .eq('follower_id', userId);

    final followingIds = (following as List)
        .map((row) => row['following_id'] as String)
        .toList();

    // Get suggested users: completed onboarding, not self, not already followed
    final response = await _supabase
        .from('profiles')
        .select('id, username, avatar_url')
        .eq('onboarding_completed', true)
        .neq('id', userId)
        .limit(20);

    // Filter out already followed users
    final suggested = (response as List)
        .where((user) => !followingIds.contains(user['id']))
        .map((e) => e as Map<String, dynamic>)
        .toList();

    return suggested;
  }

  /// Follow a user
  Future<void> followUser(String targetUserId) async {
    // ✅ ALWAYS gate on session first
    final session = _supabase.auth.currentSession;
    if (session == null) {
      throw Exception('No active session');
    }

    // Status-aware follow (pending for private, approved for public)
    await _followService.followUser(targetUserId);
  }
}
