# 📊 LIKE & COMMENT SYSTEM - ARCHITECTURE DIAGRAM

## System Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    FLUTTER UI LAYER                         │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  ┌──────────────────┐        ┌──────────────────────────┐   │
│  │   LikeButton     │        │ CommentBottomSheet       │   │
│  │                  │        │                          │   │
│  │ - ❤️ Filled      │        │ - Comment List           │   │
│  │ - 🤍 Outline     │        │ - Input Field            │   │
│  │ - Count Display  │        │ - User Profiles          │   │
│  │ - Optimistic UI  │        │ - Time Ago               │   │
│  │ - Error Rollback │        │ - Delete Own Comments    │   │
│  └────────┬─────────┘        └───────────┬──────────────┘   │
│           │                              │                   │
└───────────┼──────────────────────────────┼───────────────────┘
            │                              │
            ▼                              ▼
┌─────────────────────────────────────────────────────────────┐
│                 SERVICE LAYER (BUSINESS LOGIC)              │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  ┌────────────────────┐        ┌──────────────────────────┐ │
│  │  LikeService       │        │  CommentService          │ │
│  │                    │        │                          │ │
│  │ Methods:           │        │ Methods:                 │ │
│  │ - toggleLike()     │        │ - addComment()           │ │
│  │ - isPostLiked()    │        │ - fetchComments()        │ │
│  │ - getLikeCount()   │        │ - getCommentCount()      │ │
│  │ - getLikeInfo()    │        │ - deleteComment()        │ │
│  │ - getPostLikes()   │        │ - fetchCommentsPaginated │ │
│  └────────┬───────────┘        └───────────┬──────────────┘ │
│           │                                │                 │
└───────────┼────────────────────────────────┼─────────────────┘
            │                                │
            ▼                                ▼
┌─────────────────────────────────────────────────────────────┐
│              SUPABASE CLIENT LAYER (SDK)                    │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  Supabase.instance.client.from('likes').insert()            │
│  Supabase.instance.client.from('post_comments').select()    │
│                                                               │
└───────────────────────┬─────────────────────────────────────┘
                        │
                        ▼
┌─────────────────────────────────────────────────────────────┐
│                    DATABASE LAYER                           │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  ┌─────────────────────────────────────────────────────────┤
│  │                   LIKES TABLE                            │
│  │  ┌──────┬────────┬─────────┬──────────────────────────┐ │
│  │  │ id   │post_id │ user_id │ created_at             │ │
│  │  ├──────┼────────┼─────────┼──────────────────────────┤ │
│  │  │ UUID │ UUID   │ UUID    │ TIMESTAMP              │ │
│  │  │      │        │         │                        │ │
│  │  │ UNIQUE(post_id, user_id) - No duplicates ✅      │ │
│  │  │ RLS Enabled - Security ✅                         │ │
│  │  └──────┴────────┴─────────┴──────────────────────────┘ │
│  │                                                           │
│  ├─────────────────────────────────────────────────────────┤
│  │              POST_COMMENTS TABLE                        │
│  │  ┌──────┬────────┬─────────┬─────────┬──────────────┐  │
│  │  │ id   │post_id │ user_id │content  │ created_at  │  │
│  │  ├──────┼────────┼─────────┼─────────┼──────────────┤  │
│  │  │UUID  │ UUID   │ UUID    │ TEXT    │ TIMESTAMP   │  │
│  │  │      │        │         │         │             │  │
│  │  │ RLS Enabled - Security ✅                        │  │
│  │  │ Cascading deletes on post/user delete ✅        │  │
│  │  └──────┴────────┴─────────┴─────────┴──────────────┘  │
│  │                                                           │
│  └─────────────────────────────────────────────────────────┘
│                                                               │
└─────────────────────────────────────────────────────────────┘
```

---

## Data Flow - Like a Post

```
User taps heart icon
         ↓
LikeButton._toggleLike()
         ↓
[Optimistic Update] UI: _isLiked = true, _count++
         ↓
LikeService.toggleLike(postId)
         ↓
Check if already liked
    ├─ YES → DELETE from likes ✅
    └─ NO  → INSERT into likes ✅
         ↓
Return bool (true if now liked)
         ↓
Success? → Keep UI updated ✅
Error?   → Rollback UI ⚠️
```

---

## Data Flow - Add Comment

```
User types comment + taps send
         ↓
CommentBottomSheet._sendComment()
         ↓
[Clear Input] Show loading spinner
         ↓
CommentService.addComment(postId, text)
         ↓
INSERT into post_comments {
  post_id: postId,
  user_id: currentUserId,
  content: text
}
         ↓
Success? → Reload comments ✅
Error?   → Show snackbar ⚠️
         ↓
Fetch all comments with user profiles
         ↓
Display in list (ordered by created_at)
```

---

## Data Flow - View Comments

```
User taps comment icon
         ↓
showModalBottomSheet(CommentBottomSheet)
         ↓
CommentBottomSheet.initState()
         ↓
_loadComments()
         ↓
CommentService.fetchComments(postId)
         ↓
SELECT id, content, created_at,
       profiles(id, username, avatar_url, is_verified)
FROM post_comments
WHERE post_id = ?
ORDER BY created_at ASC
         ↓
Return List<Map> with user profiles
         ↓
Display in ListView
    - Avatar
    - Username + verified badge
    - Comment text
    - Time ago (now, 5m, 2h, etc)
    - Delete button (if owner)
```

---

## Component Hierarchy

```
FeedScreen / ProfileScreen
    │
    ├─ ListView.builder
    │   │
    │   └─ PostItem (per post)
    │       │
    │       ├─ Header (username, avatar)
    │       │
    │       ├─ Image / Video
    │       │
    │       ├─ Action Buttons
    │       │   ├─ [LikeButton] ← Like system
    │       │   ├─ [CommentButton] ← Opens sheet
    │       │   ├─ [ShareButton]
    │       │   └─ [SaveButton]
    │       │
    │       ├─ Like Count (FutureBuilder)
    │       │
    │       ├─ Caption
    │       │
    │       └─ Comment Count (GestureDetector)
    │           └─ Opens CommentBottomSheet ← Comment system
    │
    └─ CommentBottomSheet (when opened)
        │
        ├─ Header
        │
        ├─ Comments ListView
        │   └─ CommentItem (per comment)
        │       ├─ Avatar
        │       ├─ Username + verified badge
        │       ├─ Comment text
        │       ├─ Time ago
        │       └─ Delete (if owner)
        │
        └─ Input Field
            ├─ TextField (auto-expand)
            └─ Send Button
```

---

## Database Schema Relationships

```
┌─────────────┐         ┌──────────────┐
│   posts     │         │   profiles   │
├─────────────┤         ├──────────────┤
│ id (PK)     │◄────────│ id (PK)      │
│ user_id (FK)├────────►│ user_id (FK) │
│ media_url   │         │ username     │
│ caption     │         │ avatar_url   │
│ post_type   │         │ is_verified  │
│ created_at  │         │ created_at   │
└─────────────┘         └──────────────┘
      ▲                        ▲
      │                        │
      │ References              │ References
      │                        │
      │                        │
┌─────┴────────────────────────┴──┐
│        likes                     │
├──────────────────────────────────┤
│ id (PK)                          │
│ post_id (FK) ──────────────────►│
│ user_id (FK) ──────────────────►│
│ created_at                       │
│                                  │
│ UNIQUE(post_id, user_id)        │
│ ✅ No duplicate likes allowed   │
└──────────────────────────────────┘

┌──────────────────────────────────┐
│     post_comments                │
├──────────────────────────────────┤
│ id (PK)                          │
│ post_id (FK) ──────────────────►│
│ user_id (FK) ──────────────────►│
│ content (TEXT)                   │
│ created_at                       │
│                                  │
│ ✅ Cascading delete on post     │
│ ✅ RLS security enabled          │
└──────────────────────────────────┘
```

---

## Optimistic UI State Machine

```
           ┌─────────────────────┐
           │   Initial State     │
           │ _isLiked = false    │
           │ _count = 0          │
           └──────────┬──────────┘
                      │ User taps
                      ▼
           ┌─────────────────────┐
    ┌─────►│  Optimistic Update  │
    │      │ _isLiked = true     │
    │      │ _count = 1          │
    │      └──────────┬──────────┘
    │                 │ API call in background
    │                 ▼
    │      ┌─────────────────────┐
    │      │   API Response      │
    │      └──────┬───────┬──────┘
    │             │       │
    │             │       └─► SUCCESS ──────┐
    │             │                         ▼
    │             │                ┌────────────────┐
    │             │                │ Keep UI Updated│
    │             │                │ _isLiked=true  │
    │             │                │ _count=1       │
    │             │                └────────────────┘
    │             │
    │             └─► ERROR ──────┐
    │                              ▼
    │                     ┌────────────────┐
    └─────────────────────┤  Rollback UI   │
                          │ _isLiked=false │
                          │ _count=0       │
                          │ Show error msg │
                          └────────────────┘
```

---

## Query Patterns

### Like Queries
```
# Check if liked
SELECT id FROM likes 
WHERE post_id = ? AND user_id = ? 
LIMIT 1

# Get count
SELECT COUNT(*) FROM likes 
WHERE post_id = ?

# Toggle (delete)
DELETE FROM likes 
WHERE post_id = ? AND user_id = ?

# Toggle (insert)
INSERT INTO likes (post_id, user_id) 
VALUES (?, ?)
```

### Comment Queries
```
# Fetch all
SELECT id, content, created_at, 
       profiles(id, username, avatar_url, is_verified)
FROM post_comments
WHERE post_id = ?
ORDER BY created_at ASC

# Count
SELECT COUNT(*) FROM post_comments
WHERE post_id = ?

# Add
INSERT INTO post_comments (post_id, user_id, content)
VALUES (?, ?, ?)

# Delete (with ownership check)
DELETE FROM post_comments
WHERE id = ? AND user_id = auth.uid()

# Paginate
SELECT ... FROM post_comments
WHERE post_id = ?
ORDER BY created_at ASC
LIMIT ? OFFSET ?
```

---

## Security (RLS) Rules

### Likes Table
```
Public Access:   SELECT * (everyone can view)
Create:          Only if auth.uid() = user_id
Delete:          Only if auth.uid() = user_id
Update:          Not allowed (immutable)
```

### Comments Table
```
Public Access:   SELECT * (everyone can view)
Create:          Only if auth.uid() = user_id
Delete:          Only if auth.uid() = user_id
Update:          Only if auth.uid() = user_id (for edits)
```

---

## Performance Optimization

```
✅ Single Query for Like Info
   getLikeInfo() → { isLiked, count }
   Instead of 2 separate queries

✅ Pagination for Comments
   fetchCommentsPaginated(limit, offset)
   For infinite scroll without loading all

✅ Indexed Queries
   CREATE INDEX idx_likes_post_id
   CREATE INDEX idx_comments_post_id
   
✅ No N+1 Problem
   Join profiles with comments in single query
   Don't fetch user separately for each comment

✅ Optimistic Updates
   Update UI before backend response
   Rollback on error
   Appears instant to user
```

---

## Error Handling Flow

```
try {
  await likeService.toggleLike(postId)
} catch (e) {
  // Rollback optimistic update
  setState(() {
    _isLiked = previousState;
    _count = previousCount;
  });
  
  // Show error to user
  ScaffoldMessenger.showSnackBar(
    "Failed to update like: $e"
  );
}
```

---

This architecture provides:
- ✅ **Separation of Concerns** (UI, Service, Database)
- ✅ **Security** (RLS, ownership checks)
- ✅ **Performance** (optimized queries, pagination)
- ✅ **UX** (optimistic updates, error handling)
- ✅ **Scalability** (works with millions of records)
