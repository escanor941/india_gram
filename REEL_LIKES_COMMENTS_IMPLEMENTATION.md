# 🎬 Reel Likes & Comments Implementation

## Overview

Reels use the **EXACT SAME** like and comment system as regular posts. Reels are simply posts where `post_type = 'reel'`.

✅ **One system**  
✅ **Less bugs**  
✅ **Easier scaling**

---

## Part 1: Architecture

### Database Structure

No new tables created. Reels reuse existing tables:

```
posts table
├── id (uuid)
├── post_type → 'image' | 'video' | 'reel'
├── media_url (string)
├── caption (text)
├── user_id (FK)
└── created_at

likes table (works for all post types)
├── id (uuid)
├── post_id (FK → posts.id)
├── user_id (FK → profiles.id)
└── UNIQUE(post_id, user_id) ← Prevents duplicates

post_comments table (works for all post types)
├── id (uuid)
├── post_id (FK → posts.id)
├── user_id (FK → profiles.id)
├── content (text)
└── created_at
```

**Why this works:**
- `post_id` doesn't care if the post is an image, video, or reel
- Same like logic applies to all post types
- Same comment logic applies to all post types

---

## Part 2: Service Layer

### Files Created/Updated

1. **lib/services/reel_service.dart** ✨ NEW
   - `fetchReels()` - Get all reels ordered by newest
   - `fetchReelsPaginated()` - Infinite scroll support
   - `fetchUserReels()` - Get user's reels for profile
   - `getReelLikeInfo()` - Get like status and count
   - `getReelCommentCount()` - Get comment count

2. **lib/services/like_service_v2.dart** ✓ EXISTING
   - `toggleLike(postId)` - Like/unlike any post type
   - `isPostLiked(postId)` - Check if user liked post
   - `getLikeCount(postId)` - Get total likes
   - `getLikeInfo(postId)` - Get both status and count
   - `getPostLikes(postId)` - Get profiles of who liked

3. **lib/services/comment_service_v2.dart** ✓ EXISTING
   - `addComment(postId, text)` - Add comment to any post
   - `fetchComments(postId)` - Get all comments with profiles
   - `getCommentCount(postId)` - Get total comment count
   - `deleteComment(commentId, postId)` - Remove comment
   - `fetchCommentsPaginated()` - Infinite scroll

---

## Part 3: Widget Integration

### ReelItem Widget (`lib/widgets/reel/reel_item.dart`)

**State Variables Added:**
```dart
final LikeService _likeService = LikeService();
final CommentService _commentService = CommentService();
final ReelService _reelService = ReelService();

int _likeCount = 0;
int _commentCount = 0;
bool _toggleLikeLoading = false;
```

**Initialization:**
```dart
@override
void initState() {
  super.initState();
  _loadLikeInfo();      // Load like status and count
  _loadCommentCount();  // Load comment count
}
```

**Like Button Handler:**
```dart
void _handleLikeButton() async {
  // Optimistic UI: Update immediately
  final wasLiked = _isLiked;
  final previousCount = _likeCount;
  
  setState(() {
    _isLiked = !_isLiked;
    _likeCount = _isLiked ? _likeCount + 1 : _likeCount - 1;
    _toggleLikeLoading = true;
  });

  try {
    await _likeService.toggleLike(widget.post.id);
    // Success!
  } catch (e) {
    // Rollback on error
    setState(() {
      _isLiked = wasLiked;
      _likeCount = previousCount;
    });
  }
}
```

**Comment Button Handler:**
```dart
void _showComments() {
  final currentUser = Supabase.instance.client.auth.currentUser;
  if (currentUser == null) {
    // Show "please login" message
    return;
  }

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => CommentBottomSheet(
      postId: widget.post.id,
      currentUserId: currentUser.id,
    ),
  ).then((_) {
    _loadCommentCount(); // Refresh count when modal closes
  });
}
```

### ReelOverlay Widget (`lib/widgets/reel/reel_overlay.dart`)

**Updated Constructor:**
```dart
const ReelOverlay({
  required this.post,
  required this.isLiked,
  required this.likeCount,      // ← NEW
  required this.commentCount,    // ← NEW
  required this.onLike,
  required this.onComment,
  required this.onShare,
  this.isLoadingLike = false,    // ← NEW
});
```

**Updated Build:**
```dart
@override
Widget build(BuildContext context) {
  return Column(
    children: [
      // Like Button - Shows actual count
      _ActionButton(
        icon: isLiked ? Icons.favorite : Icons.favorite_border,
        count: Helpers.formatNumber(likeCount),  // ← Real count
        color: isLiked ? Colors.red : Colors.white,
        onTap: onLike,
        isLoading: isLoadingLike,
      ),
      
      // Comment Button - Shows actual count
      _ActionButton(
        icon: Icons.chat_bubble_outline,
        count: Helpers.formatNumber(commentCount),  // ← Real count
        onTap: onComment,
      ),
    ],
  );
}
```

### CommentBottomSheet Widget (`lib/widgets/comment_bottom_sheet.dart`)

✓ **Existing widget works for reels!**

- Displays comments with user profiles
- Input field at bottom
- Send button to add comment
- Delete own comments functionality
- Time-ago display (5m, 2h, 3d)

---

## Part 4: UX Features

### Optimistic UI Pattern

**Problem:** Without optimistic UI, users see lag when liking.

**Solution:**
1. Update UI immediately (like count +1)
2. Send request to backend (async)
3. If error, rollback to previous state

**Code:**
```dart
setState(() {
  _isLiked = !_isLiked;              // Instant visual feedback
  _likeCount += _isLiked ? 1 : -1;
});

try {
  await _likeService.toggleLike(postId);  // Backend confirms
} catch (e) {
  setState(() {
    _isLiked = !_isLiked;  // Rollback on error
    _likeCount -= _isLiked ? 1 : -1;
  });
}
```

### No Loading Spinner on Like

Like count updates instantly. No spinner blocking UI.

### Comments Load Lazily

Comments are only fetched when user opens bottom sheet.

```dart
showModalBottomSheet(
  // Only CommentBottomSheet loads comments when opened
  builder: (context) => CommentBottomSheet(postId: postId),
).then((_) {
  _loadCommentCount(); // Refresh count
});
```

### Like Count Accuracy

Database constraint prevents duplicate likes:
```sql
UNIQUE(post_id, user_id)
```

This means:
- User can only like a post once
- Like count is always accurate
- No need to check for duplicates in code

---

## Part 5: API Reference

### ReelService

```dart
// Fetch all reels
final reels = await ReelService().fetchReels();

// Fetch reels with pagination
final reels = await ReelService().fetchReelsPaginated(
  limit: 20,
  offset: 0,
);

// Get user's reels
final userReels = await ReelService().fetchUserReels(userId);

// Get reel like info (status + count)
final likeInfo = await ReelService().getReelLikeInfo(reelId);
// Returns: {'isLiked': true, 'likeCount': 42}

// Get reel comment count
final count = await ReelService().getReelCommentCount(reelId);
```

### LikeService

```dart
// Toggle like (works for reels)
final isNowLiked = await LikeService().toggleLike(reelId);

// Check if liked
final liked = await LikeService().isPostLiked(reelId);

// Get like count
final count = await LikeService().getLikeCount(reelId);

// Get both status and count
final info = await LikeService().getLikeInfo(reelId);

// Get profiles of users who liked
final profiles = await LikeService().getPostLikes(reelId);
```

### CommentService

```dart
// Add comment to reel
await CommentService().addComment(reelId, 'Great reel!');

// Fetch comments
final comments = await CommentService().fetchComments(reelId);

// Get comment count
final count = await CommentService().getCommentCount(reelId);

// Delete comment
await CommentService().deleteComment(commentId, reelId);

// Paginated comments
final comments = await CommentService().fetchCommentsPaginated(
  reelId,
  limit: 20,
  offset: 0,
);
```

---

## Part 6: Data Flow

### Reel Loading

```
ReelItem (initState)
    ↓
_loadLikeInfo()
    ↓
LikeService.isPostLiked() ─→ Check if current user liked
LikeService.getLikeCount() ─→ Get total likes
    ↓
setState() → Update UI with counts
```

### Like Toggle

```
User taps heart icon
    ↓
_handleLikeButton() (optimistic UI)
    ↓
setState() → Update count +1/-1 immediately
    ↓
LikeService.toggleLike() (async backend)
    ↓
Success? UI stays updated
Error? setState() rolls back to previous state
```

### Comment Flow

```
User taps comment icon
    ↓
_showComments()
    ↓
CommentBottomSheet opens
    ↓
CommentService.fetchComments() → Load all comments
    ↓
Show comment list with user avatars
    ↓
User types comment
    ↓
CommentService.addComment() → Save to database
    ↓
List refreshes with new comment
    ↓
User closes bottom sheet
    ↓
_loadCommentCount() → Update count on reel
```

---

## Part 7: Common Mistakes (AVOID ❌)

### ❌ Separate tables for reels
```dart
// WRONG - Creates duplicate tables
likes_posts table
likes_reels table  // UNNECESSARY
```

### ✅ Use same tables
```dart
// CORRECT - One table works for all
likes table
// post_id can reference any post type
```

---

### ❌ Separate APIs
```dart
// WRONG
toggleLikePost(postId)
toggleLikeReel(reelId)  // SAME FUNCTION!
```

### ✅ Single API
```dart
// CORRECT
toggleLike(postId) // Works for posts, videos, reels
```

---

### ❌ Counting likes by post_type
```dart
// WRONG
SELECT COUNT(*) FROM likes 
WHERE post_id = $id AND post_type = 'reel'
```

### ✅ Count all likes for post
```dart
// CORRECT
SELECT COUNT(*) FROM likes 
WHERE post_id = $id
// Works regardless of post type
```

---

### ❌ Blocking UI on like
```dart
// WRONG - UI freezes while waiting
final liked = await likeService.toggleLike(reelId);
setState(() { _isLiked = liked; });
```

### ✅ Optimistic UI
```dart
// CORRECT - Update immediately
setState(() { _isLiked = !_isLiked; });
try {
  await likeService.toggleLike(reelId);  // Async
} catch (e) {
  setState(() { _isLiked = !_isLiked; }); // Rollback
}
```

---

## Part 8: Testing

### Test Scenario 1: Like a Reel

1. Open reels screen
2. Wait for like count to load
3. Tap heart icon
4. ✅ Count should increase instantly
5. ✅ Heart should fill red instantly
6. Refresh page
7. ✅ Heart should still be red
8. ✅ Count should be correct

### Test Scenario 2: Comment on Reel

1. Open reels screen
2. Tap comment icon
3. Bottom sheet opens
4. ✅ Comments load from database
5. Type a comment
6. Tap send
7. ✅ Comment appears immediately
8. Close bottom sheet
9. ✅ Comment count updated on reel

### Test Scenario 3: Unlike a Reel

1. Like a reel (count = 1)
2. Tap heart again
3. ✅ Heart becomes outline
4. ✅ Count decreases to 0
5. Refresh
6. ✅ Like is still gone

### Test Scenario 4: Delete Comment

1. Add a comment to reel
2. Comment appears in list
3. Tap delete on your comment
4. ✅ Comment disappears
5. Close and reopen comments
6. ✅ Comment is gone

---

## Part 9: Files Reference

### Created
- `lib/services/reel_service.dart` - Reel fetching with like/comment info
- `lib/widgets/reel/reel_item.dart` - Updated with like/comment integration
- `lib/widgets/reel/reel_overlay.dart` - Updated with real counts

### Existing (Reused)
- `lib/services/like_service_v2.dart` - No changes needed
- `lib/services/comment_service_v2.dart` - No changes needed
- `lib/widgets/comment_bottom_sheet.dart` - No changes needed

### Database (No Changes)
- `posts` table - Already has post_type column
- `likes` table - Already works for all post types
- `post_comments` table - Already works for all post types

---

## Part 10: Performance Considerations

### Like Count Queries

**Before (inefficient):**
```dart
// N+1 query problem
for (reel in reels) {
  reel.likeCount = await getLikeCount(reel.id);  // ← Multiple queries
}
```

**After (optimized):**
```dart
// fetchReels() includes profiles join
final reels = await ReelService().fetchReels();
// Like counts loaded separately in ReelItem.initState()
```

### Comment Loading

Comments are fetched **only when needed**:
- Not fetched when scrolling reel feed
- Fetched when user opens comment bottom sheet
- This saves bandwidth and improves scroll performance

### Database Indexes

For optimal performance, ensure indexes on:
```sql
CREATE INDEX idx_likes_post_id ON likes(post_id);
CREATE INDEX idx_likes_user_id ON likes(user_id);
CREATE INDEX idx_post_comments_post_id ON post_comments(post_id);
```

---

## Summary

| Feature | Reel | Post | Video |
|---------|------|------|-------|
| Like System | ✅ toggleLike() | ✅ toggleLike() | ✅ toggleLike() |
| Comments | ✅ addComment() | ✅ addComment() | ✅ addComment() |
| Database | ✅ likes, post_comments | ✅ likes, post_comments | ✅ likes, post_comments |
| Service Functions | Same | Same | Same |

**Key Insight:** Reels don't need separate code because they're just posts with `post_type='reel'`. The entire like/comment system works identically across all post types.

---

## Next Steps

- ✅ Implement reel likes and comments
- ⏭️ Add reel creation flow
- ⏭️ Add reel sharing functionality
- ⏭️ Add reel notifications
