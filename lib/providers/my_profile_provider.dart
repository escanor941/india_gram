import 'package:flutter_riverpod/flutter_riverpod.dart';

/// State class for own profile stats
class MyProfileStats {
  final int followers;
  final int following;
  final bool isLoaded;

  MyProfileStats({
    this.followers = 0,
    this.following = 0,
    this.isLoaded = false,
  });

  MyProfileStats copyWith({
    int? followers,
    int? following,
    bool? isLoaded,
  }) {
    return MyProfileStats(
      followers: followers ?? this.followers,
      following: following ?? this.following,
      isLoaded: isLoaded ?? this.isLoaded,
    );
  }

  @override
  String toString() =>
      'MyProfileStats(followers=$followers, following=$following, isLoaded=$isLoaded)';
}

/// Global state for authenticated user's profile stats
/// 
/// This is essential because:
/// - My profile stats are needed on many screens
/// - When I follow someone, EVERYWHERE should update
/// - Must be global, not local to ProfileScreen
/// 
class MyProfileNotifier extends StateNotifier<MyProfileStats> {
  MyProfileNotifier() : super(MyProfileStats());

  /// Set both followers and following counts (load from DB)
  void setStats({required int followers, required int following}) {
    state = state.copyWith(
      followers: followers,
      following: following,
      isLoaded: true,
    );
  }

  /// Increment following count (when I follow someone)
  void incrementFollowing() {
    state = state.copyWith(following: state.following + 1);
  }

  /// Decrement following count (when I unfollow someone)
  void decrementFollowing() {
    state = state.copyWith(following: state.following - 1);
  }

  /// Increment followers count (when someone approves our follow request)
  void incrementFollowers() {
    state = state.copyWith(followers: state.followers + 1);
  }

  /// Decrement followers count (when someone unfollows us)
  void decrementFollowers() {
    state = state.copyWith(followers: state.followers - 1);
  }

  /// Reset state (on logout)
  void reset() {
    state = MyProfileStats();
  }
}

/// Riverpod provider for my profile stats
final myProfileProvider = StateNotifierProvider<MyProfileNotifier, MyProfileStats>(
  (ref) => MyProfileNotifier(),
);
