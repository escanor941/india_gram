# 🚀 LIKE & COMMENT INTEGRATION GUIDE

## Quick Start (Copy-Paste Ready)

### Step 1: Add Like Button to Feed

In your `FeedPostItem` or post widget:

```dart
import 'package:india_gram/widgets/like_button.dart';

// In build method:
LikeButton(
  postId: widget.post['id'] as String,
  myProfileId: widget.myProfileId,
)
```

### Step 2: Add Comment Button to Open Sheet

```dart
import 'package:india_gram/widgets/comment_bottom_sheet.dart';

GestureDetector(
  onTap: () {
    showModalBottomSheet(
      context: context,
      builder: (context) => CommentBottomSheet(
        postId: widget.post['id'] as String,
        currentUserId: widget.myProfileId,
      ),
      isScrollControlled: true,
    );
  },
  child: const Icon(Icons.chat_bubble_outline, size: 24),
)
```

### Step 3: Show Like Count (Optional)

```dart
FutureBuilder<int>(
  future: LikeService().getLikeCount(widget.post['id']),
  builder: (context, snapshot) {
    if (!snapshot.hasData) return const SizedBox.shrink();
    int count = snapshot.data ?? 0;
    return Text('$count likes');
  },
)
```

### Step 4: Show Comment Count (Optional)

```dart
FutureBuilder<int>(
  future: CommentService().getCommentCount(widget.post['id']),
  builder: (context, snapshot) {
    if (!snapshot.hasData) return const SizedBox.shrink();
    int count = snapshot.data ?? 0;
    return Text('$count comments');
  },
)
```

---

## Database Setup (One-time)

Run these SQL queries in Supabase:

### 1. Create Likes Table
```sql
CREATE TABLE IF NOT EXISTS likes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  post_id UUID NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  created_at TIMESTAMP DEFAULT NOW(),
  
  -- IMPORTANT: Prevent duplicate likes
  UNIQUE(post_id, user_id)
);

-- Index for faster queries
CREATE INDEX idx_likes_post_id ON likes(post_id);
CREATE INDEX idx_likes_user_id ON likes(user_id);
```

### 2. Create Comments Table
```sql
CREATE TABLE IF NOT EXISTS post_comments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  post_id UUID NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  content TEXT NOT NULL,
  created_at TIMESTAMP DEFAULT NOW(),
  updated_at TIMESTAMP DEFAULT NOW()
);

-- Indexes
CREATE INDEX idx_post_comments_post_id ON post_comments(post_id);
CREATE INDEX idx_post_comments_user_id ON post_comments(user_id);
CREATE INDEX idx_post_comments_created_at ON post_comments(created_at);
```

### 3. Enable RLS (Security)

**For likes table:**
```sql
ALTER TABLE likes ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Public can view likes" ON likes
  FOR SELECT USING (true);

CREATE POLICY "Users can like posts" ON likes
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can unlike" ON likes
  FOR DELETE USING (auth.uid() = user_id);
```

**For comments table:**
```sql
ALTER TABLE post_comments ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Public can view comments" ON post_comments
  FOR SELECT USING (true);

CREATE POLICY "Users can comment" ON post_comments
  FOR INSERT WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Users can delete own comments" ON post_comments
  FOR DELETE USING (auth.uid() = user_id);

CREATE POLICY "Users can update own comments" ON post_comments
  FOR UPDATE USING (auth.uid() = user_id);
```

---

## Complete Post Widget Example

```dart
import 'package:flutter/material.dart';
import '../services/like_service_v2.dart';
import '../services/comment_service_v2.dart';
import '../widgets/like_button.dart';
import '../widgets/comment_bottom_sheet.dart';

class PostWidget extends StatelessWidget {
  final Map<String, dynamic> post;
  final String currentUserId;

  const PostWidget({
    required this.post,
    required this.currentUserId,
  });

  @override
  Widget build(BuildContext context) {
    final postId = post['id'] as String;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header (username, avatar, etc)
        ListTile(
          title: Text(post['profiles']['username']),
        ),

        // Image/Video
        Image.network(post['media_url']),

        // Action buttons row
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              // Like button
              LikeButton(
                postId: postId,
                myProfileId: currentUserId,
              ),

              const SizedBox(width: 16),

              // Comment button
              GestureDetector(
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    builder: (context) => CommentBottomSheet(
                      postId: postId,
                      currentUserId: currentUserId,
                    ),
                    isScrollControlled: true,
                  );
                },
                child: const Icon(Icons.chat_bubble_outline, size: 24),
              ),

              const SizedBox(width: 16),

              // Share button
              const Icon(Icons.share_outlined, size: 24),

              const Spacer(),

              // Save button
              const Icon(Icons.bookmark_border, size: 24),
            ],
          ),
        ),

        // Like and comment counts
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Like count
              FutureBuilder<int>(
                future: LikeService().getLikeCount(postId),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const SizedBox.shrink();
                  int count = snapshot.data ?? 0;
                  return Text(
                    '$count ${count == 1 ? 'like' : 'likes'}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  );
                },
              ),

              const SizedBox(height: 4),

              // Caption
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: post['profiles']['username'],
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    TextSpan(text: '  ${post['caption']}'),
                  ],
                ),
              ),

              const SizedBox(height: 4),

              // Comment count
              FutureBuilder<int>(
                future: CommentService().getCommentCount(postId),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const SizedBox.shrink();
                  int count = snapshot.data ?? 0;
                  return GestureDetector(
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        builder: (context) => CommentBottomSheet(
                          postId: postId,
                          currentUserId: currentUserId,
                        ),
                        isScrollControlled: true,
                      );
                    },
                    child: Text(
                      'View $count ${count == 1 ? 'comment' : 'comments'}',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  );
                },
              ),
            ],
          ),
        ),

        const Divider(height: 16),
      ],
    );
  }
}
```

---

## Usage in Feed

```dart
ListView.builder(
  itemCount: posts.length,
  itemBuilder: (context, index) {
    return PostWidget(
      post: posts[index],
      currentUserId: currentUser.id,
    );
  },
)
```

---

## Troubleshooting

### Issue: "post_likes table not found"
**Solution:** Run the SQL in Supabase to create the `likes` table (see above)

### Issue: "post_comments table not found"
**Solution:** Run the SQL in Supabase to create the `post_comments` table (see above)

### Issue: RLS policy errors
**Solution:** Enable RLS policies (see above SQL scripts)

### Issue: Can like same post multiple times
**Solution:** Add UNIQUE constraint: `UNIQUE(post_id, user_id)`

### Issue: Comments not showing after adding
**Solution:** Check user_id is set correctly in comment insert

### Issue: Delete not working
**Solution:** Check RLS policy allows delete for auth.uid() = user_id

---

## Files Created/Modified

✅ Created:
- `lib/services/like_service_v2.dart` - Like logic
- `lib/services/comment_service_v2.dart` - Comment logic
- `lib/widgets/like_button.dart` - Like button UI
- `lib/widgets/comment_bottom_sheet.dart` - Comments UI

---

## API Reference

### LikeService

```dart
// Toggle like
bool isNowLiked = await likeService.toggleLike(postId);

// Check if liked
bool liked = await likeService.isPostLiked(postId);

// Get count
int count = await likeService.getLikeCount(postId);

// Get both
Map info = await likeService.getLikeInfo(postId);
```

### CommentService

```dart
// Add comment
await commentService.addComment(postId, 'Great post!');

// Get comments
List comments = await commentService.fetchComments(postId);

// Get count
int count = await commentService.getCommentCount(postId);

// Delete comment
await commentService.deleteComment(commentId, postId);

// Paginated
List comments = await commentService.fetchCommentsPaginated(
  postId, 
  limit: 20, 
  offset: 0
);
```

---

## Done! 🎉

You now have a complete Instagram-style like and comment system!
