# ✅ MARK STORY AS VIEWED - EXACT CODE IMPLEMENTATION

## 📱 PART 1 — MARK STORY IN VIEWER

### Location: `lib/screens/story/story_viewer_screen.dart`

**The exact function:**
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

**How to call it:**
```dart
// Call when story becomes visible
_controller.addListener(() {
  markStoryViewed(_controller.currentStory.id);
});
```

---

## 7️⃣ PART 2 — CALL ON STORY CHANGE

### Pattern for PageView
```dart
PageView.builder(
  onPageChanged: (index) {
    final storyId = stories[index].id;
    markStoryViewed(storyId);  // Call ONCE per story
  },
  // ... rest of PageView
);
```

### Pattern for ChangeNotifier (our implementation)
```dart
@override
void initState() {
  super.initState();
  
  _controller = InstagramStoryController(widget.stories);
  
  // Listen when story changes
  _controller.addListener(_onStoryChanged);
  
  // Mark first story immediately
  _markStoryViewed(_controller.currentStory.id);
}

void _onStoryChanged() {
  _markStoryViewed(_controller.currentStory.id);
}

void _markStoryViewed(String storyId) {
  if (_markedStories.contains(storyId)) return;
  _markedStories.add(storyId);
  markStoryViewed(storyId);  // Call exact implementation
}
```

---

## 8️⃣ PART 3 — CHECK IF RING SHOULD GLOW

### SQL Functions Created
File: `supabase/migrations/008_story_functions.sql`

#### Function 1: `get_story_status()`
Returns total stories, viewed stories, and whether ring should glow
```sql
SELECT * FROM get_story_status('profile_user_id'::uuid);

-- Returns:
-- total_stories: BIGINT
-- viewed_stories: BIGINT
-- has_unseen: BOOLEAN
```

#### Function 2: `has_unseen_stories()`
Quick boolean check - does ring glow?
```sql
SELECT has_unseen_stories('profile_user_id'::uuid);

-- Returns: TRUE (ring glows) or FALSE (all viewed)
```

#### Function 3: `get_user_story_views()`
Get all users who viewed a story
```sql
SELECT * FROM get_user_story_views('story_id'::uuid);

-- Returns: viewer_id, username, viewed_at
```

---

## 📍 RING COLOR LOGIC (FLUTTER)

### Method 1: Using `get_story_status()`
```dart
final res = await supabase.rpc(
  'get_story_status',
  params: {'profile_user_id': profileUserId},
);

final totalStories = res['total_stories'] as int;
final viewedStories = res['viewed_stories'] as int;
final hasUnseenStories = res['has_unseen'] as bool;

final ringColor = hasUnseenStories 
  ? Colors.pink      // 🔴 Glow - has unseen stories
  : Colors.blue;     // 🔵 No glow - all stories viewed
```

### Method 2: Using `has_unseen_stories()` (simpler)
```dart
final hasUnseen = await supabase.rpc(
  'has_unseen_stories',
  params: {'profile_user_id': profileUserId},
) as bool;

final ringColor = hasUnseen ? Colors.pink : Colors.blue;
```

### Method 3: Using StoryService (recommended)
```dart
final storyService = StoryService();
final hasUnseen = await storyService.hasUnseenStories(profileUserId);

final ringColor = hasUnseen ? Colors.pink : Colors.blue;

// Or get detailed status:
final status = await storyService.getStoryStatus(profileUserId);
debugPrint('Total: ${status['total_stories']}, Viewed: ${status['viewed_stories']}');
```

---

## 🧪 DATABASE SCHEMA (REQUIRED)

```sql
-- stories table (must exist)
CREATE TABLE stories (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL,
  media_url TEXT NOT NULL,
  media_type TEXT,
  created_at TIMESTAMP,
  expires_at TIMESTAMP  -- CRITICAL: must be > NOW() for active stories
);

-- story_views table (must exist)
CREATE TABLE story_views (
  id UUID PRIMARY KEY,
  story_id UUID NOT NULL REFERENCES stories(id),
  viewer_id UUID NOT NULL REFERENCES profiles(id),
  viewed_at TIMESTAMP DEFAULT NOW()
);
```

---

## ✅ SUMMARY

| Step | What | Where | Key Point |
|------|------|-------|-----------|
| 1 | Create `markStoryViewed()` | story_viewer_screen.dart | Exact code provided |
| 2 | Call on story change | Any story navigation | Use listener/onPageChanged |
| 3 | Create SQL functions | 008_story_functions.sql | Already created |
| 4 | Add Dart methods | story_service.dart | Already added |
| 5 | Determine ring color | stories_bar.dart | Use `hasUnseenStories()` |
| 6 | Update UI | stories_bar.dart | Pink if unseen, Blue if all viewed |

---

## 🚀 QUICK INTEGRATION CHECKLIST

- [x] `markStoryViewed()` in story_viewer_screen.dart
- [x] Listener on `_controller` to call on story change
- [x] SQL functions in 008_story_functions.sql
- [x] StoryService methods: `getStoryStatus()`, `hasUnseenStories()`, `getStoryViewers()`
- [ ] Update stories_bar.dart to use `hasUnseenStories()` for ring color
- [ ] Test: View some stories → ring should turn blue
- [ ] Test: Logout/Login → ring should show pink again

---

## 📊 Data Flow

```
User opens story viewer
  ↓
markStoryViewed(storyId) called
  ↓
INSERT/UPSERT into story_views
  ↓
User taps next story
  ↓
_onStoryChanged() → markStoryViewed(nextStoryId)
  ↓
User closes viewer
  ↓
UI refreshes stories
  ↓
get_story_status() returns has_unseen = FALSE
  ↓
Ring color changes: pink → blue ✅
```

---

## 🔍 Debug Output
```
✅ Story abc123 marked as viewed by user_xyz
✅ Story def456 marked as viewed by user_xyz
✅ Story ghi789 marked as viewed by user_xyz
📍 Ring status for user_123: 🔵 BLUE (all viewed)
```
