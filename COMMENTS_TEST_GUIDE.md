# Comments Feature - Quick Test Guide

## How to Test Comments Display

### Setup
1. Ensure you have the latest code from `lib/screens/post_detail_screen_simple.dart`
2. Run: `flutter pub get` then `flutter run -d chrome` (or your device)

### Test Case 1: Image Post Comments

**Steps:**
1. Click on an existing image post from the feed
2. Look for "Comments" section below the image and caption
3. Should display:
   - "Comments" heading
   - Either comment list or "No comments yet. Be the first!" message
   - Comment input field at the bottom

**Expected Result:**
- Comments section visible
- If no comments: Empty state message displayed
- If comments exist: List shows username, comment text, and time ago

---

### Test Case 2: Video Post Comments

**Steps:**
1. Click on an existing video post from the feed
2. Video player should display
3. Below video, caption should show
4. Scroll down to see "Comments" section
5. Comments should load with same format as image posts

**Expected Result:**
- Video plays normally
- Comments section visible below video
- Comment input field at bottom

---

### Test Case 3: Submit Comment

**Steps:**
1. Navigate to any post detail screen
2. Scroll to comments section
3. Type text in "Add a comment..." field
4. Click send button
5. Observe the button shows spinner while loading
6. Comment should appear at top of comments list (newest first)
7. Input field should clear

**Expected Result:**
- ✅ Comment posted successfully
- ✅ Comment appears immediately in the list
- ✅ Comment shows current time "now"
- ✅ Snackbar shows "✅ Comment posted!" message

---

### Test Case 4: Comment List Formatting

**Steps:**
1. View a post with multiple comments
2. Check comment formatting:
   - Username in bold
   - Comment text below username
   - Time indicator to the right ("now", "5m ago", etc.)
   - Person icon avatar

**Expected Result:**
- Comments properly formatted
- Times are accurate
- Layout is readable and matches Instagram style

---

### Test Case 5: Error Handling

**Steps:**
1. Try to submit empty comment (click send without typing)
2. Try to view post while not logged in

**Expected Result:**
- Empty comment: No action (or error message)
- Not logged in: Should see message "Please login to comment"

---

### Common Issues & Fixes

#### Issue: Comments section not showing
**Solution:** 
- Check browser console for errors
- Verify `comments` table exists in Supabase
- Verify RLS policies allow reading comments

#### Issue: Comments not saving
**Solution:**
- Check user is logged in (look for auth token)
- Verify `comments` table has correct columns (`id`, `post_id`, `user_id`, `comment_text`, `created_at`)
- Check Supabase logs for insertion errors
- Verify RLS allows INSERT for authenticated users

#### Issue: Comments show old values
**Solution:**
- The app now refreshes comments after each submission
- Try hot reload (r) to refresh data
- Check network tab in browser DevTools

---

### Database Query Verification

To manually check if comments are in the database:

```sql
SELECT 
  c.id,
  c.post_id,
  c.user_id,
  c.comment_text,
  c.created_at,
  p.username
FROM comments c
JOIN profiles p ON c.user_id = p.id
ORDER BY c.created_at DESC;
```

### Expected Data Flow

1. User types comment in TextField → `_commentController.text`
2. User clicks send button → calls `_submitComment()`
3. `_submitComment()` → Validates → Gets user ID from Supabase auth → Inserts to `comments` table
4. After insert success → Refreshes `_commentsFuture` → FutureBuilder rebuilds
5. `_fetchComments()` runs → Queries `comments` table → Returns list
6. ListView builds with formatted comments

---

## Debug Logs to Watch For

When submitting comments, you should see in console:
```
✅ Comment posted successfully
✅ Comment posted!
```

If you see errors:
```
❌ Error posting comment: [error details]
```

Check the error message for what went wrong (table name, column name, RLS policy, etc.)

---

## Next Steps (Optional)

Once comments are working:
- [ ] Add comment edit/delete functionality
- [ ] Add comment likes
- [ ] Add nested replies
- [ ] Add real-time comment updates (Supabase subscriptions)
- [ ] Add user profile photos to comments
- [ ] Add @mentions in comments
