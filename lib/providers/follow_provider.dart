import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/follow_service.dart';
import '../services/follow_service_v2.dart';


/// Follow state for a specific user relationship
class FollowState {
  final bool isFollowing;
  final bool isLoading;
  final String? error;

  const FollowState({
    this.isFollowing = false,
    this.isLoading = false,
    this.error,
  });

  FollowState copyWith({
    bool? isFollowing,
    bool? isLoading,
    String? error,
  }) {
    return FollowState(
      isFollowing: isFollowing ?? this.isFollowing,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
    );
  }
}

/// Follow Notifier - manages follow state for a single user relationship
/// 
/// Usage: Use different provider instances for different user relationships
class FollowNotifier extends StateNotifier<FollowState> {
  final FollowServiceV2 _followServiceV2 = FollowServiceV2();
  final String targetUserId;

  FollowNotifier({required this.targetUserId})
      : super(const FollowState(isLoading: true)) {
    _initializeFollowStatus();
  }

  /// Initialize follow status
  Future<void> _initializeFollowStatus() async {
    try {
      final status = await _followServiceV2.getFollowStatus(targetUserId);
      state = FollowState(isFollowing: status == 'following', isLoading: false);
    } catch (e) {
      state = FollowState(
        isLoading: false,
        error: 'Failed to load follow status: $e',
      );
    }
  }

  /// Follow the user
  Future<void> follow() async {
    if (state.isFollowing) return; // Already following

    state = state.copyWith(isLoading: true, error: null);

    try {
      // � Follow function now fetches privacy internally
      await _followServiceV2.followUser(targetUserId);
      
      state = const FollowState(isFollowing: true, isLoading: false);
    } catch (e) {
      state = FollowState(
        isFollowing: state.isFollowing,
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Unfollow the user
  /// 🔥 IMPORTANT: Force reload after unfollow
  Future<void> unfollow() async {
    if (!state.isFollowing) return; // Not following

    state = state.copyWith(isLoading: true, error: null);

    try {
      await _followServiceV2.unfollowUser(targetUserId);
      
      // 🔥 Force refresh follow status after unfollow
      // This ensures next follow gets fresh privacy data
      await _initializeFollowStatus();
      
      state = const FollowState(isFollowing: false, isLoading: false);
    } catch (e) {
      state = FollowState(
        isFollowing: state.isFollowing,
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Toggle follow status
  Future<void> toggle() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      if (state.isFollowing) {
        // Unfollow
        await _followServiceV2.unfollowUser(targetUserId);
        // 🔥 Force refresh follow status after unfollow
        await _initializeFollowStatus();
        state = const FollowState(isFollowing: false, isLoading: false);
      } else {
        // Follow - privacy check handled internally
        await _followServiceV2.followUser(targetUserId);
        state = const FollowState(isFollowing: true, isLoading: false);
      }
    } catch (e) {
      state = FollowState(
        isFollowing: state.isFollowing,
        isLoading: false,
        error: e.toString(),
      );
    }
  }
}

/// Family provider for follow status
/// 
/// Usage in a screen:
/// ```dart
/// final followState = ref.watch(followProvider(userId));
/// 
/// // Toggle follow
/// await ref.read(followProvider(userId).notifier).toggle();
/// ```
final followProvider =
    StateNotifierProvider.family<FollowNotifier, FollowState, String>((ref, userId) {
  return FollowNotifier(targetUserId: userId);
});

/// Follower/Following count providers
/// 
/// Usage:
/// ```dart
/// final followerCount = ref.watch(followerCountProvider(userId));
/// final followingCount = ref.watch(followingCountProvider(userId));
/// ```
final followerCountProvider = FutureProvider.family<int, String>((ref, userId) async {
  final followService = FollowService();
  return followService.getFollowersCount(userId);
});

final followingCountProvider = FutureProvider.family<int, String>((ref, userId) async {
  final followService = FollowService();
  return followService.getFollowingCount(userId);
});
