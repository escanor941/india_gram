✅ MULTI-DEVICE / MULTI-USER TEST FLOW

## The Architecture (Simplified & Clean)

```
┌─────────────────┐
│   Device A      │
│   Like button   │
│    onPressed()  │
└────────┬────────┘
         │
         ├→ setLiked(id, true)  ← Instant UI feedback (❤️ turns red)
         │
         └→ await like(id)      ← Insert to DB
              │
              ↓
         ┌──────────────┐
         │  Supabase    │
         │  DB Trigger  │
         │  Updates     │
         │  likes_count │
         └───────┬──────┘
                 │
                 ↓ Realtime Event
         ┌──────────────────────┐
         │ PostsNotifier._apply()
         │ Updates state with
         │ new likesCount
         └──────────────────────┘
                 │
                 ├→ Device A sees count update
                 │
                 ├→ Device B auto-updates (realtime)
                 │
                 └→ Device C auto-updates (realtime)
```

---

## Test Scenario: 4 Devices (Must Pass All)

### Setup
- Post ID: `post-123`
- Initial likes: 5
- Device A & B: Same user (logged in)
- Device C: Different user
- Device D: Different user

---

## Test 1: Like from Device A

### Step 1.1: Device A - Like Action
```
Action: Tap ❤️ on post
```

**Expected:**
```
✅ Heart changes to red IMMEDIATELY
✅ Tap is instant (no loading spinner needed)
✅ No error message
```

**Behind the scenes:**
```dart
notifier.setLiked(post.id, true);  // UI updates NOW
await likeService.like(post.id);   // DB insert in background
```

---

### Step 1.2: Device A - Count Appears
```
Timing: Wait 1-2 seconds
```

**Expected:**
```
✅ Count changes from "5" to "6"
✅ Appears without page refresh
✅ Other posts' counts unchanged
```

**Behind the scenes:**
```
1. DB trigger updates likes_count to 6
2. Realtime event fires
3. PostsNotifier._apply() updates state
4. Widget rebuilds automatically
```

---

## Test 2: Device B Same Post (Instant Sync)

### Step 2.1: Device B - Before Like
```
Action: Open same post on Device B
```

**Expected:**
```
✅ Already shows 6 likes (from DB)
✅ Heart is grey (not liked by Device B user)
✅ No wait time
```

**Why:**
```
- PostsNotifier loads once from get_home_feed
- DB already has updated count
- Device B sees current state
```

---

### Step 2.2: Device B - Realtime Update
```
Timing: Check after 1-2 seconds if count changes again
Action: (Nothing - we're just watching)
```

**Expected:**
```
✅ Count stays 6
✅ No extra updates
✅ Clean realtime (no spam)
```

**Why:**
```
- If Device C likes → count becomes 7 → Device B sees it
- If Device D likes → count becomes 8 → Device B sees it
- But Device A sees them first (already subscribed)
```

---

## Test 3: Device C Profile View

### Step 3.1: Device C - View Profile
```
Action: Open user's profile (Device A's profile)
Displays: ProfilePostsGrid
```

**Expected:**
```
✅ Post shows 6 likes (current count)
✅ Heart is grey (Device C didn't like)
✅ Grid loads instantly
```

**Why:**
```
- ProfilePostsGrid watches postsProvider
- Same data as Device A & B
- Count updates automatically via realtime
```

---

## Test 4: Device D - Like Same Post

### Step 4.1: Device D - Like
```
Action: Tap ❤️
Timing: While A, B, C are watching
```

**Expected:**
```
✅ Device D: Heart red immediately
✅ Device D: Count 6 → 7 after 1-2 sec
```

---

### Step 4.2: ALL Devices Update
```
Timing: Wait 1-2 seconds
```

**Expected:**
```
✅ Device A: Count updates (realtime)
✅ Device B: Count updates (realtime)
✅ Device C: Count updates (realtime)
✅ Device D: Count already updated
✅ Same count everywhere: 7
✅ No duplicate updates in logs
```

**Why:**
```
1. Device D inserts row in likes table
2. DB trigger fires (likes_count = 7)
3. ONE realtime event broadcasts
4. All 4 devices receive same event
5. All update to 7 instantly
```

---

## Test 5: Unlike (Reverse Flow)

### Step 5.1: Device A - Unlike
```
Action: Tap red ❤️ again
```

**Expected:**
```
✅ Heart turns grey IMMEDIATELY
✅ 1-2 seconds later: Count 7 → 6
```

---

### Step 5.2: All Devices See It
```
Timing: Watch for 2 seconds
```

**Expected:**
```
✅ Device B: Heart grey, count 6
✅ Device C: Count 6, heart grey
✅ Device D: Count 6 (no change - didn't unlike)
```

---

## Test 6: Comments (Same Flow)

### Step 6.1: Device A - Add Comment
```
Action: Type "Hello" + tap Send
```

**Expected:**
```
✅ Comment appears immediately
✅ Comment count 2 → 3 after 1-2 sec
```

---

### Step 6.2: All Devices
```
Timing: Watch
```

**Expected:**
```
✅ Device B: Comment appears, count updates
✅ Device C: Comment doesn't appear, count updates
✅ Device D: Comment doesn't appear, count updates
```

**Why:**
```
- Comments show realtime
- Count updates for everyone
- Different users see different comments
```

---

## Test 7: Offline Recovery

### Step 7.1: Device A - Go Offline
```
Action: Turn off WiFi/mobile
Action: Like post 5 times
```

**Expected:**
```
✅ Errors appear (timeout)
✅ Hearts don't turn red
✅ Nothing gets inserted
```

---

### Step 7.2: Device A - Back Online
```
Action: Turn WiFi/mobile back on
```

**Expected:**
```
✅ State syncs from DB
✅ Counts are correct
✅ Likes from online devices applied
```

---

## Success Criteria (ALL Must Pass)

- [x] Like shows red heart immediately
- [x] Count updates in 1-2 seconds
- [x] All devices sync automatically
- [x] No duplicate count updates
- [x] Unlike works the same way
- [x] Comments follow same pattern
- [x] Profile/detail/feed all stay in sync
- [x] No errors in logs
- [x] DB has no duplicate rows
- [x] Offline recovery works

---

## Code Locations

| Feature | File | Method |
|---------|------|--------|
| Global state | `post_provider.dart` | `PostsNotifier` |
| Like action | `like_service.dart` | `like()` |
| Unlike action | `like_service.dart` | `unlike()` |
| Add comment | `comment_service.dart` | `addComment()` |
| UI feedback | `like_button.dart` | `onPressed()` |
| UI display | `post_card.dart` | Display counts |

---

## How to Run Test

### Setup Multiple Devices
```
1. Build on 4 emulators/devices
2. Login same account on A & B
3. Login different accounts on C & D
4. Navigate all to same post
```

### Run Test
```
1. Device A taps like
   Check: Heart red? Yes ✓
2. Wait 2 seconds
   Check: Count +1? Yes ✓
3. Device B checks same post
   Check: Count same? Yes ✓
4. Device C checks profile
   Check: Count same? Yes ✓
5. Device D likes same post
   Check: All update? Yes ✓
```

---

## Debug Info (If Test Fails)

### Hearts Not Red
```
❌ Issue: setLiked() not called or not watching provider
✅ Fix: Check LikeButton watches postsProvider
```

### Count Not Updating
```
❌ Issue: DB trigger not working or realtime not firing
✅ Fix: 
   1. Check DB directly (manual query)
   2. Check logs for realtime events
   3. Restart app (reconnect channel)
```

### Different Counts on Different Devices
```
❌ Issue: Realtime not syncing or different data loaded
✅ Fix:
   1. Check all devices connected to same DB
   2. Check all devices subscribed to 'posts-sync'
   3. Restart all devices
```

### Duplicate Rows in DB
```
❌ Issue: Service inserting twice or no unique constraint
✅ Fix:
   1. Check DB has unique constraint: (post_id, user_id)" on likes
   2. Check service doesn't call like() twice
   3. Check transaction isolation
```

---

## Architecture Summary

**PostsNotifier = One listener, always in sync**
- Load once
- Listen always
- Apply updates immediately
- Never mutate counts manually

**Services = Atomic operations only**
- Insert/delete only
- No count calculations
- Let DB trigger handle everything

**UI = Optimistic + safe**
- Instant feedback
- Delayed count sync
- Realtime fills the gap
- Instagram UX

**Database = Source of truth**
- Counts live here
- Triggers do the math
- Realtime sends updates
- Flutter just displays

---

## ✅ Test Result Template

Use this to document your test:

```
TEST RESULT: Multi-Device Like Sync
Date: [DATE]
Duration: [TIME]

Device A (Like):
  ✓ Heart turns red immediately
  ✓ Count updates in 1.5 seconds
  ✓ No errors

Device B (Watch):
  ✓ Count same as Device A
  ✓ Updated in 2 seconds from A's action
  ✓ No refresh needed

Device C (Profile):
  ✓ Profile shows correct count
  ✓ Updates automatically
  ✓ No stale data

Device D (Unlike):
  ✓ Unlike works
  ✓ Count decreases
  ✓ All devices sync

Result: ✅ PASS
```

---

**If all tests pass → System is correct and production-ready!**
