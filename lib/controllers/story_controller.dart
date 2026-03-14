import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:developer' as developer;
import '../models/story.dart';

/// 📱 GLOBAL STORY STATE - Single source of truth for all stories
/// Manages story list and notifies UI of changes
class StoryController extends ChangeNotifier {
  final List<Story> _stories = [];
  final Map<String, List<Story>> _storiesByUser = {};
  
  // ✅ FIX 1 — Store RPC result in dedicated variable
  List<Map<String, dynamic>> _storyRings = [];

  List<Story> get stories => _stories;
  Map<String, List<Story>> get storiesByUser => _storiesByUser;
  List<Map<String, dynamic>> get storyRings => _storyRings;

  /// Set initial stories from database (call once on app start)
  void setInitialStories(List<Story> stories) {
    _stories
      ..clear()
      ..addAll(stories);
    _groupStoriesByUser();
    notifyListeners(); // 🔥 CRITICAL - rebuild all listeners
  }

  /// Replace entire story list (for refetch or reload)
  void setStories(List<Story> newStories) {
    _stories
      ..clear()
      ..addAll(newStories);
    _groupStoriesByUser();
    notifyListeners(); // 🔥 CRITICAL - rebuild all listeners
  }

  /// Add a new story to the top of the list (for new uploads)
  void addStory(Story story) {
    _stories.insert(0, story);
    _groupStoriesByUser();
    notifyListeners(); // 🔥 CRITICAL - rebuild all listeners
  }

  /// Update a specific story (e.g., mark as seen)
  void updateStory(String storyId, Story updatedStory) {
    final index = _stories.indexWhere((s) => s.id == storyId);
    if (index != -1) {
      _stories[index] = updatedStory;
      _groupStoriesByUser();
      notifyListeners(); // 🔥 CRITICAL - rebuild all listeners
    }
  }

  /// Remove a story (when deleted)
  void removeStory(String storyId) {
    _stories.removeWhere((s) => s.id == storyId);
    _groupStoriesByUser();
    notifyListeners(); // 🔥 CRITICAL - rebuild all listeners
  }

  /// Group stories by user for display
  void _groupStoriesByUser() {
    _storiesByUser.clear();
    for (final story in _stories) {
      if (!_storiesByUser.containsKey(story.userId)) {
        _storiesByUser[story.userId] = [];
      }
      _storiesByUser[story.userId]!.add(story);
    }
  }
  /// Clear all stories (logout)
  void clear() {
    _stories.clear();
    _storiesByUser.clear();
    _storyRings.clear();
    notifyListeners();
  }

  /// ✅ FIX 1 — Load story rings from RPC (ONLY SOURCE OF TRUTH)
  /// Call on app init and after story viewing closes
  Future<void> loadStoryRings() async {
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) {
        developer.log('❌ User not authenticated');
        return;
      }

      developer.log('📱 Loading story rings from RPC...');
      
      final res = await Supabase.instance.client.rpc(
        'get_story_rings',
        params: {
          'current_user_id': userId,
        },
      );

      // ⚠️ MUST reassign to new list (not modify in-place)
      _storyRings = List<Map<String, dynamic>>.from(res as List);
      
      developer.log('✅ Story rings loaded: ${_storyRings.length} users');
      for (final ring in _storyRings) {
        developer.log('   user_id: ${ring['user_id']}, total: ${ring['total_stories']}, seen: ${ring['seen_stories']}');
      }
      
      notifyListeners(); // 🔥 CRITICAL - rebuild UI with RPC data
    } catch (e) {
      developer.log('❌ Error loading story rings: $e');
    }
  }
}
