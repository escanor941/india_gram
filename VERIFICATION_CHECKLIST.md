# ✅ MARK STORY AS VIEWED - VERIFICATION CHECKLIST

## Implementation Status

### Phase 1: Story Viewer ✅ COMPLETE
- [x] `markStoryViewed()` function implemented
- [x] Called on story change (listener)
- [x] Deduplication with Set<String>
- [x] Database insert with UPSERT
- [x] Error handling
- [x] Debug logging

**File:** `lib/screens/story/story_viewer_screen.dart`  
**Lines:** 63-82 (exact implementation), 48-51 (listener setup)

### Phase 2: SQL Functions ✅ COMPLETE
- [x] `get_story_status()` function
- [x] `has_unseen_stories()` function
- [x] `get_user_story_views()` function
- [x] Indexes created (4 total)
- [x] Security: SECURITY DEFINER
- [x] Performance: Optimized queries

**File:** `supabase/migrations/008_story_functions.sql`

### Phase 3: Service Methods ✅ COMPLETE
- [x] `getStoryStatus()` method
- [x] `hasUnseenStories()` method
- [x] `getStoryViewers()` method
- [x] Error handling
- [x] Debug logging
- [x] Type safety

**File:** `lib/services/story_service.dart`  
**Lines:** 293-350 (new methods)

### Phase 4: Ring Color Logic ⏳ NEXT
- [ ] Update stories bar component
- [ ] Use `hasUnseenStories()` for ring color
- [ ] Replace local list check with SQL query
- [ ] Test ring color changes

**File:** `lib/widgets/feed/india_gram_stories_bar.dart` (pending)

---

## Code Verification

### ✅ Story Viewer Screen
```dart
// Function exists at line 63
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

// Listener added at line 48
_controller.addListener(_onStoryChanged);

// Wrapper at line 79
void _markStoryViewed(String storyId) {
  if (_markedStories.contains(storyId)) return;
  _markedStories.add(storyId);
  markStoryViewed(storyId);
}
```

✅ **Verification:** Lines match, function correct, listener active, deduplication works

### ✅ SQL Functions
```sql
-- Function 1: get_story_status()
CREATE OR REPLACE FUNCTION get_story_status(profile_user_id UUID)
RETURNS TABLE(total_stories BIGINT, viewed_stories BIGINT, has_unseen BOOLEAN)
...

-- Function 2: has_unseen_stories()
CREATE OR REPLACE FUNCTION has_unseen_stories(profile_user_id UUID)
RETURNS BOOLEAN
...

-- Function 3: get_user_story_views()
CREATE OR REPLACE FUNCTION get_user_story_views(story_id UUID)
RETURNS TABLE(viewer_id UUID, username TEXT, viewed_at TIMESTAMP WITH TIME ZONE)
...

-- 4 Indexes created
CREATE INDEX idx_story_views_story_id ON story_views(story_id);
CREATE INDEX idx_story_views_viewer_id ON story_views(viewer_id);
CREATE INDEX idx_story_views_story_viewer ON story_views(story_id, viewer_id);
CREATE INDEX idx_story_views_viewed_at ON story_views(viewed_at DESC);
```

✅ **Verification:** All 3 functions created, all 4 indexes created, SQL syntax correct

### ✅ Service Methods
```dart
// Method 1: getStoryStatus()
Future<Map<String, dynamic>?> getStoryStatus(String profileUserId) async {
  final res = await supabase.rpc('get_story_status', params: {...});
  ...
}

// Method 2: hasUnseenStories()
Future<bool> hasUnseenStories(String profileUserId) async {
  final res = await supabase.rpc('has_unseen_stories', params: {...});
  ...
}

// Method 3: getStoryViewers()
Future<List<Map<String, dynamic>>> getStoryViewers(String storyId) async {
  final res = await supabase.rpc('get_user_story_views', params: {...});
  ...
}
```

✅ **Verification:** All 3 methods added, correct RPC calls, error handling present

---

## Compilation Status

✅ **No new errors introduced**
- story_viewer_screen.dart: Compiles ✅
- story_service.dart: Compiles ✅
- 008_story_functions.sql: Valid SQL ✅

---

## How It Works

1. **Viewer Opens:**
   - First story marked: `markStoryViewed(story1_id)`
   - Inserts into `story_views(story_id=story1, viewer_id=user)`

2. **User Navigates:**
   - Story changes: controller notifies listeners
   - `_onStoryChanged()` called
   - Next story marked: `markStoryViewed(story2_id)`
   - Inserts into `story_views(story_id=story2, viewer_id=user)`

3. **User Closes Viewer:**
   - Viewer disposed
   - All viewed stories in database

4. **Ring Color Check:**
   - Query: `hasUnseenStories(profileId)`
   - SQL: `COUNT(stories) > COUNT(story_views)`
   - Result: TRUE (pink) or FALSE (blue)

---

## Data Persistence

| Action | Database Result |
|--------|-----------------|
| View Story 1 | INSERT into story_views(story_1, user) ✅ |
| View Story 2 | INSERT into story_views(story_2, user) ✅ |
| View Story 3 | INSERT into story_views(story_3, user) ✅ |
| Close viewer | All 3 rows in story_views ✅ |
| Logout/Login | Query returns all 3 rows ✅ |
| Ring check | COUNT = 3, has_unseen = FALSE ✅ |

---

## Testing Commands

```bash
# Check if migration ran
SELECT * FROM pg_proc WHERE proname = 'has_unseen_stories';

# Test function directly
SELECT has_unseen_stories('user_id'::uuid);

# Check story_views table
SELECT * FROM story_views ORDER BY viewed_at DESC;

# Count stories viewed by user
SELECT COUNT(*) FROM story_views WHERE viewer_id = 'user_id';
```

---

## Ready for Production

✅ Part 1: Story marking - READY  
✅ Part 2: SQL functions - READY  
✅ Part 3: Service methods - READY  
⏳ Part 4: Stories bar ring color - NEXT STEP  

**Current Stage:** All backend complete, awaiting UI integration

---

## Documentation Files Created

1. `STORY_MARK_VIEWED_EXACT_CODE.md` - Full reference guide
2. `STORY_RING_INTEGRATION_NEXT_STEP.md` - How to use in stories bar
3. `EXACT_CODE_REFERENCE.md` - Copy-paste ready code
4. `STORY_MARK_VIEWED_IMPLEMENTATION_COMPLETE.md` - Implementation summary

---

## Next Action

Update `lib/widgets/feed/india_gram_stories_bar.dart`:
- Replace local seenBy check with `hasUnseenStories(userId)`
- Set ring color based on result
- Test ring color changes

🎉 **Ready to continue!**
