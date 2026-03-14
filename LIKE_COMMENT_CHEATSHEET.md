# ⚡ LIKE & COMMENT CHEAT SHEET

## One-Minute Setup

### Copy This Into Your Post Widget:

```dart
// Import
import '../widgets/like_button.dart';
import '../widgets/comment_bottom_sheet.dart';

// In build method, add to your action buttons:
Row(
  children: [
    // Like button
    LikeButton(
      postId: post['id'],
      myProfileId: userId,
    ),
    
    const SizedBox(width: 16),
    
    // Comment button
    GestureDetector(
      onTap: () => showModalBottomSheet(
        context: context,
        builder: (_) => CommentBottomSheet(
          postId: post['id'],
          currentUserId: userId,
        ),
        isScrollControlled: true,
      ),
      child: Icon(Icons.chat_bubble_outline),
    ),
  ],
)
```

---

## Database (Copy-Paste SQL)

### Create Tables

```sql
CREATE TABLE likes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  post_id UUID NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  created_at TIMESTAMP DEFAULT NOW(),
  UNIQUE(post_id, user_id)
);

CREATE TABLE post_comments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  post_id UUID NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  content TEXT NOT NULL,
  created_at TIMESTAMP DEFAULT NOW()
);

CREATE INDEX idx_likes_post ON likes(post_id);
CREATE INDEX idx_comments_post ON post_comments(post_id);
```

### Enable Security

```sql
ALTER TABLE likes ENABLE ROW LEVEL SECURITY;
ALTER TABLE post_comments ENABLE ROW LEVEL SECURITY;

-- Likes RLS
CREATE POLICY "view_likes" ON likes FOR SELECT USING (true);
CREATE POLICY "insert_likes" ON likes FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "delete_likes" ON likes FOR DELETE USING (auth.uid() = user_id);

-- Comments RLS
CREATE POLICY "view_comments" ON post_comments FOR SELECT USING (true);
CREATE POLICY "insert_comments" ON post_comments FOR INSERT WITH CHECK (auth.uid() = user_id);
CREATE POLICY "delete_comments" ON post_comments FOR DELETE USING (auth.uid() = user_id);
```

---

## Services

### Like Service
```dart
final likeService = LikeService();

// Like/Unlike
bool isNowLiked = await likeService.toggleLike(postId);

// Check state
bool liked = await likeService.isPostLiked(postId);

// Get count
int count = await likeService.getLikeCount(postId);

// Get both
Map info = await likeService.getLikeInfo(postId);
// Returns: { 'isLiked': bool, 'count': int }
```

### Comment Service
```dart
final commentService = CommentService();

// Add
await commentService.addComment(postId, 'Great!');

// Get all
List comments = await commentService.fetchComments(postId);

// Count
int count = await commentService.getCommentCount(postId);

// Delete (checks ownership)
await commentService.deleteComment(commentId, postId);

// Paginate
List comments = await commentService.fetchCommentsPaginated(
  postId, limit: 20, offset: 0
);
```

---

## Widgets

### Like Button
```dart
LikeButton(
  postId: String,          // Required: post ID
  myProfileId: String,     // Required: current user ID
  onLikeChanged: () {},    // Optional: callback on change
)
```

**Features:**
- ❤️ Filled when liked, outline when not
- Shows like count
- Optimistic UI (instant update)
- Error handling with rollback

### Comment Bottom Sheet
```dart
CommentBottomSheet(
  postId: String,        // Required: post ID
  currentUserId: String, // Required: current user ID
)
```

**Show it:**
```dart
showModalBottomSheet(
  context: context,
  builder: (_) => CommentBottomSheet(...),
  isScrollControlled: true,
)
```

**Features:**
- List of comments
- Input field + send button
- Delete own comments
- User profiles & avatars
- Time ago display
- Loading & empty states

---

## Common Patterns

### Show Like + Comment Counts
```dart
Row(
  children: [
    FutureBuilder(
      future: LikeService().getLikeCount(postId),
      builder: (_, snap) => Text('${snap.data ?? 0} likes'),
    ),
    SizedBox(width: 16),
    FutureBuilder(
      future: CommentService().getCommentCount(postId),
      builder: (_, snap) => Text('${snap.data ?? 0} comments'),
    ),
  ],
)
```

### Load Like State on Init
```dart
@override
void initState() {
  super.initState();
  _loadLikes();
}

Future<void> _loadLikes() async {
  final info = await LikeService().getLikeInfo(postId);
  setState(() {
    _isLiked = info['isLiked'];
    _count = info['count'];
  });
}
```

### Refresh Comments
```dart
await commentService.fetchComments(postId);
setState(() {});
```

### Format Like Count
```dart
String formatCount(int count) {
  if (count > 999999) return '${(count / 1000000).toStringAsFixed(1)}M';
  if (count > 999) return '${(count / 1000).toStringAsFixed(1)}K';
  return count.toString();
}

// 1500 → "1.5K"
// 1500000 → "1.5M"
```

---

## Test Checklist

- [ ] Like button shows on posts
- [ ] Tap ❤️ → filled red + count +1
- [ ] Tap again 🤍 → outline + count -1
- [ ] Comment button opens sheet
- [ ] Type + send → appears in list
- [ ] Delete own comment works
- [ ] Can't delete others' comments
- [ ] No duplicate likes allowed
- [ ] Empty states show correctly
- [ ] Error messages appear
- [ ] Works offline (syncs when online)

---

## File Locations

```
✅ lib/services/like_service_v2.dart
✅ lib/services/comment_service_v2.dart  
✅ lib/widgets/like_button.dart
✅ lib/widgets/comment_bottom_sheet.dart
```

---

## Performance Tips

1. **Use `getLikeInfo()`** instead of calling `isPostLiked()` + `getLikeCount()` separately
2. **Paginate comments** for large comment counts
3. **Cache results** in provider if needed
4. **Use FutureBuilder** for loading states
5. **Optimistic updates** reduce perceived latency

---

## Error Handling

```dart
try {
  await likeService.toggleLike(postId);
} catch (e) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Error: $e')),
  );
}
```

---

## Optimistic UI Pattern

```dart
// 1. Update UI immediately
setState(() { _liked = !_liked; });

// 2. Send to database
await service.toggleLike(postId);

// 3. If error: rollback
// (LikeButton does this automatically)
```

---

## That's It! 🎉

You have everything needed for Instagram-level likes and comments!
