# 🎬 Reel Likes & Comments - Integration Checklist

## Quick Setup (5 Minutes)

### Step 1: Verify Files Exist ✅
```
✓ lib/services/like_service_v2.dart
✓ lib/services/comment_service_v2.dart
✓ lib/services/reel_service.dart          ← NEW
✓ lib/widgets/comment_bottom_sheet.dart
✓ lib/widgets/reel/reel_item.dart         ← UPDATED
✓ lib/widgets/reel/reel_overlay.dart      ← UPDATED
```

### Step 2: Database Check ✅
No migrations needed! These tables already support reels:
```
✓ posts (with post_type column)
✓ likes
✓ post_comments
```

### Step 3: Import Services ✅
In any reel widget:
```dart
import '../../services/like_service_v2.dart';
import '../../services/comment_service_v2.dart';
import '../../services/reel_service.dart';
import '../../widgets/comment_bottom_sheet.dart';
```

### Step 4: Use Service Functions ✅
```dart
// Like a reel (same function as posts)
await LikeService().toggleLike(reelId);

// Add comment to reel (same function as posts)
await CommentService().addComment(reelId, 'Great reel!');

// Fetch reel comments (same function as posts)
final comments = await CommentService().fetchComments(reelId);

// Get reel like count (same function as posts)
final count = await LikeService().getLikeCount(reelId);
```

---

## Full Integration Checklist

- [ ] **Database Schema Verified**
  - [ ] `posts` table has `post_type` column
  - [ ] `likes` table exists
  - [ ] `post_comments` table exists
  - [ ] RLS policies enabled (SELECT all, INSERT/DELETE own)

- [ ] **Service Files Created**
  - [ ] `reel_service.dart` created
  - [ ] `like_service_v2.dart` exists
  - [ ] `comment_service_v2.dart` exists

- [ ] **Widgets Updated**
  - [ ] `reel_item.dart` imports services
  - [ ] `reel_item.dart` has like/comment handlers
  - [ ] `reel_overlay.dart` shows real counts
  - [ ] `comment_bottom_sheet.dart` works with reels

- [ ] **Testing - Basic**
  - [ ] Like a reel (count updates)
  - [ ] Unlike a reel (count decreases)
  - [ ] Add comment (appears in modal)
  - [ ] Delete comment (disappears from modal)

- [ ] **Testing - Edge Cases**
  - [ ] Like without login (shows error)
  - [ ] Comment without login (shows error)
  - [ ] Network error on like (UI rolls back)
  - [ ] Network error on comment (shows error)
  - [ ] Rapid likes (no duplicates)
  - [ ] Refresh page (like state persists)

- [ ] **Performance**
  - [ ] Reel feed scrolls smoothly
  - [ ] Like toggles instantly (optimistic UI)
  - [ ] Comments load when modal opens
  - [ ] No N+1 queries

- [ ] **Documentation**
  - [ ] Developers know about service functions
  - [ ] API reference available
  - [ ] Quick reference guide in place
  - [ ] Examples provided

---

## Code Examples

### Example 1: Load Like Info
```dart
@override
void initState() {
  super.initState();
  _loadLikeInfo();
}

Future<void> _loadLikeInfo() async {
  final likeCount = await LikeService().getLikeCount(reelId);
  final isLiked = await LikeService().isPostLiked(reelId);
  
  setState(() {
    _likeCount = likeCount;
    _isLiked = isLiked;
  });
}
```

### Example 2: Toggle Like (Optimistic)
```dart
void _handleLike() async {
  final wasLiked = _isLiked;
  final prevCount = _likeCount;
  
  // Update UI immediately
  setState(() {
    _isLiked = !_isLiked;
    _likeCount += _isLiked ? 1 : -1;
  });
  
  try {
    await LikeService().toggleLike(reelId);
  } catch (e) {
    // Rollback on error
    setState(() {
      _isLiked = wasLiked;
      _likeCount = prevCount;
    });
  }
}
```

### Example 3: Show Comments Modal
```dart
void _showComments() {
  final user = Supabase.instance.client.auth.currentUser;
  if (user == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Please log in')),
    );
    return;
  }
  
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (context) => CommentBottomSheet(
      postId: reelId,
      currentUserId: user.id,
    ),
  ).then((_) {
    _loadCommentCount(); // Refresh count
  });
}
```

### Example 4: Fetch and Display Reels
```dart
Future<void> _loadReels() async {
  try {
    final reels = await ReelService().fetchReels();
    
    setState(() {
      _reels = reels;
    });
  } catch (e) {
    print('Error loading reels: $e');
  }
}
```

---

## API Quick Reference

### ReelService Functions
| Function | Returns | Use Case |
|----------|---------|----------|
| `fetchReels()` | List<Map> | Get all reels |
| `fetchReelsPaginated(limit, offset)` | List<Map> | Infinite scroll |
| `fetchUserReels(userId)` | List<Map> | User's reel tab |
| `getReelLikeInfo(reelId)` | {isLiked, count} | Initial load |
| `getReelCommentCount(reelId)` | int | Comment count |

### LikeService Functions (Works for Reels!)
| Function | Returns | Use Case |
|----------|---------|----------|
| `toggleLike(postId)` | bool | Like/unlike |
| `isPostLiked(postId)` | bool | Check status |
| `getLikeCount(postId)` | int | Get count |
| `getLikeInfo(postId)` | {isLiked, count} | Both |
| `getPostLikes(postId)` | List<Map> | Who liked |

### CommentService Functions (Works for Reels!)
| Function | Returns | Use Case |
|----------|---------|----------|
| `addComment(postId, text)` | void | Add comment |
| `fetchComments(postId)` | List<Map> | Get all |
| `getCommentCount(postId)` | int | Count |
| `deleteComment(id, postId)` | void | Delete own |
| `fetchCommentsPaginated()` | List<Map> | Infinite scroll |

---

## Troubleshooting

### Issue: Like count not updating
**Solution:**
```dart
// Make sure you're calling getLikeCount() not accessing post.likesCount
final count = await LikeService().getLikeCount(reelId);  // ✅ Correct
final count = post.likesCount;                           // ❌ Wrong
```

### Issue: Comments not appearing after add
**Solution:**
```dart
// Call fetchComments() after adding
await CommentService().addComment(reelId, text);
_comments = await CommentService().fetchComments(reelId);
setState(() {});
```

### Issue: User can like multiple times
**Solution:**
- This can't happen - database has `UNIQUE(post_id, user_id)` constraint
- If it happens, check your database schema

### Issue: Optimistic UI not rolling back
**Solution:**
```dart
// Make sure catch block reverts ALL state changes
catch (e) {
  setState(() {
    _isLiked = wasLiked;      // ✅ Revert like state
    _likeCount = prevCount;   // ✅ Revert count
    _loading = false;         // ✅ Revert loading
  });
}
```

### Issue: Comments load forever
**Solution:**
```dart
// Make sure to set loading = false in catch block
catch (e) {
  setState(() {
    _loading = false;  // ← Don't forget!
  });
}
```

---

## Performance Tips

### 1. Load comments lazily
```dart
// ✅ GOOD - Comments only load when modal opens
showModalBottomSheet(
  builder: (context) => CommentBottomSheet(postId: reelId),
);

// ❌ BAD - Comments loaded for every reel in feed
for (reel in reels) {
  reel.comments = await CommentService().fetchComments(reel.id);
}
```

### 2. Batch load like info
```dart
// ✅ GOOD - Load like info in ReelItem.initState
@override
void initState() {
  _loadLikeInfo();
}

// ❌ BAD - Load like info for every reel in feed
List<Map> reelData = [];
for (reel in reels) {
  reel['likeInfo'] = await LikeService().getLikeInfo(reel.id);
  reelData.add(reel);
}
```

### 3. Use pagination for comments
```dart
// ✅ GOOD - Load first 20, load more on scroll
final comments = await CommentService().fetchCommentsPaginated(
  reelId,
  limit: 20,
  offset: 0,
);

// ❌ BAD - Load all comments at once
final allComments = await CommentService().fetchComments(reelId);
```

---

## Common Mistakes ❌

| Mistake | Impact | Fix |
|---------|--------|-----|
| Using old `LikeService().likePost()` | Won't work | Use `toggleLike()` |
| Not checking auth before comment | Crash | Check `currentUser` first |
| Loading comments in initState | Slow feed | Load in CommentBottomSheet |
| Blocking UI on like | Bad UX | Use optimistic UI |
| Not rolling back on error | Wrong count | Save previous state |
| Creating separate reel likes table | Duplicate code | Use same `likes` table |
| Counting by post_type | Wrong count | Filter by post_id only |

---

## Migration from Old System (if needed)

If you had an old like system:

### Step 1: Keep existing data
```sql
-- Your existing data stays in likes table
-- Just update queries to check post_type
```

### Step 2: Update service calls
```dart
// Old way
await LikeService().likePost(postId);

// New way
await LikeService().toggleLike(postId);
```

### Step 3: Update UI
```dart
// Old way
post.isLiked;
post.likesCount;

// New way
await LikeService().isPostLiked(postId);
await LikeService().getLikeCount(postId);
```

---

## Next Steps

1. **Test:** Run through testing checklist
2. **Deploy:** Push to production
3. **Monitor:** Watch for errors in logs
4. **Iterate:** Gather user feedback
5. **Enhance:** Add features like "who liked" modal

---

## Support Resources

📚 **Documentation:**
- [REEL_LIKES_COMMENTS_IMPLEMENTATION.md](REEL_LIKES_COMMENTS_IMPLEMENTATION.md) - Full guide
- [REEL_LIKES_COMMENTS_QUICK_REFERENCE.md](REEL_LIKES_COMMENTS_QUICK_REFERENCE.md) - Quick lookup

💻 **Code:**
- [lib/services/reel_service.dart](lib/services/reel_service.dart)
- [lib/services/like_service_v2.dart](lib/services/like_service_v2.dart)
- [lib/services/comment_service_v2.dart](lib/services/comment_service_v2.dart)
- [lib/widgets/reel/reel_item.dart](lib/widgets/reel/reel_item.dart)
- [lib/widgets/comment_bottom_sheet.dart](lib/widgets/comment_bottom_sheet.dart)

---

## Checklist: Ready to Deploy? ✅

- [ ] All errors resolved
- [ ] Testing checklist completed
- [ ] Performance optimized
- [ ] Documentation read
- [ ] Code reviewed
- [ ] Migrations not needed (using existing tables)
- [ ] Error handling in place
- [ ] Loading states working
- [ ] Optimistic UI rolling back on error
- [ ] Database RLS policies enabled

**If all checked: READY TO DEPLOY! 🚀**
