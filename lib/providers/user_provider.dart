import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/user_model.dart';
import '../data/mock_data.dart';

// Current user provider
final currentUserProvider = StateProvider<UserModel>((ref) {
  return MockData.currentUser;
});

// All users provider
final usersProvider = StateProvider<List<UserModel>>((ref) {
  return MockData.users;
});

// Toggle follow state
final followProvider = StateNotifierProvider<FollowNotifier, Map<String, bool>>((ref) {
  return FollowNotifier();
});

class FollowNotifier extends StateNotifier<Map<String, bool>> {
  FollowNotifier() : super({});

  void toggleFollow(String userId) {
    state = {
      ...state,
      userId: !(state[userId] ?? false),
    };
  }

  bool isFollowing(String userId) {
    return state[userId] ?? false;
  }
}
