import 'dart:async';
import 'package:flutter/foundation.dart';
import '../config/supabase_config.dart';

/// View tracking service for accurate reel view counting
///
/// Requirements:
/// - Count view only after 3 seconds of continuous playback
/// - Count once per user per post
/// - Persist after app restart
/// - Use post_views table with database trigger
class ViewTrackingService {
  // Map to track active view timers for each post
  final Map<String, Timer> _viewTimers = {};

  // Set to track posts that have been viewed in this session
  final Set<String> _viewedPosts = {};

  // Duration for view counting (3 seconds)
  static const Duration viewThreshold = Duration(seconds: 3);

  /// Start tracking view for a post
  ///
  /// Called when a reel becomes visible/active
  void startViewTracking(String postId) {
    // Cancel any existing timer for this post
    _cancelViewTimer(postId);

    // Don't track if already viewed in this session
    if (_viewedPosts.contains(postId)) {
      return;
    }

    // Start 3-second timer
    _viewTimers[postId] = Timer(viewThreshold, () {
      _recordView(postId);
    });

    if (kDebugMode) {
      print('Started view tracking for post: $postId');
    }
  }

  /// Stop tracking view for a post
  ///
  /// Called when a reel becomes inactive/not visible
  void stopViewTracking(String postId) {
    _cancelViewTimer(postId);

    if (kDebugMode) {
      print('Stopped view tracking for post: $postId');
    }
  }

  /// Cancel the view timer for a post
  void _cancelViewTimer(String postId) {
    final timer = _viewTimers[postId];
    if (timer != null && timer.isActive) {
      timer.cancel();
      _viewTimers.remove(postId);
    }
  }

  /// Record a view after 3 seconds of continuous playback
  Future<void> _recordView(String postId) async {
    try {
      final userId = SupabaseConfig.currentUserId;
      if (userId == null) {
        if (kDebugMode) {
          print('Cannot record view: User not authenticated');
        }
        return;
      }

      // Check if user has already viewed this post
      final hasViewed = await _hasUserViewedPost(userId, postId);
      if (hasViewed) {
        if (kDebugMode) {
          print('User has already viewed post: $postId');
        }
        _viewedPosts.add(postId);
        return;
      }

      // Record the view using database function
      final response = await SupabaseConfig.client.rpc(
        'record_post_view',
        params: {
          'p_user_id': userId,
          'p_post_id': postId,
        },
      );

      final viewRecorded = response as bool? ?? false;

      if (viewRecorded) {
        _viewedPosts.add(postId);
        if (kDebugMode) {
          print('View recorded for post: $postId');
        }
      } else {
        if (kDebugMode) {
          print('View already existed for post: $postId');
        }
        _viewedPosts.add(postId);
      }

      // Clean up timer
      _viewTimers.remove(postId);

    } catch (e) {
      if (kDebugMode) {
        print('Failed to record view for post $postId: $e');
      }
      // Clean up timer even on error
      _viewTimers.remove(postId);
    }
  }

  /// Check if user has already viewed a post
  Future<bool> _hasUserViewedPost(String userId, String postId) async {
    try {
      final response = await SupabaseConfig.client.rpc(
        'has_user_viewed_post',
        params: {
          'p_user_id': userId,
          'p_post_id': postId,
        },
      );

      return response as bool? ?? false;
    } catch (e) {
      if (kDebugMode) {
        print('Failed to check view status for post $postId: $e');
      }
      return false;
    }
  }

  /// Get view status for multiple posts (for pre-loading)
  ///
  /// Useful for checking view status when loading feed
  Future<Set<String>> getViewedPostsStatus(List<String> postIds) async {
    final userId = SupabaseConfig.currentUserId;
    if (userId == null || postIds.isEmpty) {
      return {};
    }

    final viewedPosts = <String>{};

    // Check each post individually using RPC function
    for (final postId in postIds) {
      try {
        final hasViewed = await _hasUserViewedPost(userId, postId);
        if (hasViewed) {
          viewedPosts.add(postId);
        }
      } catch (e) {
        if (kDebugMode) {
          print('Failed to check view status for post $postId: $e');
        }
      }
    }

    // Update local cache
    _viewedPosts.addAll(viewedPosts);

    return viewedPosts;
  }

  /// Clear all active timers
  ///
  /// Call this when app is paused or disposed
  void clearAllTimers() {
    for (final timer in _viewTimers.values) {
      if (timer.isActive) {
        timer.cancel();
      }
    }
    _viewTimers.clear();
  }

  /// Reset session cache
  ///
  /// Call this on app restart if you want to re-check view status
  void resetSessionCache() {
    _viewedPosts.clear();
  }

  /// Get current view tracking status for debugging
  Map<String, dynamic> getDebugInfo() {
    return {
      'activeTimers': _viewTimers.keys.toList(),
      'viewedPostsCount': _viewedPosts.length,
      'viewedPosts': _viewedPosts.toList(),
    };
  }
}
