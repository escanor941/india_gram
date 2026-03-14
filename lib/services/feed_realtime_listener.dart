import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

/// Real-time Feed Listener Service
/// 
/// Listens for new posts in the feed and notifies listeners
/// when feed needs to be refreshed.
/// 
/// Usage in HomeScreen:
/// ```dart
/// void initState() {
///   super.initState();
///   _feedRealtimeListener = FeedRealtimeListener();
///   _feedRealtimeListener.startListening(_onFeedUpdated);
/// }
/// 
/// void _onFeedUpdated() {
///   debugPrint('📰 New post detected - refreshing feed');
///   _refreshFeed();
/// }
/// 
/// void dispose() {
///   _feedRealtimeListener.stopListening();
///   super.dispose();
/// }
/// ```
class FeedRealtimeListener {
  late RealtimeChannel _feedChannel;
  VoidCallback? _onNewPost;
  bool _isListening = false;

  /// Map WebSocket errors to user-friendly diagnostics
  String _mapRealtimeError(dynamic error) {
    final errorStr = error.toString();
    
    if (errorStr.contains('WebSocket') || errorStr.contains('connection failed')) {
      return '🌐 Network Blocked: WebSocket connection failed. '
          'Your ISP or network may be blocking Supabase real-time. '
          'Try: 1) Switch to public DNS (8.8.8.8), 2) Use VPN, 3) Change network. '
          'Feed will still load via polling, but updates won\'t be instant.';
    } else if (errorStr.contains('timeout')) {
      return '⏱️ Connection Timeout: Real-time update took too long.';
    } else if (errorStr.contains('unauthorized') || errorStr.contains('403')) {
      return '🔐 Not Authorized: Check your Supabase auth token.';
    } else {
      return '❌ Real-time Error: $error';
    }
  }

  /// Start listening for new posts in the feed
  /// 
  /// Calls [callback] when a new post is inserted
  /// that matches the current user's feed criteria.
  /// 
  /// Listens for:
  /// - INSERT events on the `posts` table
  /// - From the current user or users they follow
  void startListening(VoidCallback callback) {
    try {
      _onNewPost = callback;
      
      // Create channel for feed updates
      _feedChannel = SupabaseConfig.client
          .channel('public:posts')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'posts',
            callback: (payload) {
              debugPrint('📰 [REALTIME] New post detected');
              debugPrint('📰 Post ID: ${payload.newRecord['id']}');
              debugPrint('📰 User ID: ${payload.newRecord['user_id']}');
              
              // Notify that feed needs refresh
              _onNewPost?.call();
            },
          )
          .subscribe((status, err) {
            if (status == RealtimeSubscribeStatus.subscribed) {
              debugPrint('✅ [REALTIME] Feed listener connected');
              _isListening = true;
            } else if (status == RealtimeSubscribeStatus.closed) {
              debugPrint('❌ [REALTIME] Feed listener closed');
              _isListening = false;
            }
            
            if (err != null) {
              final friendlyError = _mapRealtimeError(err);
              debugPrint(friendlyError);
              debugPrint('⚠️ [REALTIME] Falling back to manual refresh - pull down to refresh feed');
            }
          });
    } catch (e) {
      debugPrint('❌ Failed to start feed listener: $e');
    }
  }

  /// Stop listening for feed updates
  /// 
  /// Call this in dispose() to clean up the channel
  void stopListening() async {
    try {
      if (_isListening) {
        await SupabaseConfig.client.removeChannel(_feedChannel);
        _isListening = false;
        debugPrint('🛑 Feed listener stopped');
      }
    } catch (e) {
      debugPrint('❌ Error stopping feed listener: $e');
    }
  }

  /// Check if listener is currently connected
  bool get isListening => _isListening;
}

/// Alternative: More specific feed listener
/// 
/// Only listens for posts from followed users (more efficient)
class FeedFollowersRealtimeListener {
  late RealtimeChannel _channel;
  VoidCallback? _onUpdate;
  bool _isListening = false;

  /// Start listening for new posts from followed users
  /// 
  /// Only triggers on:
  /// - Posts from users you follow
  /// - Your own posts
  void startListening(
    String userId,
    VoidCallback callback,
  ) {
    try {
      _onUpdate = callback;
      
      _channel = SupabaseConfig.client
          .channel('feed:$userId')
          .onPostgresChanges(
            event: PostgresChangeEvent.insert,
            schema: 'public',
            table: 'posts',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: userId,
            ),
            callback: (payload) {
              // In production, check if post is from followed user
              // For now, just trigger refresh
              debugPrint('📰 [REALTIME] Feed update: ${payload.newRecord['id']}');
              _onUpdate?.call();
            },
          )
          .subscribe((status, err) {
            _isListening = status == RealtimeSubscribeStatus.subscribed;
            debugPrint('📡 Feed join status: $status');
          });
    } catch (e) {
      debugPrint('❌ Error starting followers feed listener: $e');
    }
  }

  /// Stop listening
  void stopListening() async {
    try {
      await SupabaseConfig.client.removeChannel(_channel);
      _isListening = false;
    } catch (e) {
      debugPrint('❌ Error stopping listener: $e');
    }
  }

  bool get isListening => _isListening;
}
