# 📍 EXACT IMPLEMENTATION REFERENCE

## The 3-Part Implementation

### ✅ PART 1: Story Viewer Screen
**Location:** `lib/screens/story/story_viewer_screen.dart`

**Exact function (copy-paste ready):**
```dart
/// ✅ EXACT IMPLEMENTATION: Mark story as viewed
/// Call ONCE per story, NOT in build()
/// Called when story becomes visible (onPageChanged or first frame)
Future<void> markStoryViewed(String storyId) async {
  final userId = Supabase.instance.client.auth.currentUser?.id;
  if (userId == null) return;

  try {
    await Supabase.instance.client.from('story_views').upsert({
      'story_id': storyId,
      'viewer_id': userId,
    });
    debugPrint('✅ Story $storyId marked as viewed by $userId');
  } catch (e) {
    debugPrint('❌ Error marking story as viewed: $e');
  }
}
```

**How it's called (in place):**
```dart
@override
void initState() {
  super.initState();
  
  _controller = InstagramStoryController(widget.stories);
  _controller.currentIndex = widget.initialIndex;
  
  // ✅ CRITICAL: Listen when story changes
  _controller.addListener(_onStoryChanged);
  
  _controller.start();
  
  // Mark first story
  _markStoryViewed(_controller.currentStory.id);
}

/// Called when story index changes
void _onStoryChanged() {
  _markStoryViewed(_controller.currentStory.id);
}

/// Internal wrapper with deduplication
void _markStoryViewed(String storyId) {
  if (_markedStories.contains(storyId)) return;
  _markedStories.add(storyId);
  markStoryViewed(storyId);  // Call exact implementation
}
```

---

### ✅ PART 2: SQL Functions
**Location:** `supabase/migrations/008_story_functions.sql`

**Function to get ring status:**
```sql
CREATE OR REPLACE FUNCTION get_story_status(profile_user_id UUID)
RETURNS TABLE(
  total_stories BIGINT,
  viewed_stories BIGINT,
  has_unseen BOOLEAN
)
LANGUAGE SQL
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    COUNT(s.id)::BIGINT as total_stories,
    COUNT(v.story_id)::BIGINT as viewed_stories,
    COUNT(s.id) > COUNT(v.story_id) as has_unseen
  FROM stories s
  LEFT JOIN story_views v
    ON v.story_id = s.id
    AND v.viewer_id = auth.uid()
  WHERE s.user_id = profile_user_id
    AND s.expires_at > NOW()
  GROUP BY s.user_id;
$$;
```

**Function for simple ring check:**
```sql
CREATE OR REPLACE FUNCTION has_unseen_stories(profile_user_id UUID)
RETURNS BOOLEAN
LANGUAGE SQL
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    COUNT(s.id) > COUNT(v.story_id)
  FROM stories s
  LEFT JOIN story_views v
    ON v.story_id = s.id
    AND v.viewer_id = auth.uid()
  WHERE s.user_id = profile_user_id
    AND s.expires_at > NOW();
$$;
```

---

### ✅ PART 3: Check Ring Status
**Location:** `lib/services/story_service.dart`

**Method 1: Get detailed status**
```dart
/// Get story viewing status for a user
Future<Map<String, dynamic>?> getStoryStatus(String profileUserId) async {
  try {
    final res = await supabase.rpc(
      'get_story_status',
      params: {'profile_user_id': profileUserId},
    );

    if (res == null || (res as List).isEmpty) {
      return null;
    }

    final data = (res as List).first as Map<String, dynamic>;
    developer.log('✅ Story status: total=${data['total_stories']}, viewed=${data['viewed_stories']}, hasUnseen=${data['has_unseen']}');
    return data;
  } catch (e) {
    developer.log('❌ Error getting story status: $e');
    return null;
  }
}
```

**Method 2: Quick ring check (recommended)**
```dart
/// Quick check - does user have unseen stories?
/// Returns TRUE if ring should glow (pink), FALSE if all viewed (blue)
Future<bool> hasUnseenStories(String profileUserId) async {
  try {
    final res = await supabase.rpc(
      'has_unseen_stories',
      params: {'profile_user_id': profileUserId},
    );

    final hasUnseen = res as bool? ?? false;
    developer.log('📍 Ring status for $profileUserId: ${hasUnseen ? '🔴 PINK (unseen)' : '🔵 BLUE (all viewed)'}');
    return hasUnseen;
  } catch (e) {
    developer.log('❌ Error checking unseen stories: $e');
    return false;
  }
}
```

---

## 🎯 How To Use In Stories Bar

### Current Code (BEFORE)
```dart
// Bad: Only checks if ANY story is in seenBy list
final hasUnseenStory = !userStories.every(
  (story) => story.seenBy.contains(currentUserId),
);
final ringColor = hasUnseenStory ? Colors.pink : Colors.blue;
```

### Updated Code (AFTER)
```dart
// Good: Uses SQL to check ALL stories
final storyService = StoryService();
final hasUnseen = await storyService.hasUnseenStories(userId);
final ringColor = hasUnseen ? Colors.pink : Colors.blue;
```

---

## 📦 Data Schema (Must Exist)

```sql
-- Stories table
CREATE TABLE stories (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL,
  media_url TEXT NOT NULL,
  media_type TEXT,
  created_at TIMESTAMP WITH TIME ZONE,
  expires_at TIMESTAMP WITH TIME ZONE  -- ⭐ CRITICAL
);

-- Story views table
CREATE TABLE story_views (
  id UUID PRIMARY KEY,
  story_id UUID NOT NULL REFERENCES stories(id),
  viewer_id UUID NOT NULL,
  viewed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

---

## ⚡ Quick Integration Guide

**1. In story viewer:**
```dart
// Call this function when story becomes visible
Future<void> markStoryViewed(String storyId) async {
  final userId = Supabase.instance.client.auth.currentUser?.id;
  if (userId == null) return;

  await Supabase.instance.client.from('story_views').upsert({
    'story_id': storyId,
    'viewer_id': userId,
  });
}
```

**2. In stories bar (for ring color):**
```dart
// Check if ring should glow
final hasUnseen = await StoryService().hasUnseenStories(userId);
final ringColor = hasUnseen ? Colors.pink : Colors.blue;
```

**3. Database:**
- Create migration `008_story_functions.sql`
- Run migration to create SQL functions
- Done! ✅

---

## 🚨 KEY POINTS

✅ Call `markStoryViewed()` ONCE per story (not per rebuild)  
✅ Call when story becomes visible (initState, onPageChanged, or listener)  
✅ Stories must have `expires_at > NOW()` to count as "active"  
✅ Use `has_unseen_stories()` for simple ring color  
✅ Pink ring = has unseen stories  
✅ Blue ring = all stories viewed  

---

## 📊 Status

- ✅ Part 1: markStoryViewed() implemented
- ✅ Part 2: SQL functions created
- ✅ Part 3: Service methods added
- ⏳ Part 4: Update stories bar ring color (next)

Ready to integrate into stories bar! 🚀
