import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/story.dart';
import '../services/story_service.dart';

/// 📖 Story Service Provider
final storyServiceProvider = Provider<StoryService>((ref) {
  return StoryService();
});

/// 📖 Stories grouped by user (Map<userId, List<Story>>)
final storiesByUserProvider =
    FutureProvider<Map<String, List<Story>>>((ref) async {
  final storyService = ref.watch(storyServiceProvider);
  return await storyService.fetchStoriesByUser();
});

/// 📖 Stories for a specific user
final userStoriesProvider =
    FutureProvider.family<List<Story>, String>((ref, userId) async {
  final storyService = ref.watch(storyServiceProvider);
  return await storyService.fetchUserStories(userId);
});
