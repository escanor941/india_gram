import 'package:supabase_flutter/supabase_flutter.dart';

class RealtimeService {
  final SupabaseClient supabase = Supabase.instance.client;
  RealtimeChannel? _postChannel;
  RealtimeChannel? _likesChannel;
  RealtimeChannel? _commentsChannel;
  RealtimeChannel? _followsChannel;

  // ==================== POSTS ====================
  void listenToPosts({
    required void Function(Map<String, dynamic>) onInsert,
  }) {
    print('🔌 Realtime service: Setting up post listeners...');
    
    _postChannel = supabase.channel('posts-realtime')
      ..onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'posts',
        callback: (payload) {
          print('📡 Realtime post insert: ${payload.newRecord}');
          onInsert(payload.newRecord);
        },
      )
      ..subscribe();
    
    print('✅ Post realtime listener subscribed');
  }

  // ==================== LIKES (INSTAGRAM-GRADE) ====================
  /// Listen to like/unlike events on the likes table
  /// Triggers on INSERT (user likes) and DELETE (user unlikes)
  void listenToLikes({
    required void Function(String postId, bool isLiked) onLikeChange,
  }) {
    print('💗 Setting up REALTIME LIKES listener...');
    
    _likesChannel = supabase.channel('likes-realtime')
      // Listen to new likes
      ..onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'likes',
        callback: (payload) {
          try {
            final postId = payload.newRecord['post_id'] as String?;
            if (postId != null) {
              print('👍 REALTIME: User liked post $postId');
              onLikeChange(postId, true);
            }
          } catch (e) {
            print('❌ Error parsing like insert: $e');
          }
        },
      )
      // Listen to unlike events
      ..onPostgresChanges(
        event: PostgresChangeEvent.delete,
        schema: 'public',
        table: 'likes',
        callback: (payload) {
          try {
            final postId = payload.oldRecord['post_id'] as String?;
            if (postId != null) {
              print('👎 REALTIME: User unliked post $postId');
              onLikeChange(postId, false);
            }
          } catch (e) {
            print('❌ Error parsing like delete: $e');
          }
        },
      )
      ..subscribe();
    
    print('✅ LIKES realtime listener active');
  }

  // ==================== COMMENTS ====================
  /// Listen to new comments being posted
  void listenToComments({
    required void Function(Map<String, dynamic> commentData) onNewComment,
  }) {
    print('💬 Setting up REALTIME COMMENTS listener...');
    
    _commentsChannel = supabase.channel('comments-realtime')
      ..onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'comments',
        callback: (payload) {
          try {
            print('💬 REALTIME: New comment posted');
            onNewComment(payload.newRecord);
          } catch (e) {
            print('❌ Error parsing comment: $e');
          }
        },
      )
      ..subscribe();
    
    print('✅ COMMENTS realtime listener active');
  }

  // ==================== FOLLOWS ====================
  /// Listen to follow/unfollow events
  void listenToFollows({
    required void Function(String userId, bool isFollow) onFollowChange,
  }) {
    print('👥 Setting up REALTIME FOLLOWS listener...');
    
    _followsChannel = supabase.channel('follows-realtime')
      // New follow
      ..onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'followers',
        callback: (payload) {
          try {
            final userId = payload.newRecord['following_id'] as String?;
            if (userId != null) {
              print('👥 REALTIME: User followed $userId');
              onFollowChange(userId, true);
            }
          } catch (e) {
            print('❌ Error parsing follow: $e');
          }
        },
      )
      // Unfollow
      ..onPostgresChanges(
        event: PostgresChangeEvent.delete,
        schema: 'public',
        table: 'followers',
        callback: (payload) {
          try {
            final userId = payload.oldRecord['following_id'] as String?;
            if (userId != null) {
              print('👥 REALTIME: User unfollowed $userId');
              onFollowChange(userId, false);
            }
          } catch (e) {
            print('❌ Error parsing unfollow: $e');
          }
        },
      )
      ..subscribe();
    
    print('✅ FOLLOWS realtime listener active');
  }

  // ==================== CLEANUP ====================
  void dispose() {
    print('🧹 Disposing all realtime listeners...');
    _postChannel?.unsubscribe();
    _likesChannel?.unsubscribe();
    _commentsChannel?.unsubscribe();
    _followsChannel?.unsubscribe();
    print('✅ All realtime listeners cleaned up');
  }
}
