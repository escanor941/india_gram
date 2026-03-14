import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

class FollowService {
  final SupabaseClient _client = SupabaseConfig.client;

  /// Follow a user
  /// Inserts a record into the follows table
  /// The database trigger will automatically update followers_count and following_count
  Future<void> followUser(String targetUserId) async {
    final currentUserId = _client.auth.currentUser?.id;
    if (currentUserId == null) {
      throw Exception('User not authenticated');
    }

    if (currentUserId == targetUserId) {
      throw Exception('Cannot follow yourself');
    }

    try {
      await _client.from('followers').insert({
        'follower_id': currentUserId,
        'following_id': targetUserId,
      });
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        // Unique constraint violation - user is already following
        throw Exception('Already following this user');
      }
      rethrow;
    }
  }

  /// Unfollow a user
  /// Deletes the record from the follows table
  /// The database trigger will automatically update followers_count and following_count
  Future<void> unfollowUser(String targetUserId) async {
    final currentUserId = _client.auth.currentUser?.id;
    if (currentUserId == null) {
      throw Exception('User not authenticated');
    }

    await _client
        .from('followers')
        .delete()
        .eq('follower_id', currentUserId)
        .eq('following_id', targetUserId);
  }

  /// Check if current user is following the target user
  Future<bool> isFollowing(String targetUserId) async {
    final currentUserId = _client.auth.currentUser?.id;
    if (currentUserId == null) {
      return false;
    }

    try {
      final response = await _client
          .from('followers')
          .select('follower_id')
          .eq('follower_id', currentUserId)
          .eq('following_id', targetUserId)
          .maybeSingle();

      return response != null;
    } catch (e) {
      return false;
    }
  }

  /// Get followers count for a user
  Future<int> getFollowersCount(String userId) async {
    try {
      final response = await _client
          .from('profiles')
          .select('followers_count')
          .eq('id', userId)
          .single();

      return response['followers_count'] as int? ?? 0;
    } catch (e) {
      return 0;
    }
  }

  /// Get following count for a user
  Future<int> getFollowingCount(String userId) async {
    try {
      final response = await _client
          .from('profiles')
          .select('following_count')
          .eq('id', userId)
          .single();

      return response['following_count'] as int? ?? 0;
    } catch (e) {
      return 0;
    }
  }

  /// Get list of user IDs that the current user is following
  Future<List<String>> getFollowingUserIds() async {
    final currentUserId = _client.auth.currentUser?.id;
    if (currentUserId == null) {
      return [];
    }

    try {
      final response = await _client
          .from('followers')
          .select('following_id')
          .eq('follower_id', currentUserId);

      return (response as List<dynamic>)
          .map((item) => item['following_id'] as String)
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Get list of user IDs that are following the current user
  Future<List<String>> getFollowersUserIds() async {
    final currentUserId = _client.auth.currentUser?.id;
    if (currentUserId == null) {
      return [];
    }

    try {
      final response = await _client
          .from('followers')
          .select('follower_id')
          .eq('following_id', currentUserId);

      return (response as List<dynamic>)
          .map((item) => item['follower_id'] as String)
          .toList();
    } catch (e) {
      return [];
    }
  }
}
