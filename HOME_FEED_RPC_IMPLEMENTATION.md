# Home Feed Implementation Guide (RPC + Realtime)

## Overview

This guide shows how to implement the Instagram-style home feed using:
- ✅ RPC function for fast, safe feed loading
- ✅ Realtime listeners for auto-updates
- ✅ Built-in support for followers/following
- ✅ Pull-to-refresh and error handling

## Files Created

| File | Purpose |
|------|---------|
| `lib/services/feed_service_rpc.dart` | RPC-based feed loading |
| `lib/services/feed_realtime_listener.dart` | Realtime feed updates |
| `lib/screens/home/home_feed_screen_rpc.dart` | Complete feed UI |
| `RPC_FUNCTION_SETUP.md` | SQL function setup |

---

## Step 1: Create RPC Function in Supabase

Go to **Supabase Dashboard** → **SQL Editor** → **New Query**

```sql
CREATE OR REPLACE FUNCTION get_home_feed(uid UUID, p_limit INT DEFAULT 20)
RETURNS TABLE (
  id UUID,
  user_id UUID,
  media_url TEXT,
  caption TEXT,
  created_at TIMESTAMP WITH TIME ZONE,
  username VARCHAR,
  avatar_url TEXT
) AS $$
BEGIN
  RETURN QUERY
  SELECT DISTINCT ON (p.id)
    p.id,
    p.user_id,
    p.media_url,
    p.caption,
    p.created_at,
    pr.username,
    pr.avatar_url
  FROM posts p
  JOIN profiles pr ON p.user_id = pr.id
  WHERE 
    p.user_id = uid OR 
    p.user_id IN (
      SELECT following_id
      FROM followers
      WHERE follower_id = uid AND status = 'approved'
    )
  ORDER BY p.id, p.created_at DESC
  LIMIT p_limit;
END;
$$ LANGUAGE plpgsql;
```

✅ Click **Run** to create the function

---

## Step 2: Use in Home Screen

### Option A: Replace Current Home Screen

In your main navigation, use the new RPC feed:

```dart
// In main_screen.dart or wherever you navigate

const HomeFeedScreenRPC()  // Instead of current HomeScreen
```

### Option B: Add as New Tab

Or add it as a separate option.

---

## Step 3: Customize for Your UI

The `HomeFeedScreenRPC` has basic post UI. Enhance it:

```dart
// In _buildPostCard(), replace the simple UI with your custom widgets

// Use your existing post widgets:
return IndiaGramFeedPostItem(
  post: PostModel.fromJson(post),
  onCommentPressed: () { /* ... */ },
  onSharePressed: () { /* ... */ },
);
```

---

## What Each Service Does

### FeedServiceRPC

```dart
final feedService = FeedServiceRPC();

// Load feed (fresh)
final feed = await feedService.loadHomeFeed(limit: 20);

// With pagination (for infinite scroll)
final feed = await feedService.loadHomeFeedPaginated(
  limit: 20,
  lastCursor: lastCreatedAt,
);
```

### FeedRealtimeListener

```dart
final listener = FeedRealtimeListener();

// Start listening for new posts
listener.startListening(() {
  print('New post! Refresh feed...');
  refreshFeed();
});

// Stop when done (call in dispose)
listener.stopListening();

// Check connection status
if (listener.isListening) {
  print('✅ Connected to realtime');
}
```

---

## How It Works

### Loading Feed

```
User opens home screen
       ↓
loadHomeFeed() RPC call
       ↓
Database checks:
  - Is user_id = current user? → Include
  - Is user in followed users? → Include
  - Order by created_at DESC
       ↓
Returns List<Map<String, dynamic>>
       ↓
Render in ListView
```

### Realtime Updates

```
New post inserted into posts table
       ↓
Realtime subscription detects INSERT event
       ↓
Notify listeners via callback
       ↓
Call refreshFeed()
       ↓
Load fresh feed from RPC
       ↓
UI updates automatically
```

---

## Features Included

| Feature | How It Works |
|---------|-------------|
| **Your Posts** | WHERE user_id = uid |
| **Followed Posts** | WHERE user_id IN (followed users) |
| **Approved Only** | AND status = 'approved' |
| **Newest First** | ORDER BY created_at DESC |
| **Realtime Auto-Update** | Listens to INSERT events |
| **Pull-to-Refresh** | RefreshIndicator widget |
| **Error Handling** | Shows error message + retry |
| **Empty State** | Shows "Follow people" message |
| **User Info** | Includes username, avatar_url |

---

## Integration Checklist

- [ ] Create RPC function in Supabase
- [ ] Test RPC function with SQL:
  ```sql
  SELECT * FROM get_home_feed('YOUR_USER_ID'::UUID, 20);
  ```
- [ ] Import `HomeFeedScreenRPC` in your main navigation
- [ ] Use `HomeFeedScreenRPC()` instead of current home screen
- [ ] Test loading feed - should show your posts + followed users' posts
- [ ] Test realtime - create a new post in another account, should appear in real-time
- [ ] Customize post card UI to match your design
- [ ] Test error handling - turn off internet, should show error + retry
- [ ] Test empty state - new account with no follows should show empty message

---

## Performance Tips

1. **Big Followers List?**
   - Start with `limit: 20` posts
   - Implement pagination for "load more"

2. **Too Many RPC Calls?**
   - Use realtime listener instead of polling
   - Call `loadFeed()` only once on init
   - Listener calls it automatically when new posts appear

3. **Slow Join?**
   - Index on `followers.follower_id` and `followers.following_id`
   - Index on `posts.created_at`

---

## Troubleshooting

### Error: "function get_home_feed does not exist"

1. Check Supabase → SQL Editor → Functions
2. Make sure you ran the CREATE FUNCTION query
3. Refresh page and try again

### Feed shows only own posts, not followed users

1. Check followers table - do you have entries?
2. Check status = 'approved' - are they approved?
3. Test with SQL directly:
   ```sql
   SELECT * FROM get_home_feed('YOUR_USER_ID'::UUID);
   ```

### Realtime not updating

1. Check console - does it say "connected"?
2. Create a new post - does it trigger callback?
3. Check network - is websocket open?

### Show as Realtime indicator in AppBar

Look for the green/red dot in top right of AppBar

- 🟢 Green = Connected
- 🔴 Red = Disconnected

---

## Next Steps

1. ✅ Basic feed loading - DONE
2. ✅ Realtime updates - DONE  
3. ⏳ Infinite scroll with pagination
4. ⏳ Like/comment functionality
5. ⏳ Share functionality
6. ⏳ Save posts

See individual feature docs for those.

