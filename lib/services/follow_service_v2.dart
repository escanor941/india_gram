import 'dart:developer' as developer;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

class FollowServiceV2 {
  final SupabaseClient _client = SupabaseConfig.client;
  static const List<String> _notificationRecipientColumns = [
    'recipient_id',
    'receiver_id',
    'user_id',
  ];
  static const List<String> _notificationActorColumns = [
    'actor_id',
    'sender_id',
    'from_user_id',
    'user_id',
  ];

  bool _isMissingColumnError(PostgrestException error, String columnName) {
    final message =
        '${error.message} ${error.details ?? ''} ${error.hint ?? ''}'.toLowerCase();
    return error.code == '42703' ||
      error.code == 'PGRST204' ||
      message.contains('could not find') ||
        (message.contains(columnName.toLowerCase()) &&
        (message.contains('does not exist') ||
          message.contains('could not find')));
  }

  Future<T> _withNotificationRecipientColumn<T>(
    Future<T> Function(String recipientColumn) operation,
  ) async {
    PostgrestException? lastMissingColumnError;

    for (final column in _notificationRecipientColumns) {
      try {
        return await operation(column);
      } on PostgrestException catch (error) {
        if (_isMissingColumnError(error, column)) {
          lastMissingColumnError = error;
          continue;
        }
        rethrow;
      }
    }

    if (lastMissingColumnError != null) {
      throw lastMissingColumnError;
    }
    throw Exception('No compatible notification recipient column found.');
  }

  Future<void> _insertNotification({
    required String recipientId,
    required String actorId,
    required String type,
    String? postId,
  }) async {
    PostgrestException? lastMissingColumnError;

    for (final recipientColumn in _notificationRecipientColumns) {
      for (final actorColumn in _notificationActorColumns) {
        try {
          await _client.from('notifications').insert({
            recipientColumn: recipientId,
            actorColumn: actorId,
            'type': type,
            'is_read': false,
            if (postId != null) 'post_id': postId,
          });
          return;
        } on PostgrestException catch (error) {
          final isRecipientMissing =
              _isMissingColumnError(error, recipientColumn);
          final isActorMissing = _isMissingColumnError(error, actorColumn);
          if (isRecipientMissing || isActorMissing) {
            lastMissingColumnError = error;
            continue;
          }
          rethrow;
        }
      }
    }

    if (lastMissingColumnError != null) {
      throw lastMissingColumnError;
    }
    throw Exception('No compatible notification recipient/actor columns found.');
  }

  /// Follow a user with privacy support (Instagram-level)
  /// - Fetches target user's privacy setting
  /// - If target user is private, creates a 'pending' follow request
  /// - If target user is public, creates an 'approved' follow
  /// - Sends notification to target user
  /// 🔥 FOLLOWS EXACT INSTAGRAM RULES
  Future<void> followUser(String userId) async {
    final myId = _client.auth.currentUser!.id;

    if (myId == userId) {
      throw Exception('Cannot follow yourself');
    }

    print('🔵 FOLLOW USER CALLED');
    print('   myId: $myId');
    print('   targetUserId: $userId');

    // Get target user's privacy
    final profile = await _client
        .from('profiles')
        .select('is_private')
        .eq('id', userId)
        .maybeSingle();

    final bool isPrivate = profile?['is_private'] == true;
    final status = isPrivate ? 'pending' : 'approved';

    print('   isPrivate: $isPrivate');
    print('   status: $status');

    // 0️⃣ Idempotency: if a row already exists, don't insert/notify again
    final existing = await _client
        .from('followers')
      .select('status')
        .eq('follower_id', myId)
        .eq('following_id', userId)
        .maybeSingle();

    if (existing != null) {
      print('ℹ️  Follow already exists - skipping insert');
      print('   existingStatus: ${existing['status']}');
      return;
    }

    // 1️⃣ Insert follow record
    await _client.from('followers').insert({
      'follower_id': myId,
      'following_id': userId,
      // 🔥 Core rule: pending if private, approved if public
      'status': status,
    });

    print('✅ FOLLOW INSERT COMPLETE');
    print('   follower_id: $myId → following_id: $userId');
    print('   status: $status');

    // 2️⃣ Send notification to target user
    await _insertNotification(
      recipientId: userId,
      actorId: myId,
      type: isPrivate ? 'follow_request' : 'follow',
    );

    print('🔔 Notification sent: ${isPrivate ? 'follow_request' : 'follow'}');
  }

  /// Unfollow or cancel follow request
  /// Deletes the record from the followers table regardless of status
  /// ✅ ONLY DELETE - NO UPDATE
  Future<void> unfollowUser(String targetUserId) async {
    final currentUserId = _client.auth.currentUser?.id;
    if (currentUserId == null) {
      throw Exception('User not authenticated');
    }

    try {
      print('🗑️  DELETING follow record:');
      print('   follower_id: $currentUserId');
      print('   following_id: $targetUserId');
      
      final result = await _client
          .from('followers')
          .delete()
          .eq('follower_id', currentUserId)
          .eq('following_id', targetUserId);

      print('✅ DELETE RESULT: $result');
      print('✅ ROW DELETED - follow record is gone forever');
    } catch (e) {
      print('❌ ERROR DELETING: $e');
      rethrow;
    }
  }

  /// Remove follower / Cancel request (Instagram-level)
  /// All of them = DELETE (no status change, no soft delete)
  /// 🔥 INSTAGRAM RULE: Remove = Delete, always delete
  Future<void> removeFollow(String userId) async {
    await _client
        .from('followers')
        .delete()
        .eq('follower_id', _client.auth.currentUser!.id)
        .eq('following_id', userId);
  }

  /// Get follow status with target user
  /// Returns: 'following' (approved), 'pending', or 'none' (no record)
  /// ✅ CRITICAL: If NO ROW EXISTS, return 'none' (not null, not 'cancelled')
  /// Get follow status (ONE SOURCE OF TRUTH)
  /// Returns: null (no relation) | 'pending' (request sent) | 'approved' (following)
  Future<String?> getFollowStatus(String targetUserId) async {
    final currentUserId = _client.auth.currentUser?.id;
    if (currentUserId == null) {
      return null;
    }

    try {
      final response = await _client
          .from('followers')
          .select('status')
          .eq('follower_id', currentUserId)
          .eq('following_id', targetUserId)
          .maybeSingle();

      if (response == null) {
        print('ℹ️  Follow status: NO RECORD → returning null');
        return null;  // ✅ No relationship
      }

      final status = response['status'] as String;
      print('ℹ️  Follow status from DB: $status');
      return status;  // ✅ Return raw status: 'pending' or 'approved'
    } catch (e) {
      print('⚠️  Error getting follow status: $e');
      return null;
    }
  }

  /// Check if current user is following the target user
  /// Only returns true for 'approved' follows
  Future<bool> isFollowing(String targetUserId) async {
    final status = await getFollowStatus(targetUserId);
    return status == 'approved';
  }

  /// Get pending follow requests for the current user
  /// Only returns requests where the current user is the 'following_id'
  Future<List<Map<String, dynamic>>> getPendingFollowRequests() async {
    final currentUserId = _client.auth.currentUser?.id;
    if (currentUserId == null) {
      return [];
    }

    try {
      final response = await _client
          .from('followers')
          .select(
            'follower_id, following_id, status, created_at, profiles!follower_id(id, username, profile_photo_url, full_name)',
          )
          .eq('following_id', currentUserId)
          .eq('status', 'pending')
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      developer.log('Error fetching pending follow requests: $e');
      return [];
    }
  }

  /// Accept a follow request (UPDATE status from pending to approved)
  /// Sends notification to the requester
  /// 🔥 INSTAGRAM RULE: Accept must UPDATE, never INSERT
  Future<void> acceptRequest(String requesterId) async {
    final myId = _client.auth.currentUser!.id;

    // 1️⃣ Approve the follow request
    await _client
        .from('followers')
        .update({'status': 'approved'})
        .eq('follower_id', requesterId)
        .eq('following_id', myId);

    // 2️⃣ Send notification to requester
    await _insertNotification(
      recipientId: requesterId,
      actorId: myId,
      type: 'follow_accept',
    );

    print('🔔 Acceptance notification sent to requester');
  }

  /// Approve a pending follow request (legacy alias)
  /// Changes status from 'pending' to 'approved'
  /// 🔁 Force refresh: loads notifications, follow stats, and follow status
  Future<void> approveFollowRequest(String followerId) async {
    final currentUserId = _client.auth.currentUser?.id;
    if (currentUserId == null) {
      throw Exception('User not authenticated');
    }

    try {
      final result = await _client
          .from('followers')
          .update({'status': 'approved'})
          .eq('follower_id', followerId)
          .eq('following_id', currentUserId);
      
      print('✅ Approve result: $result');
      
      // 🔁 Force refresh - reload everything
      // NOTE: loadFollowStats() removed - database trigger handles count updates automatically
      await loadNotifications();
      await loadFollowStatus(followerId);
    } catch (e) {
      print('❌ Error approving follow request: $e');
      developer.log('Error approving follow request: $e');
      rethrow;
    }
  }

  /// Reject (delete) a pending follow request
  /// Deletes the entire row
  /// 🔁 Force refresh: loads notifications, follow stats, and follow status
  Future<void> rejectFollowRequest(String followerId) async {
    final currentUserId = _client.auth.currentUser?.id;
    if (currentUserId == null) {
      throw Exception('User not authenticated');
    }

    try {
      final result = await _client
          .from('followers')
          .delete()
          .eq('follower_id', followerId)
          .eq('following_id', currentUserId);
      
      print('✅ Reject result: $result');
      
      // 🔁 Force refresh - reload everything
      // NOTE: loadFollowStats() removed - database trigger handles count updates automatically
      await loadNotifications();
      await loadFollowStatus(followerId);
    } catch (e) {
      print('❌ Error rejecting follow request: $e');
      developer.log('Error rejecting follow request: $e');
      rethrow;
    }
  }

  /// Get followers count for a user (only approved follows)
  /// 📊 Counts who follows me: followers_id → me
  Future<int> getFollowersCount(String userId) async {
    try {
      final res = await _client
          .from('followers')
          .select('follower_id')  // ✅ Use existing column
          .eq('following_id', userId)
          .eq('status', 'approved');

      print('📊 Followers count = ${res.length} (approved only)');
      return res.length;
    } catch (e) {
      print('❌ Error getting followers count: $e');
      return 0;
    }
  }

  /// Get following count for a user (ONLY APPROVED)
  /// 📊 Counts who I follow: me → following_id
  /// ✅ CRITICAL: Must filter by status='approved' (NOT pending)
  Future<int> getFollowingCount(String userId) async {
    try {
      final res = await _client
          .from('followers')
          .select('following_id')  // ✅ Use existing column
          .eq('follower_id', userId)
          .eq('status', 'approved');  // ✅ ONLY approved

      print('📊 Following count = ${res.length} (approved only)');
      return res.length;
    } catch (e) {
      print('❌ Error getting following count: $e');
      return 0;
    }
  }

  /// Refresh follow stats (call after approve/reject)
  /// 🔄 This updates the profiles table with real counts
  Future<void> loadFollowStats() async {
    final currentUserId = _client.auth.currentUser?.id;
    if (currentUserId == null) return;

    try {
      // Get real counts from followers table
      final followersCount = await getFollowersCount(currentUserId);
      final followingCount = await getFollowingCount(currentUserId);

      print('🔄 Updating stats: followers=$followersCount, following=$followingCount');

      // Update profiles table
      await _client
          .from('profiles')
          .update({
            'followers_count': followersCount,
            'following_count': followingCount,
          })
          .eq('id', currentUserId);

      print('✅ Stats updated in profiles table');
    } catch (e) {
      print('❌ Error updating stats: $e');
    }
  }

  /// 🧹 CLEANUP: Delete all pending follow records and recalculate stats
  /// Use this if counts are stale or incorrect
  /// ⚠️ THIS DELETES PENDING REQUESTS - use carefully!
  Future<void> cleanupPendingAndRefresh() async {
    final currentUserId = _client.auth.currentUser?.id;
    if (currentUserId == null) return;

    try {
      print('🧹 CLEANUP: Removing pending follow records for user...');
      
      // Delete all pending records where I'm the follower (I sent pending requests)
      await _client
          .from('followers')
          .delete()
          .eq('follower_id', currentUserId)
          .eq('status', 'pending');
      
      print('✅ Deleted pending requests where I am follower');

      // Delete all pending records where I'm the following (pending approvals to me)
      await _client
          .from('followers')
          .delete()
          .eq('following_id', currentUserId)
          .eq('status', 'pending');
      
      print('✅ Deleted pending requests where I am following');

      // Now recalculate and update stats
      await loadFollowStats();
      print('✅ Stats recalculated and updated');
    } catch (e) {
      print('❌ Error in cleanup: $e');
    }
  }

  /// Get list of user IDs that the current user is following (approved only)
  Future<List<String>> getFollowingUserIds() async {
    final currentUserId = _client.auth.currentUser?.id;
    if (currentUserId == null) {
      return [];
    }

    try {
      final response = await _client
          .from('followers')
          .select('following_id')
          .eq('follower_id', currentUserId)
          .eq('status', 'approved');

      return (response as List<dynamic>)
          .map((item) => item['following_id'] as String)
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Get list of user IDs that are following the current user (approved only)
  Future<List<String>> getFollowersUserIds() async {
    final currentUserId = _client.auth.currentUser?.id;
    if (currentUserId == null) {
      return [];
    }

    try {
      final response = await _client
          .from('followers')
          .select('follower_id')
          .eq('following_id', currentUserId)
          .eq('status', 'approved');

      return (response as List<dynamic>)
          .map((item) => item['follower_id'] as String)
          .toList();
    } catch (e) {
      return [];
    }
  }

  /// Optional: Setup realtime listener for follow stats updates
  /// 📡 Call this to get instant updates without reload
  void setupFollowStatsListener(Function() onUpdate) {
    try {
      _client
          .channel('followers')
          .onPostgresChanges(
            event: PostgresChangeEvent.update,
            schema: 'public',
            table: 'followers',
            callback: (_) {
              print('🔔 Follow update detected, reloading stats...');
              loadFollowStats().then((_) {
                onUpdate();
              });
            },
          )
          .subscribe();
      
      print('✅ Realtime listener setup complete');
    } catch (e) {
      print('❌ Error setting up realtime listener: $e');
    }
  }

  /// Load notifications (placeholder for future integration)
  /// Can be extended to fetch actual notifications
  Future<void> loadNotifications() async {
    try {
      final currentUserId = _client.auth.currentUser?.id;
      if (currentUserId == null) return;

      // Fetch pending follow request notifications
      final notifications = await _withNotificationRecipientColumn(
        (recipientColumn) => _client
            .from('notifications')
            .select()
            .eq(recipientColumn, currentUserId)
            .eq('type', 'follow_request')
            .eq('is_read', false),
      );

      print('📢 Loaded ${notifications.length} new notifications');
    } catch (e) {
      print('⚠️ Error loading notifications: $e');
    }
  }

  /// Load follow status (safety check with maybeSingle)
  /// Returns: 'pending' | 'approved' | null
  Future<String?> loadFollowStatus(String targetUserId) async {
    final currentUserId = _client.auth.currentUser?.id;
    if (currentUserId == null) return null;

    try {
      final res = await _client
          .from('followers')
          .select('status')
          .eq('follower_id', currentUserId)
          .eq('following_id', targetUserId)
          .maybeSingle();

      return res?['status']; // null | pending | approved
    } catch (e) {
      print('⚠️ Error loading follow status: $e');
      return null;
    }
  }

  /// Get post count for a user
  /// 📊 Counts total posts by user
  Future<int> getPostCount(String userId) async {
    try {
      final res = await _client
          .from('posts')
          .select('id')
          .eq('user_id', userId);

      print('📊 Post count = ${res.length}');
      return res.length;
    } catch (e) {
      print('❌ Error getting post count: $e');
      return 0;
    }
  }

  /// 📱 NOTIFICATIONS: Fetch all notifications for current user
  /// Returns with sender profile data joined
  Future<List<Map<String, dynamic>>> getNotifications() async {
    final myId = _client.auth.currentUser?.id;
    if (myId == null) return [];

    try {
      final res = await _withNotificationRecipientColumn(
        (recipientColumn) => _client
            .from('notifications')
            .select('*, profiles!notifications_actor_id_fkey(id, username, profile_photo_url)')
            .eq(recipientColumn, myId)
            .order('created_at', ascending: false),
      );

      return List<Map<String, dynamic>>.from(res);
    } catch (e) {
      print('❌ Error fetching notifications: $e');
      return [];
    }
  }

  /// Get unread notification count
  Future<int> getUnreadNotificationCount() async {
    final myId = _client.auth.currentUser?.id;
    if (myId == null) return 0;

    try {
      final res = await _withNotificationRecipientColumn(
        (recipientColumn) => _client
            .from('notifications')
            .select('id')
            .eq(recipientColumn, myId)
            .eq('is_read', false),
      );

      return res.length;
    } catch (e) {
      print('❌ Error getting unread count: $e');
      return 0;
    }
  }

  /// Mark all notifications as read
  Future<void> markAllNotificationsRead() async {
    final myId = _client.auth.currentUser?.id;
    if (myId == null) return;

    try {
      await _withNotificationRecipientColumn(
        (recipientColumn) => _client
            .from('notifications')
            .update({'is_read': true})
            .eq(recipientColumn, myId)
            .eq('is_read', false),
      );

      print('✅ All notifications marked as read');
    } catch (e) {
      print('❌ Error marking notifications as read: $e');
    }
  }

  /// 📡 Setup realtime listener for notifications
  void listenNotifications(Function() onChange) {
    final myId = _client.auth.currentUser?.id;
    if (myId == null) return;

    try {
      _client
          .channel('notifications_$myId')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'notifications',
            callback: (payload) {
              final row = payload.newRecord;
              final recipient = (row['recipient_id'] ?? row['receiver_id'] ?? row['user_id'])?.toString();
              if (recipient != myId) {
                return;
              }
              print('🔔 NEW NOTIFICATION RECEIVED');
              onChange();
            },
          )
          .subscribe();

      print('✅ Realtime notification listener setup');
    } catch (e) {
      print('❌ Error setting up notification listener: $e');
    }
  }
}

