🔄 MIGRATION GUIDE - PostsNotifier API Changes

## ❌ DEPRECATED Methods (No longer exist)

These methods have been removed from PostsNotifier:

| Old Method | Why Removed | What to do instead |
|-----------|-------------|-------------------|
| `loadFeed(myId)` | Auto-loads on init | Remove call - happens automatically |
| `addComment(postId)` | No state change needed | Just call CommentService directly |
| `toggleLike(postId, bool)` | Renamed | Use `setLiked(postId, bool)` |
| `incrementViews()` | Removed | Database handles automatically |
| `incrementShares()` | Removed | Database handles automatically |
| `incrementComments()` | Removed | Database handles automatically |
| `refreshPosts()` | Removed | Remove call - use realtime only |
| `loadNextPage()` | Removed | Pagination not implemented |

---

## ✅ AVAILABLE Methods Now

### 1. Constructor (Automatic)
```dart
PostsNotifier(this.ref) : super([]) {
  _loadPosts();        // ✅ Auto-loaded
  _initRealtime();     // ✅ Auto-subscribed
}
```

**What happens:**
- Loads feed once from `get_home_feed` RPC
- Subscribes to posts table realtime updates
- No manual call needed!

### 2. `setLiked(postId, value)` - Update UI state only
```dart
void setLiked(String postId, bool value)
```

**Use when:**
- User taps like/unlike button
- Update UI immediately for feedback
- Don't pass to likesCount!

**Example:**
```dart
final notifier = ref.read(postsProvider.notifier);
notifier.setLiked(postId, true);  // ✅ UI feedback only
```

### 3. `deletePost(postId)` - Remove from feed
```dart
void deletePost(String postId)
```

**Use when:**
- Post is deleted from database
- Realtime fires OR after manual delete

**Example:**
```dart
final notifier = ref.read(postsProvider.notifier);
notifier.deletePost(postId);
```

### 4. `getPost(postId)` - Retrieve single post
```dart
PostModel? getPost(String postId)
```

**Use when:**
- Need to find a post in feed

**Example:**
```dart
final notifier = ref.read(postsProvider.notifier);
final post = notifier.getPost(postId);
```

---

## ❌ DON'T DO THIS ANYMORE

### ❌ Calling loadFeed()
```dart
// ❌ OLD - DON'T CALL THIS
ref.read(postsProvider.notifier).loadFeed(myId);
```

**Why?** PostsNotifier loads automatically in constructor

**Fix:** Just remove the call
```dart
// ✅ NEW - AUTO-LOADS ON INIT
// (nothing to call!)
```

---

### ❌ Calling addComment()
```dart
// ❌ OLD
ref.read(postsProvider.notifier).addComment(postId);
```

**Why?** No state change needed - DB triggers handle counts

**Fix:** Call CommentService directly + realtime updates
```dart
// ✅ NEW
final commentService = CommentService();
await commentService.addComment(postId, text);
// Realtime will update count via _onPostUpdate()
```

---

### ❌ Calling toggleLike()
```dart
// ❌ OLD
ref.read(postsProvider.notifier).toggleLike(postId, true);
```

**Why?** Renamed to setLiked() for clarity

**Fix:** Use setLiked() instead
```dart
// ✅ NEW
final notifier = ref.read(postsProvider.notifier);
notifier.setLiked(postId, true);
```

---

### ❌ Incrementing counts manually
```dart
// ❌ OLD - Don't increment/decrement manually!
ref.read(postsProvider.notifier).incrementViews(postId);
ref.read(postsProvider.notifier).incrementComments(postId);
ref.read(postsProvider.notifier).incrementShares(postId);
```

**Why?** Database triggers handle this automatically

**Fix:** Let realtime updates handle it
```dart
// ✅ NEW - Database handles everything
// Just insert data to DB, realtime updates the counts
await commentService.addComment(postId, text);
// Realtime: _onPostUpdate() → counts updated automatically
```

---

## 📋 Complete Example: Like Flow

### OLD WAY (DON'T DO THIS)
```dart
// ❌ OLD architecture - lots of manual sync
final notifier = ref.read(postsProvider.notifier);
notifier.toggleLike(postId, true);  // Manual state update
// Then call service...
await likeService.like(postId);
// Then refresh?
ref.invalidate(postsProvider);
```

### NEW WAY (DO THIS)
```dart
// ✅ NEW architecture - clean separation
final notifier = ref.read(postsProvider.notifier);
final likeService = LikeService();

// 1. Update UI immediately for feedback
notifier.setLiked(postId, true);

// 2. Send to database
await likeService.like(postId);

// 3. Realtime updates count automatically!
// (PostsNotifier._onPostUpdate fires when DB triggers)
```

---

## 🔍 Where Counts Get Updated

### BEFORE (Manual synchronization - ❌)
```
User taps like
  ↓
Manual notifier.toggleLike() call
  ↓
Service updates DB
  ↓
Manual ref.invalidate(postsProvider)
  ↓
Reload entire feed
```

### NOW (Automatic via realtime - ✅)
```
User taps like
  ↓
notifier.setLiked() (UI feedback)
  ↓
LikeService.like() (DB insert)
  ↓
DB trigger updates likes_count in posts table
  ↓
Realtime fires _onPostUpdate()
  ↓
Count updates automatically!
```

---

## 📝 Files to Update

These files call deprecated methods and need fixes:

| File | Issue | Fix |
|------|-------|-----|
| `lib/screens/home/modern_home_screen.dart` | Calls loadFeed() | Remove the call |
| `lib/screens/home/modern_home_screen.dart` | Calls addComment() | Use CommentService directly |
| `lib/widgets/feed_post_item.dart` | Calls toggleLike() | Use setLiked() + LikeService |
| `lib/widgets/reel/reel_item.dart` | Calls multiple increments | Remove - DB handles automatically |
| `lib/widgets/comments/comments_bottom_sheet.dart` | Calls incrementComments() | Remove - DB handles automatically |
| And more... | Various deprecated calls | Use new API |

---

## ✨ Summary

**New Architecture Philosophy:**
- ❗ Flutter NEVER changes counts
- ❗ Flutter ONLY sends actions (like/comment)
- ❗ Flutter ONLY listens to posts updates
- ✅ Database = Authority
- ✅ Realtime = Automatic synchronization
