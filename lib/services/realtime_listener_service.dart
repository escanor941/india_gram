import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';

class RealtimeService {
  static final _supabase = Supabase.instance.client;
  static Timer? _pollingTimer;
  static bool _realtimeAvailable = true;

  /// Check if realtime is available (WebSocket connected)
  static bool get isRealtimeConnected => _realtimeAvailable;

  /// Map WebSocket errors to user-friendly diagnostics
  static String _mapRealtimeError(dynamic error) {
    final errorStr = error.toString();
    
    if (errorStr.contains('WebSocket') || errorStr.contains('connection failed')) {
      return '🌐 Network Blocked: WebSocket connection failed. '
          'Your ISP or network may be blocking Supabase. '
          'Try: 1) Switch to public DNS (8.8.8.8), 2) Use VPN, 3) Change network.';
    } else if (errorStr.contains('timeout')) {
      return '⏱️ Connection Timeout: Real-time update took too long.';
    } else if (errorStr.contains('unauthorized') || errorStr.contains('403')) {
      return '🔐 Not Authorized: Check your Supabase auth token.';
    } else {
      return '❌ Real-time Error: $error';
    }
  }

  /// Listen to followers/following changes
  /// Fires when: follow (INSERT), unfollow (DELETE), approve (UPDATE), reject
  /// Listens to ALL events: INSERT, UPDATE, DELETE
  /// Two consolidated listeners with combined logic
  /// profileContext: Used to make channel names unique per screen instance
  static void listenFollowers(String userId, Function(PostgresChangePayload) onChange, {String? profileContext}) {
    try {
      final channelSuffix = profileContext != null ? '_$profileContext' : '';
      print('🎧 SETTING UP REALTIME LISTENERS FOR USER: $userId (context: $profileContext)');
      
      // Listener 1: When user is the follower (user is following someone)
      // Handles: user sends follow request, user's request is rejected/accepted, user unfollows
      _supabase
          .channel('followers_live_$userId$channelSuffix')
          .onPostgresChanges(
            event: PostgresChangeEvent.all, // 🔥 IMPORTANT: INSERT | UPDATE | DELETE
            schema: 'public',
            table: 'followers',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'follower_id',
              value: userId,
            ),
            callback: (payload) {
              print('🔥 REALTIME FOLLOW EVENT RECEIVED (as follower)');
              print('🔁 FOLLOWERS TABLE CHANGED (follower_id=$userId)');
              print('📦 Event: ${payload.eventType}');
              print('📦 Payload: ${payload.newRecord}');
              debugPrint('📡 Followers change detected for $userId');
              debugPrint('📦 Event: ${payload.eventType}');
              onChange(payload);
            },
          )
          .subscribe((status, error) {
            if (status == RealtimeSubscribeStatus.subscribed) {
              print('✅ Listener 1 subscribed: followers_live_$userId$channelSuffix');
              _realtimeAvailable = true;
            } else if (error != null) {
              _realtimeAvailable = false;
              final friendlyError = _mapRealtimeError(error);
              print('❌ Listener 1 error: $friendlyError');
              debugPrint('⚠️ Real-time unavailable - will use polling fallback');
            }
          });
      
      // Listener 2: When user is being followed (someone follows this user)
      // Handles: new follow requests, request approvals, unfollows
      _supabase
          .channel('followers_live_${userId}_following$channelSuffix')
          .onPostgresChanges(
            event: PostgresChangeEvent.all, // 🔥 IMPORTANT: INSERT | UPDATE | DELETE
            schema: 'public',
            table: 'followers',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'following_id',
              value: userId,
            ),
            callback: (payload) {
              print('🔥 REALTIME FOLLOW EVENT RECEIVED (being followed)');
              print('🔁 FOLLOWERS TABLE CHANGED (following_id=$userId)');
              print('📦 Event: ${payload.eventType}');
              print('📦 Payload: ${payload.newRecord}');
              debugPrint('📡 Followers change detected for $userId (incoming)');
              debugPrint('📦 Event: ${payload.eventType}');
              onChange(payload);
            },
          )
          .subscribe((status, error) {
            if (status == RealtimeSubscribeStatus.subscribed) {
              print('✅ Listener 2 subscribed: followers_live_${userId}_following$channelSuffix');
              _realtimeAvailable = true;
            } else if (error != null) {
              _realtimeAvailable = false;
              final friendlyError = _mapRealtimeError(error);
              print('❌ Listener 2 error: $friendlyError');
              debugPrint('⚠️ Real-time unavailable - will use polling fallback');
            }
          });
      
      debugPrint('✅ Consolidated followers listeners setup for $userId');
      debugPrint('  → Listening to: INSERT, UPDATE, DELETE');
      debugPrint('  → Filter 1: follower_id.eq.$userId');
      debugPrint('  → Filter 2: following_id.eq.$userId');
    } catch (e) {
      debugPrint('❌ Error setting up followers listener: $e');
    }
  }

  /// Listen to posts changes
  /// Fires when: post added/deleted
  static void listenPosts(String userId, VoidCallback onChange) {
    try {
      _supabase
          .channel('posts_live_$userId')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'posts',
            filter: PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: userId,
            ),
            callback: (_) {
              debugPrint('📡 Posts change detected for $userId');
              onChange();
            },
          )
          .subscribe();
      
      debugPrint('✅ Posts listener setup for $userId');
    } catch (e) {
      debugPrint('❌ Error setting up posts listener: $e');
    }
  }

  /// Stop all realtime listeners
  static void dispose() {
    try {
      _supabase.removeAllChannels();
      _pollingTimer?.cancel();
      debugPrint('🧹 All realtime listeners disposed');
    } catch (e) {
      debugPrint('⚠️ Error disposing listeners: $e');
    }
  }

  /// Start polling fallback when real-time unavailable
  /// [pollInterval]: How often to check for changes (default 5 seconds)
  /// [onChange]: Called when changes detected
  static void startPollingFallback({
    Duration pollInterval = const Duration(seconds: 5),
    required VoidCallback onChange,
  }) {
    if (_pollingTimer != null) return; // Already polling
    
    debugPrint('🔄 Starting polling fallback (interval: ${pollInterval.inSeconds}s)');
    _pollingTimer = Timer.periodic(pollInterval, (_) {
      debugPrint('📡 Polling check...');
      onChange();
    });
  }

  /// Stop polling fallback
  static void stopPollingFallback() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
    debugPrint('⏹️ Polling fallback stopped');
  }
}
