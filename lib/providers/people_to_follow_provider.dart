import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/people_to_follow_service.dart';

final peopleToFollowServiceProvider = Provider((ref) {
  return PeopleToFollowService();
});

/// Fetch list of people to follow
final peopleToFollowProvider =
    FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final service = ref.watch(peopleToFollowServiceProvider);
  return service.fetchPeopleToFollow();
});

/// Track follow status for a specific user
/// 
/// Usage: ref.watch(isFollowingProvider(userId))
final isFollowingProvider = FutureProvider.family<bool, String>((ref, userId) async {
  final service = ref.watch(peopleToFollowServiceProvider);
  return service.isFollowing(userId);
});

/// Follow action with error handling
class FollowNotifier extends StateNotifier<AsyncValue<void>> {
  final PeopleToFollowService _service;

  FollowNotifier(this._service) : super(const AsyncValue.data(null));

  Future<void> followUser(String userId) async {
    state = const AsyncValue.loading();
    try {
      await _service.followUser(userId);
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> unfollowUser(String userId) async {
    state = const AsyncValue.loading();
    try {
      await _service.unfollowUser(userId);
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }
}

final followNotifierProvider =
    StateNotifierProvider<FollowNotifier, AsyncValue<void>>((ref) {
  final service = ref.watch(peopleToFollowServiceProvider);
  return FollowNotifier(service);
});
