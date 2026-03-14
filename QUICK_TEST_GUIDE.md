# 🧪 QUICK TEST GUIDE - Delete & Realtime Likes

## Device: Android (LM X440IM)

---

## Test 1: Delete Functionality ✅

### Profile Grid Delete

**Steps:**
1. Open app → Navigate to Profile
2. See your posts in 3-column grid
3. **Long-press** any post (or short-press depending on implementation)
   - Should see red ❌ or 🗑️ button in top-right corner
4. Tap delete button
5. Dialog appears: "Delete this post? This action cannot be undone"
6. Tap **"Delete"** (red button)
7. Loading spinner appears
8. Post disappears from grid instantly

**Expected Logs:**
```
🗑️ Post deleted: {postId}
✅ ProfileController: Removed post. Count: X → X-1
✅ Post deleted successfully
```

**Success Criteria:**
- ✅ Delete dialog appears
- ✅ Post vanishes from grid
- ✅ Grid refreshes without deleted post
- ✅ Success message shows
- ✅ Logs show deletion

---

### Reel Video Delete

**Steps:**
1. Open app → Navigate to Reels feed
2. Scroll to find your own video (check username)
3. Look for **🗑️ button in top-left corner**
4. Tap delete button
5. Dialog: "Delete this post?"
6. Tap **"Delete"**
7. Video closes, goes back to feed

**Expected Logs:**
```
💗 Post deleted: {postId}
✅ ProfileController: Removed post
✅ Post deleted successfully
```

**Success Criteria:**
- ✅ Delete button visible (only your posts)
- ✅ Confirmation dialog appears
- ✅ Reel closes after delete
- ✅ Goes back to feed
- ✅ Post removed from profile grid

---

## Test 2: Realtime Likes 💗

### Single Device Test

**Steps:**
1. Open app on your phone
2. Go to **Profile** tab
3. See your posts with like counts
4. Tap **❤️ button** on any post
5. Like count should **increase instantly**
6. Heart icon should **fill with red**
7. Tap again to **unlike**
8. Count should **decrease instantly**

**Expected Logs:**
```
💗 FeedController: Like update for post {postId} - Count: X → X+1
✅ ProfileController updated with like: {postId}
```

**Success Criteria:**
- ✅ Like count increases/decreases instantly
- ✅ Heart icon fills/unfills
- ✅ No loading spinner
- ✅ Happens immediately
- ✅ Logs show realtime event

---

### Multi-Device Test (If You Have 2 Devices)

**Setup:**
- Device A: Your Android phone (LM X440IM)
- Device B: Another phone or tablet logged in

**Steps:**
1. **Device A:** Open Profile → See posts
2. **Device B:** Open Profile → See same posts
3. **Device A:** Like a post (watch count increase)
4. **Device B:** Watch like count increase automatically ✨
   - Should update without refreshing
   - Should be instant (< 1 second)
5. **Device B:** Unlike the post
6. **Device A:** See count decrease instantly

**Expected Result:**
```
Device A: Tap ❤️
  ↓
Database: INSERT into likes
  ↓
Device B: Instant update! Count goes up
  ↓
No page refresh needed
```

**Success Criteria:**
- ✅ Like appears instantly on other device
- ✅ No manual refresh required
- ✅ Both devices in sync
- ✅ Works across network
- ✅ Logs show realtime event

---

## Debugging

### Check Logs in Flutter Console

**Open Flutter console:**
1. VS Code → Terminal
2. Run: `flutter run -d 907OPPM3057792`
3. Watch console for logs

**Search for:**
- `💗` = Like events
- `🗑️` = Delete events
- `✅` = Successful operations
- `❌` = Errors
- `⚠️` = Warnings

### Common Issues

| Issue | Solution |
|-------|----------|
| Delete button not visible | Only shows for your own posts. Check you're on your profile. |
| Delete button visible but not working | Check logs for errors. Ensure user is authenticated. |
| Like count not updating | Check if `likes` table replication is enabled on Supabase. |
| Like updates slowly (> 1s) | Could be network latency. Try again on faster WiFi. |
| App crashes on delete | Check logs for null pointer exceptions. |
| Like button grayed out | May require authentication. Log in again. |

---

## Enable Realtime on Supabase (If Not Done)

**Check replication status:**

1. Open Supabase Console
2. Go to **Settings → Database → Replication**
3. Under "Publication supabase_realtime", check:
   ```
   ☑️ posts
   ☑️ likes      ← Should be checked
   ☑️ comments
   ☑️ follows
   ```

4. If `likes` is NOT checked:
   - Click ☐ likes → Check it
   - Wait 30 seconds for sync

**Verify via SQL:**
```sql
-- Go to SQL Editor in Supabase
SELECT * FROM pg_publication WHERE pubname = 'supabase_realtime';

-- Should show table names including 'likes'
```

---

## Test Checklist

### Delete Tests
- [ ] Profile grid: Delete button appears
- [ ] Profile grid: Confirmation dialog shows
- [ ] Profile grid: Post deleted instantly
- [ ] Profile grid: Count updated
- [ ] Reel video: Delete button appears
- [ ] Reel video: Reel closes after delete
- [ ] Reel video: Post removed from profile
- [ ] Logs show all operations

### Like Tests
- [ ] Single device: Like count increases
- [ ] Single device: Unlike count decreases
- [ ] Single device: Heart icon updates
- [ ] Multi-device: Other device sees update (if available)
- [ ] Multi-device: No refresh needed
- [ ] Logs show: "💗 Realtime like event"

---

## Expected Console Output

### When You Like a Post
```
💗 Realtime like event: Post abc123 - isLiked: true
💗 FeedController: Like update for post abc123 - Count: 5 → 6
✅ ProfileController updated with like: abc123
```

### When You Delete a Post
```
🗑️ Post deleted: post123
✅ Post deleted successfully
✅ ProfileController: Removed post. Count: 8 → 7
```

### When Someone Likes Your Post (Multi-device)
```
[Other Device]
💗 Realtime like event: Post xyz789 - isLiked: true
💗 ProfileController: Like update for post xyz789 - Count: 12 → 13
✅ ProfileController updated with like: xyz789
```

---

## Video Recording Tips

If testing with 2 devices, you can record to show realtime:

**Setup:**
1. Phone A: Open profile with post visible
2. Phone B: Ready to like
3. Record screen of Phone A
4. On Phone B: Tap like
5. Watch Phone A's like count update in recording

**Result:** Proof of instant realtime sync! 📹

---

## After Testing

**Report back with:**
1. ✅ What worked perfectly
2. ⚠️ Any issues encountered
3. 📊 Performance (how fast was the update?)
4. 💬 Any unexpected behavior
5. 📱 Device info (if different from LM X440IM)

**Example Report:**
```
✅ Delete button works, dialog confirms
✅ Post deleted instantly from grid
⚠️ Realtime like takes ~2 seconds (slow network?)
✅ Multi-device like sync works perfectly
🎯 Ready for next feature: Comments realtime
```

---

## Next Testing Phase

Once you confirm delete + likes work:

1. **Comments realtime**
   - Post comment
   - See it appear instantly
   - Watch on another device

2. **Follows realtime**
   - Follow user
   - Follower count updates live
   - Works across devices

3. **Full Instagram experience**
   - Delete, like, comment, follow
   - All realtime
   - All devices in sync

---

**Happy testing! 🚀**

Let me know if you find any issues or want to proceed with the next feature.
