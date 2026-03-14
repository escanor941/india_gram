⚡ QUICK REFERENCE - Final Architecture

## The Rule

```
Flutter NEVER changes counts
Flutter ONLY sends actions
Database = Authority
```

---

## How It Works

### User Likes Post

```
┌─────────┐
│ UI Tap  │
└────┬────┘
     │
     ↓
┌────────────────────────────┐
│ setLiked(postId, true)     │ ← Update UI immediately
│ (PostsNotifier)            │   Heart turns red NOW
└────────────────────────────┘
     │
     ↓
┌────────────────────────────┐
│ await like(postId)         │ ← Send to DB
│ (LikeService)              │
│ INSERT likes table         │
└────────────────────────────┘
     │
     ↓
┌────────────────────────────┐
│ DB Trigger                 │ ← Database updates count
│ UPDATE posts.likes_count   │
│ WHERE post_id = ...        │
└────────────────────────────┘
     │
     ↓
┌────────────────────────────┐
│ Realtime Event             │ ← Flutter receives update
│ _onPostUpdate()            │   Count +1 NOW
└────────────────────────────┘
```

**Timeline:**
- 0ms: UI updates (red heart) ✅
- 50ms: DB insert completes
- 100-200ms: Count updates via realtime ✅

---

## Code Examples

### ❤️ Like Button

```dart
LikeButton(postId: postId)
```

That's it! The button:
- Gets post from postsProvider
- Shows isLiked from provider
- Shows likesCount from provider
- On tap: setLiked() → LikeService.like()
- Realtime updates count

### 💬 Add Comment

```dart
final service = CommentService();
await service.addComment(postId, text);
// That's it! Count updates via realtime
```

### ❌ Unlike

```dart
if (post.isLiked) {
  notifier.setLiked(postId, false);
  await likeService.unlike(postId);
}
```

---

## Do's ✅

- ✅ Call `setLiked()` for UI feedback
- ✅ Call LikeService for DB operation
- ✅ Let realtime update counts
- ✅ Display counts from provider
- ✅ Watch postsProvider for updates

## Don'ts ❌

- ❌ Manually increment/decrement counts
- ❌ Call `loadFeed()` (auto-loads)
- ❌ Call `addComment()` (use service)
- ❌ Call `refreshPosts()` (use realtime)
- ❌ Modify counts in state

---

## PostsNotifier Methods

```dart
// Constructor (auto-called)
PostsNotifier(this.ref) : super([]) {
  _loadPosts();     // Load feed once
  _initRealtime();  // Subscribe to posts
}

// Use these:
setLiked(postId, value)        // UI feedback only
deletePost(postId)              // Remove from feed
getPost(postId)                 // Find a post

// Automatic (DO NOT CALL):
_loadPosts()     // Auto-called on init
_initRealtime()  // Auto-called on init
_onPostUpdate()  // Auto-called on realtime event
```

---

## Watch vs Read

```dart
// ✅ Watch (updates UI when state changes)
final posts = ref.watch(postsProvider);

// ✅ Read (get state without watching)
final notifier = ref.read(postsProvider.notifier);

// Use watch: Display data
// Use read: Modify state
```

---

## Files Reference

| What | File | Use |
|------|------|-----|
| Like/Unlike | `like_service.dart` | `LikeService().like/unlike()` |
| Add/Delete Comment | `comment_service.dart` | `CommentService().addComment()` |
| Central State | `post_provider.dart` | `ref.watch(postsProvider)` |
| Like Button | `like_button.dart` | `LikeButton(postId)` |
| Post Display | `post_card.dart` | `PostCard(post, ...)` |

---

## Database

```sql
posts table:
- id
- likes_count  ← Updated by DB trigger
- comments_count ← Updated by DB trigger
- is_liked ← FROM likes table via RPC

likes table:
- post_id
- user_id

comments table:
- id
- post_id
- user_id
- text
```

---

## Realtime

```dart
// Subscribe to posts table only
_supabase
  .channel('posts-channel')
  .onPostgresChanges(
    event: PostgresChangeEvent.update,
    schema: 'public',
    table: 'posts',  // ← ONLY posts
    callback: (payload) {
      _onPostUpdate(payload.newRecord);
    },
  )
  .subscribe();
```

**Key:** Listen to posts only (counts come from there)

---

## Errors & Fixes

| Error | Fix |
|-------|-----|
| Call to unknown method loadFeed() | Remove the call - auto-loads |
| Call to unknown method toggleLike() | Use setLiked() instead |
| Call to unknown method incrementComments() | Remove - DB handles |
| Count not updating | Check realtime subscription |
| Double count | Check DB - should only have 1 row |

---

## Test Checklist

- [ ] Like a post → heart red immediately
- [ ] Count updates 1-2 seconds later
- [ ] Like from Device B → updates on Device A in 1-2 sec
- [ ] Add comment → count increases
- [ ] Delete comment → count decreases
- [ ] No duplicate rows in likes/comments
- [ ] Reload app → data persists

---

## Remember

> **Flutter is the VIEWER and SENDER**
> 
> Database is the AUTHORITY
> 
> Realtime is the CONNECTOR
> 
> **Never mutate counts in Flutter**
