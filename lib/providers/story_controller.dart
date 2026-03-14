import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/story.dart';

/// 🔥 GLOBAL STORY STATE - Single source of truth
/// Stories are ALWAYS fetched from database, never from memory alone
class StoryController extends ChangeNotifier {
  final List<Story> _stories = [];
  bool _isLoading = false;
  String? _currentUserAvatarUrl;
  
  // ✅ SIMPLIFIED: Just store which stories the current user has viewed
  Set<String> _viewedStoryIds = {};  // O(1) lookup for ring colors

  List<Story> get stories => _stories;
  bool get isLoading => _isLoading;
  Set<String> get viewedStoryIds => _viewedStoryIds;
  String? get currentUserAvatarUrl => _currentUserAvatarUrl;

  final supabase = Supabase.instance.client;

  /// 🟢 CRITICAL: Fetch stories from database
  /// This is the ONLY source for story rings
  /// Call this:
  /// - On app start
  /// - When home screen opens
  /// - After uploading a new story
  Future<void> fetchStories() async {
    debugPrint('🎬 [STORY_CONTROLLER] fetchStories() CALLED');
    try {
      _isLoading = true;
      notifyListeners();

      final currentUserId = supabase.auth.currentUser?.id;
      if (currentUserId == null) {
        debugPrint('❌ User not authenticated');
        _stories.clear();
        _currentUserAvatarUrl = null;
        _isLoading = false;
        notifyListeners();
        return;
      }

      try {
        final myProfile = await supabase
            .from('profiles')
            .select('profile_photo_url, avatar_url')
            .eq('id', currentUserId)
            .maybeSingle();

        _currentUserAvatarUrl =
            (myProfile?['profile_photo_url'] as String?) ??
            (myProfile?['avatar_url'] as String?);
      } catch (_) {
        _currentUserAvatarUrl = null;
      }

      debugPrint('🎬 [STORY_CONTROLLER] Querying Supabase for stories...');

      // 🟢 INSTAGRAM QUERY: Fetch non-expired stories including own
      // Query just stories table first - we'll fetch views separately
      final response = await supabase
          .from('stories')
          .select(
            '''
            id,
            user_id,
            media_url,
            media_type,
            created_at,
            expires_at,
            profiles:user_id (
              id,
              username,
              profile_photo_url,
              avatar_url
            )
            '''
          )
          .gt('expires_at', DateTime.now().toIso8601String())
          .order('created_at', ascending: false)
          .limit(5);  // ✅ Set max limit to 5 stories as requested

      debugPrint('✅ Fetched ${response.length} active stories from DB');

      // Convert to Story objects and fetch story_views separately
      final fetchedStories = <Story>[];
      
      for (int idx = 0; idx < (response as List).length; idx++) {
        try {
          final item = response[idx];
          final storyId = item['id'] as String;
          final username = item['profiles']?['username'] ?? 'Unknown';
          
          debugPrint('📥 [$idx/${response.length}] Loading story: $storyId ($username)...');
          
          // Extract profile data
          final profile = item['profiles'] as Map<String, dynamic>?;
          
          // Fetch story views for this story
          final viewsResponse = await supabase
              .from('story_views')
              .select('viewer_id')
              .eq('story_id', storyId)
              .timeout(
                const Duration(seconds: 5),
                onTimeout: () {
                  debugPrint('⚠️ story_views query TIMEOUT for $storyId');
                  return [];
                },
              );
          
          final seenByList = (viewsResponse as List)
              .map((v) => v['viewer_id'] as String)
              .toList();

          final story = Story(
            id: storyId,
            userId: item['user_id'] as String,
            mediaUrl: item['media_url'] as String,
            mediaType: item['media_type'] as String? ?? 'image',
            createdAt: DateTime.parse(item['created_at'] as String),
            expiresAt: DateTime.parse(item['expires_at'] as String),
            username: profile?['username'] as String?,
            avatarUrl: (profile?['profile_photo_url'] as String?) ??
                (profile?['avatar_url'] as String?),
            seenBy: seenByList,
          );
          debugPrint('✅ [$idx] Parsed story: $username');
          fetchedStories.add(story);
        } catch (e) {
          debugPrint('❌ [$idx] Failed to parse story: $e');
          continue;
        }
      }

      _stories
        ..clear()
        ..addAll(fetchedStories);

      debugPrint('📊 StoryController now has ${_stories.length} stories (fetched ${response.length})');
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Error fetching stories: $e');
      _stories.clear();
      notifyListeners();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Update a specific story (e.g., mark as seen)
  void updateStory(String storyId, Story updatedStory) {
    final index = _stories.indexWhere((s) => s.id == storyId);
    if (index != -1) {
      _stories[index] = updatedStory;
      notifyListeners();
    }
  }

  /// Clear all stories (logout)
  void clear() {
    _stories.clear();
    _viewedStoryIds.clear();
    notifyListeners();
  }

  /// ✅ STEP 1 — Get all story IDs viewed by current user (ONE QUERY)
  /// Fast O(1) lookup for ring colors
  Future<void> loadViewedStoryIds() async {
    try {
      final uid = supabase.auth.currentUser?.id;
      if (uid == null) {
        debugPrint('❌ [VIEWED_IDS] User not authenticated');
        return;
      }

      debugPrint('========== 🟡 LOAD_VIEWED_IDS START ==========');
      debugPrint('📱 [VIEWED_IDS] Fetching story views for user: $uid');
      
      final res = await supabase
          .from('story_views')
          .select('story_id')
          .eq('viewer_id', uid);

      debugPrint('✅ [VIEWED_IDS] Query returned ${(res as List).length} viewed stories');
      
      // Convert to Set for O(1) lookup
      _viewedStoryIds = (res as List)
          .map<String>((e) => e['story_id'] as String)
          .toSet();

      debugPrint('✅ [VIEWED_IDS] Stored ${_viewedStoryIds.length} story IDs in Set');
      for (final id in _viewedStoryIds.take(5)) {
        debugPrint('   📌 $id');
      }
      if (_viewedStoryIds.length > 5) {
        debugPrint('   ... and ${_viewedStoryIds.length - 5} more');
      }
      
      debugPrint('🔔 [VIEWED_IDS] Calling notifyListeners()');
      notifyListeners();
      debugPrint('========== 🟢 LOAD_VIEWED_IDS END ==========');
    } catch (e) {
      debugPrint('❌ [VIEWED_IDS] ERROR: $e');
      debugPrint('❌ [VIEWED_IDS] Stack: ${StackTrace.current}');
      debugPrint('========== 🔴 LOAD_VIEWED_IDS FAILED ==========');
    }
  }

  /// ✅ Mark a story as viewed and refresh the set
  Future<void> markStoryViewedAndRefresh(String storyId) async {
    try {
      final uid = supabase.auth.currentUser?.id;
      if (uid == null) return;

      debugPrint('========== 🟡 MARK_AND_REFRESH START ==========');
      debugPrint('📌 [MARK] Upserting view: story=$storyId, user=$uid');
      
      // UPSERT to handle duplicate views
      await supabase.from('story_views').upsert({
        'story_id': storyId,
        'viewer_id': uid,
        'viewed_at': DateTime.now().toIso8601String(),
      }).select();

      debugPrint('✅ [MARK] UPSERT successful');
      debugPrint('⏳ [MARK] Waiting 1000ms for database sync...');
      await Future.delayed(const Duration(milliseconds: 1000));
      
      // Refresh the viewed IDs set
      debugPrint('🔄 [MARK] Reloading viewed story IDs...');
      await loadViewedStoryIds();
      
      debugPrint('========== 🟢 MARK_AND_REFRESH END ==========');
    } catch (e) {
      debugPrint('❌ [MARK] Error: $e');
      debugPrint('❌ [MARK] Stack: ${StackTrace.current}');
      // Continue anyway - story is still viewed
      debugPrint('⚠️ [MARK] Continuing despite error');
      debugPrint('========== 🔴 MARK_AND_REFRESH FAILED ==========');
    }
  }

  /// ✅ Delete a story (only owner can delete)
  Future<void> deleteStory(String storyId) async {
    try {
      final uid = supabase.auth.currentUser?.id;
      if (uid == null) {
        debugPrint('❌ [DELETE] User not authenticated');
        return;
      }

      debugPrint('========== 🟡 DELETE_STORY START ==========');
      debugPrint('🗑️ [DELETE] Deleting story: $storyId');
      
      // Delete from database
      await supabase
          .from('stories')
          .delete()
          .eq('id', storyId);

      debugPrint('✅ [DELETE] Story deleted from database');
      
      // Refresh the stories list
      debugPrint('🔄 [DELETE] Refreshing stories...');
      await fetchStories();
      
      // Refresh viewed story IDs
      debugPrint('🔄 [DELETE] Refreshing viewed story IDs...');
      await loadViewedStoryIds();
      
      debugPrint('🔔 [DELETE] Calling notifyListeners()');
      notifyListeners();
      debugPrint('========== 🟢 DELETE_STORY END ==========');
    } catch (e) {
      debugPrint('❌ [DELETE] Error: $e');
      debugPrint('❌ [DELETE] Stack: ${StackTrace.current}');
      debugPrint('========== 🔴 DELETE_STORY FAILED ==========');
    }
  }
}

