# 🎬 Reel Likes & Comments - Quick Reference

## One System, Three Post Types

```
posts table (post_type = 'image' | 'video' | 'reel')
    ↓
likes table (any post_id works)
post_comments table (any post_id works)
    ↓
LikeService.toggleLike() (same function)
CommentService.addComment() (same function)
    ↓
ReelItem, FeedPostItem, ProfilePostItem use same services
```

---

## Files Changed

### ✨ NEW
- `lib/services/reel_service.dart` - fetchReels(), getReelLikeInfo(), etc.

### 🔄 UPDATED  
- `lib/widgets/reel/reel_item.dart` - Added like/comment loading, handlers
- `lib/widgets/reel/reel_overlay.dart` - Added real like/comment counts

### ✓ REUSED (No changes)
- `lib/services/like_service_v2.dart`
- `lib/services/comment_service_v2.dart`
- `lib/widgets/comment_bottom_sheet.dart`

---

## Implementation Pattern

### 1. Load Data (initState)
```dart
@override
void initState() {
  super.initState();
  _loadLikeInfo();
  _loadCommentCount();
}
```

### 2. Toggle Like (Optimistic UI)
```dart
void _handleLikeButton() async {
  final wasLiked = _isLiked;
  
  // Update UI immediately
  setState(() {
    _isLiked = !_isLiked;
    _likeCount += _isLiked ? 1 : -1;
  });
  
  try {
    await _likeService.toggleLike(widget.post.id);
  } catch (e) {
    // Rollback on error
    setState(() {
      _isLiked = wasLiked;
      _likeCount -= _isLiked ? 1 : -1;
    });
  }
}
```

### 3. Show Comments (Lazy Load)
```dart
void _showComments() {
  showModalBottomSheet(
    builder: (context) => CommentBottomSheet(
      postId: widget.post.id,
      currentUserId: currentUser.id,
    ),
  ).then((_) {
    _loadCommentCount(); // Refresh count
  });
}
```

---

## Key Functions

### ReelService
```dart
fetchReels() → List<Map>
fetchUserReels(userId) → List<Map>
getReelLikeInfo(reelId) → {isLiked, likeCount}
getReelCommentCount(reelId) → int
```

### LikeService (Works for Reels!)
```dart
toggleLike(postId) → bool (true = now liked)
isPostLiked(postId) → bool
getLikeCount(postId) → int
getLikeInfo(postId) → {isLiked, count}
getPostLikes(postId) → List<Profile>
```

### CommentService (Works for Reels!)
```dart
addComment(postId, text) → void
fetchComments(postId) → List<Comment>
getCommentCount(postId) → int
deleteComment(commentId, postId) → void
fetchCommentsPaginated(postId, limit, offset) → List<Comment>
```

---

## Common Patterns

### Get Like Status and Count Together
```dart
final likeInfo = await LikeService().getLikeInfo(reelId);
setState(() {
  _isLiked = likeInfo['isLiked'];
  _likeCount = likeInfo['count'];
});
```

### Fetch Comments with Profiles
```dart
final comments = await CommentService().fetchComments(reelId);
// Each comment has: id, content, created_at, profiles.username, avatar_url
```

### Increment Like Count (Optimistic)
```dart
setState(() {
  _likeCount = _isLiked ? _likeCount + 1 : _likeCount - 1;
  _isLiked = !_isLiked;
});
```

---

## Testing Checklist

- [ ] Like a reel (count updates instantly)
- [ ] Unlike a reel (count decreases instantly)
- [ ] Refresh page (like state persists)
- [ ] Add comment (appears in list immediately)
- [ ] Delete own comment (disappears immediately)
- [ ] Comment count updates when modal closes
- [ ] Like button disables while loading (no double-tap)
- [ ] Error messages show if network fails

---

## Architecture Diagram

```
ReelItem
├── initState()
│   ├── _loadLikeInfo() → LikeService
│   └── _loadCommentCount() → CommentService
│
├── _handleLikeButton()
│   └── LikeService.toggleLike() [optimistic UI]
│
├── _showComments()
│   └── CommentBottomSheet
│       └── CommentService.fetchComments()
│
└── ReelOverlay
    ├── Like Button (with real count)
    ├── Comment Button (with real count)
    └── Share Button
```

---

## Database Schema (No Changes)

```sql
-- Already exists, works for all post types
CREATE TABLE likes (
  id uuid PRIMARY KEY,
  post_id uuid REFERENCES posts(id),
  user_id uuid REFERENCES profiles(id),
  created_at timestamp,
  UNIQUE(post_id, user_id)
);

CREATE TABLE post_comments (
  id uuid PRIMARY KEY,
  post_id uuid REFERENCES posts(id),
  user_id uuid REFERENCES profiles(id),
  content text,
  created_at timestamp
);
```

---

## Avoid These Mistakes ❌

| Mistake | Impact |
|---------|--------|
| Creating separate like/comment tables for reels | Duplicate code, harder to maintain |
| Blocking UI while loading likes | Bad UX, feels laggy |
| Counting comments in every query | N+1 problem, slow feed scrolling |
| Not checking user auth before comment | Crash or error message |
| Hard-coding like counts instead of fetching | Stale data after like/unlike |
| Updating count without optimistic UI | Visible lag when liking |

---

## How to Use This Guide

1. **Just implemented?** → Check "Files Changed" section
2. **Need a function?** → Check "Key Functions" section
3. **Writing new code?** → Check "Implementation Pattern" section
4. **Things not working?** → Check "Testing Checklist"
5. **Understanding flow?** → Check "Architecture Diagram"

---

## Remember

> **Reels are posts where `post_type='reel'`**
>
> Use the same services, same database tables, same UI patterns.
>
> The only difference is `post_type` value.
