# 🔍 Comment Display Diagnostic Guide

## Issue
Same post shows **3 comments in Profile** but **0 comments in Home Feed**

## Solution
We've added comprehensive logging at 3 layers to trace the issue.

## Expected Logs - 3 Layers

### Layer 1: Post Initialization (post_card.dart)
```
🎴 [PostCard] Initialized:
   postId: "725ef232-6339-4961-8e77-cc33ac4790e1"
   likesCount: 5
   commentsCount: 3
   caption: "hii"
```

### Layer 2: Comment Sheet Load (comment_bottom_sheet.dart)
```
📥 [CommentSheet] Loading comments for postId: "725ef232-6339-4961-8e77-cc33ac4790e1"
✅ [CommentSheet] Loaded 3 comments for postId: "725ef232-6339-4961-8e77-cc33ac4790e1"
   [0] User: acdce624... | Content: "Great post!"
   [1] User: def456... | Content: "Nice work"
   [2] User: ghi789... | Content: "Love this"
```

### Layer 3: Service Call (comment_service_v2.dart)
```
🔍 Fetching comments for post: 725ef232-6339-4961-8e77-cc33ac4790e1
💬 Comments Result Count: 3 for postId=725ef232-6339-4961-8e77-cc33ac4790e1
   [0] 123-abc - "Great post!" by user-abc123
   [1] 234-def - "Nice work" by user-def456
   [2] 345-ghi - "Love this" by user-ghi789
✅ [CommentSheet] Loaded 3 comments for postId: "725ef232-6339-4961-8e77-cc33ac4790e1"
```

## Testing Procedure

### Step 1: Profile Post (Expected: 3 comments visible)
1. Open app on device
2. Navigate to Profile
3. Open a post with comments (e.g., dani1's post)
4. **Watch Flutter console** for logs
5. Copy the postId from logs

### Step 2: Home Feed Same Post (Expected: 3 comments visible)
1. Navigate back to Home Feed
2. Scroll to find the **SAME post** (same postId)
3. Open it
4. **Watch Flutter console** for logs
5. Compare postId and comment count

## What to Look For

### ✅ GOOD - Same PostId & Count
```
Profile:
  postId: "725ef232..."
  commentsCount: 3
  
HomeFeed:
  postId: "725ef232..."  ← SAME!
  commentsCount: 3       ← SAME!
```

### ❌ PROBLEM - Different PostId or Count
```
Profile:
  postId: "725ef232..."
  commentsCount: 3
  
HomeFeed:
  postId: "725ef232..."  ← SAME
  commentsCount: 0       ← DIFFERENT! ❌
  
OR

  postId: "abc123..."    ← DIFFERENT! ❌
  commentsCount: 0
```

## Logs to Filter For

Use these patterns in Flutter console to find relevant logs:
- `🎴 [PostCard]` - Post initialization
- `📥 [CommentSheet]` - Comment sheet loading
- `🔍 Fetching comments` - Service layer
- `💬 Comments Result Count` - Database query results

## If Comment Count is 0 on HomeFeed

### Check Service Level Log
Look for `🔍 Fetching comments` with result count:
- If `Result Count: 0` → Database query returned nothing
- If `Result Count: 3` → Database returned data but UI not displaying

### Check if PostId matches
Compare the exact postId string character-by-character

### Check if Comment Listener is Working
Look for `🔔 [PostCard] Comment listener` logs for INSERT/DELETE events

## Next Steps Based on Findings

**If postIds differ:**
- Problem: PostId being transformed between contexts
- Solution: Add UUID validation middleware

**If service returns 0:**
- Problem: Database query failing for one context
- Solution: Check RLS policies for user permissions

**If service returns 3 but UI shows 0:**
- Problem: UI logic not rendering comments
- Solution: Debug _comments list in CommentBottomSheet

---

**Generated:** With fix for PostgresChangeFilter syntax
**Status:** Ready for manual testing
