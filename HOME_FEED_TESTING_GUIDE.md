# Home Feed Testing Guide

## Pre-Test Checklist

- [ ] RPC function created in Supabase
- [ ] At least 2 test user accounts
- [ ] User A follows User B
- [ ] User B has created at least 1 post
- [ ] Both users can log in

---

## Test 1: RPC Function Works

### Step 1: Get Your User ID
```dart
// In Flutter
final userId = SupabaseConfig.currentUserId;
print('Your ID: $userId');
```

Or from Supabase Dashboard → Users

### Step 2: Test the RPC Function
Go to **Supabase Dashboard** → **SQL Editor** → **New Query**

```sql
SELECT * FROM get_home_feed('PASTE_YOUR_USER_ID_HERE'::UUID, 20);
```

Expected result:
- ✅ Your own posts
- ✅ Posts from users you follow (if you follow anyone)
- ✅ Ordered by created_at DESC

If you see **error**, check:
- [ ] User ID is valid UUID format
- [ ] Function was created (check Functions section)
- [ ] No typos in function name `get_home_feed`

---

## Test 2: Load Feed in App

### Setup
1. Open app, log in as User A
2. Import `feed_service_rpc.dart`
3. Add test code to your home screen

### Test Code
```dart
import 'package:india_gram/services/feed_service_rpc.dart';

// In your screen/widget
final feedService = FeedServiceRPC();
final feed = await feedService.loadHomeFeed();
print('Loaded ${feed.length} posts');
feed.printSummary();
```

Expected output:
```
✅ Feed loaded: 5 posts
📰 Feed Summary:
  Total posts: 5
  [0] user_a - This is my caption...
  [1] user_b - Another post...
  [2] user_a - Third post...
```

If you see **error**, check:
- [ ] User is logged in (`currentUser` not null)
- [ ] RPC function exists in Supabase
- [ ] Your follower relationships are set up

---

## Test 3: Full Screen Implementation

### Setup
1. Replace your current home screen with:
```dart
import 'package:india_gram/screens/home/home_feed_screen_rpc.dart';

return HomeFeedScreenRPC();
```

### Test Cases

**Test 3A: Loading State**
- [ ] App shows loading spinner while fetching
- [ ] Spinner disappears after ~500ms
- [ ] Posts appear in list

**Test 3B: Display Posts**
- [ ] Your posts appear
- [ ] Followed users' posts appear
- [ ] Not-followed users' posts do NOT appear
- [ ] Posts ordered newest first

**Test 3C: User Info**
- [ ] Username shows under avatar
- [ ] Avatar image loads
- [ ] Caption displays below post

**Test 3D: Pull-to-Refresh**
- [ ] Swipe down on feed
- [ ] Loading shows
- [ ] Feed refreshes
- [ ] New posts appear (if created during test)

**Test 3E: Empty State**
- [ ] Log in as brand new user (no posts, no follows)
- [ ] Should see "No posts yet" message
- [ ] Should see "Follow people" text
- [ ] Should see "Discover Users" button

**Test 3F: Error State**
- [ ] Turn off internet
- [ ] Try to refresh
- [ ] Should show error message
- [ ] "Retry" button should appear
- [ ] Turn on internet, click Retry
- [ ] Feed loads successfully

---

## Test 4: Realtime Updates

### Setup
1. Have app open on User A's account
2. Open another browser/device with User B logged in
3. User B should follow User A first

### Test Procedure

**Step 1: Verify Connection**
- [ ] Look at top-right of home screen
- [ ] Green dot should appear (realtime connected)
- [ ] If red, realtime is not connected

**Step 2: Create Post as User B**
- [ ] Log in as User B
- [ ] Create a new post
- [ ] DO NOT refresh User A's feed manually

**Step 3: Check User A's Feed**
- [ ] Go back to User A's screen
- [ ] Post should appear automatically
- [ ] Check console logs:
  ```
  📰 New post detected - refreshing feed
  ✅ Feed loaded: X posts
  ```

**Step 4: Multiple Posts**
- [ ] User B creates 3 more posts
- [ ] All should appear in User A's feed automatically
- [ ] No manual refresh needed

### Expected Timing
| Event | Time |
|-------|------|
| Post created | T=0s |
| Realtime notifies | T=~50ms |
| Feed refresh starts | T=~100ms |
| Feed refreshed | T=~300ms |
| UI updates | T=~350ms |

If posts **don't appear**:
- [ ] Check green dot is showing (connected)
- [ ] Check browser console for errors
- [ ] Try manual refresh (pull down)
- [ ] Check network in browser DevTools - is WebSocket open?

---

## Test 5: Followers Logic

### Setup
- User A (logged in to app)
- User B (created post)
- User C (created post)

### Test Procedure

**Step 1: Follow User B**
- [ ] User A navigates to Discover
- [ ] Finds User B
- [ ] Clicks Follow
- [ ] Confirms follow request accepted (status = 'approved')

**Step 2: Check Feed**
- [ ] User A's feed now shows User B's posts
- [ ] Verify in database: followers table has follower_id=A, following_id=B, status='approved'

**Step 3: Don't Follow User C**
- [ ] User C's posts should NOT appear in User A's feed
- [ ] Even if User C created posts

**Step 4: Unfollow User B**
- [ ] User A unfollows User B
- [ ] Delete from followers table
- [ ] User B's posts should disappear from User A's feed

**Step 5: View Own Posts**
- [ ] User A creates a post
- [ ] Post should appear in their own feed
- [ ] User B should see it in their feed (if they follow A)

---

## Test 6: Performance Tests

### Test 6A: Large Feed (50 posts)
```dart
final feed = await feedService.loadHomeFeed(limit: 50);
// Measure time
print('Loaded in $duration ms');
```

Expected: < 500ms

### Test 6B: Pagination (100 posts total)
```dart
// Load first 20
var feed1 = await feedService.loadHomeFeed(limit: 20);

// Load next 20
var feed2 = await feedService.loadHomeFeedPaginated(
  limit: 20,
  lastCursor: DateTime.parse(feed1.last['created_at']),
);
```

Expected: Each call < 500ms

### Test 6C: Realtime Delay
1. Create post as User B
2. Time until it appears in User A's feed
3. Expected: < 1 second

---

## Test 7: Edge Cases

**Test 7A: User Follows Themselves**
- [ ] Even if data allows it, should still work
- [ ] User's posts appear once (not duplicated)

**Test 7B: No Posts**
- [ ] New user with no posts, no follows
- [ ] Feed shows empty state
- [ ] No errors in console

**Test 7C: Pending Follow Requests**
- [ ] User A sends follow request to User B (status='pending')
- [ ] User B's posts do NOT appear in User A's feed
- [ ] After approval (status='approved'), posts appear

**Test 7D: Deleted User**
- [ ] User B deletes account
- [ ] Their follower record exists but user doesn't
- [ ] Should handle gracefully (no crash)

**Test 7E: Very Long Caption**
- [ ] Post with 1000+ character caption
- [ ] Should display fully (maybe with scroll)
- [ ] Should not break layout

**Test 7F: Missing Media**
- [ ] Post with caption but no media_url
- [ ] Should still display
- [ ] Should not crash

---

## Automated Test Checklist

```dart
// Add this to your test files

void main() {
  group('Home Feed Tests', () {
    late FeedServiceRPC feedService;
    
    setUp(() {
      feedService = FeedServiceRPC();
    });

    test('load home feed returns list', () async {
      final feed = await feedService.loadHomeFeed();
      expect(feed, isNotEmpty);
    });

    test('feed contains required fields', () async {
      final feed = await feedService.loadHomeFeed(limit: 1);
      expect(feed, isNotEmpty);
      
      final post = feed[0];
      expect(post['id'], isNotNull);
      expect(post['username'], isNotNull);
      expect(post['avatar_url'], isNotNull);
      expect(post['caption'], isNotNull);
      expect(post['created_at'], isNotNull);
    });

    test('realtime listener connects', () async {
      final listener = FeedRealtimeListener();
      listener.startListening(() {});
      
      await Future.delayed(Duration(seconds: 2));
      expect(listener.isListening, true);
      
      listener.stopListening();
    });
  });
}
```

---

## Troubleshooting

### Problem: Empty feed even though I have posts

**Solution:**
1. Check you're querying your own user ID
2. SQL test: `SELECT COUNT(*) FROM posts WHERE user_id = 'YOUR_ID'`
3. Are posts actually in the database?

### Problem: "function get_home_feed does not exist"

**Solution:**
1. Go to Supabase Dashboard
2. Check SQL Editor → Functions
3. Make sure `get_home_feed` appears in the list
4. If not, run the CREATE FUNCTION SQL again

### Problem: Realtime not updating

**Solution:**
1. Check network tab - search for "PostgreSQL"
2. Should see WebSocket connection
3. If not, realtime is disabled
4. Check Supabase project settings

### Problem: User B's posts don't appear

**Solution:**
1. Check followers table:
   ```sql
   SELECT * FROM followers WHERE follower_id = 'USER_A_ID';
   ```
2. Make sure status = 'approved'
3. Test SQL directly with correct IDs

### Problem: Crash when loading feed

**Solution:**
1. Check console for exception
2. Verify post model fields match RPC return
3. Check for null values in returned data

---

## Sign-Off Checklist

- [ ] Test 1: RPC function works with SQL
- [ ] Test 2: Feed loads in app
- [ ] Test 3: Full screen implementation
- [ ] Test 4: Realtime updates
- [ ] Test 5: Followers logic
- [ ] Test 6: Performance acceptable
- [ ] Test 7: Edge cases handled
- [ ] No errors in console
- [ ] Ready for production

---

## Next Steps After Testing

1. ✅ Create proper post UI widget (customize post card)
2. ✅ Wire up like functionality
3. ✅ Wire up comment functionality
4. ✅ Wire up share functionality
5. ✅ Implement infinite scroll pagination
6. ✅ Add analytics tracking

