# 🧪 Testing Guide: Comment/Like Count Fix

## Quick Test (5 minutes)

### Test 1: Comment Count Updates on HomeFeed

**Prerequisites:**
- App running on device
- You're logged in
- There's at least one post with comments visible

**Steps:**
1. Open HomeFeed
2. Find a post (any post)
3. Tap the **Comment** button (💬 icon)
4. Type a test comment (e.g., "test")
5. Tap **Send**
6. **Close the comment sheet** (swipe down)
7. **Watch the post you just commented on**

**Expected Result:**
- Comment count on that post **increases by 1**
- The comment bubble shows updated count

**Before Fix:**
- Comment count stays the same (bug)

**After Fix:**
- Comment count updates immediately ✅

---

## Detailed Test (10 minutes)

### Test 2: Profile ↔ HomeFeed Sync

**Prerequisites:**
- App running on device
- Go to your Profile first
- Open a post that has comments

**Steps:**

1. **Profile View:**
   - Open Profile tab
   - Open a post (tap the image)
   - **Note the comment count** (e.g., 3 comments)
   - Open comment sheet to verify
   - Go back to Profile

2. **Add a Comment from Profile:**
   - Open same post again
   - Tap comment
   - Add text: "sync test"
   - Tap Send
   - Close comment sheet
   - **Check comment count** - should be 4 now

3. **Switch to HomeFeed:**
   - Go to HomeFeed tab
   - Find the same post (scroll if needed)
   - **Look at comment count**

**Expected Result (After Fix):**
- HomeFeed shows 4 comments ✅
- Matches what Profile shows ✅

**Before Fix:**
- HomeFeed might show old count (bug)

---

## Manual Refresh Test

### Test 3: Pull-to-Refresh

**Steps:**
1. Open HomeFeed
2. Go to Profile and add a new comment to a post there
3. Switch back to HomeFeed
4. **Pull down to refresh** (scroll at top, drag down)
5. Watch for refresh spinner

**Expected Result:**
- Feed refreshes
- New comment counts appear ✅

---

## Logs to Watch For

**When comment sheet closes:**
```
🔄 [ModernHome] Refreshing posts provider after comment...
```

**When RefreshIndicator is used:**
```
🔄 [ModernHome] Manual refresh triggered
```

**When provider fetches new data:**
```
🎴 [PostCard] Initialized:
   postId: "..."
   commentsCount: X  ← Watch this number change
```

---

## Verification Checklist

- [ ] Test 1: Comment count updates on feed after adding comment
- [ ] Test 2: HomeFeed comment count syncs with Profile
- [ ] Test 3: Pull-to-refresh works and updates data
- [ ] Logs show `🔄 [ModernHome] Refreshing posts provider` after comments
- [ ] No new errors in console (known error about likes.id is not new)
- [ ] Same post shows same comment count in both Profile and HomeFeed

---

## Troubleshooting

### If comment count still doesn't update:

1. **Check if comment was actually saved:**
   - Close comment sheet
   - Open comment sheet again
   - **Is your comment there?** If no → server error
   - If yes → rendering issue

2. **Check logs:**
   - Look for `🔄 [ModernHome] Refreshing posts provider`
   - If not appearing → `_onCommentPressed` not being called correctly
   - If appearing → provider fetch might be failing

3. **Manual test:**
   - Pull down to refresh
   - Do counts update then?
   - If yes → `invalidate()` might have timing issue
   - If no → provider fetch itself is broken

### If profile still doesn't match homefeed:

1. Go to Profile
2. **Don't add any comments**
3. Just open a post
4. Check count
5. Switch to HomeFeed
6. Find same post
7. Check count

**If they differ even without changes:**
- Different posts (wrong one)
- UUID mismatch between contexts
- Profile and HomeFeed loading different data

---

## Success Criteria

✅ **Fix is working if:**
- HomeFeed shows same comment count as Profile
- Comment count updates after adding comment
- Pull-to-refresh actually refreshes (not just delay)
- No new errors beyond known `likes.id` issue

❌ **Fix not working if:**
- HomeFeed still shows different counts than Profile
- Comment count doesn't change after adding comment
- Pull-to-refresh has no effect

---

**Last Updated:** Same session as fix deployment  
**Status:** Ready for manual testing on device
