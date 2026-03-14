# Followers/Following Screen - Debugging Guide

## What Changed

✅ Fixed the Supabase query for fetching followers/following
✅ Added proper JSON key aliasing (`follower:` and `following:`)
✅ Added debug print statements to trace data flow
✅ Simplified from Riverpod pagination to direct FutureBuilder (more reliable)

---

## How to Test & Debug

### Step 1: Open Profile
Go to any profile screen (your own or another user's)

### Step 2: Tap "Followers" or "Following" Count
Click on the number next to "Followers" or "Following"

### Step 3: Check Console Output

You should see one of these patterns:

#### ✅ SUCCESS (List appears with users)
```
🔥 Tapped on Followers
🔥 effectiveProfileId: b4bb8129-1b05-429e-8915-8c37081703b6
🔍 Loading followers for userId: b4bb8129-1b05-429e-8915-8c37081703b6
📍 Fetching followers for userId: b4bb8129-1b05-429e-8915-8c37081703b6
✅ Got 1 followers
✅ Converted to UserModel: 1 followers
✅ Got followers response: [{"follower": {"id": "...", "username": "dan1", ...}}]
✅ Converted to map: 1 items
```

#### ❌ PROBLEM 1: Black Screen (No Tap Detected)
If you don't see the `🔥 Tapped on Followers` message:
- `effectiveProfileId` is null
- The tap listener isn't being called
- **Fix:** Wait for profile to fully load before clicking

#### ❌ PROBLEM 2: Black Screen (Query Fails)
```
❌ Error loading users: Exception: Failed to fetch followers: ...
```
- **Check:** Supabase connection
- **Check:** RLS policies (see next section)
- **Check:** Foreign key constraint exists

#### ❌ PROBLEM 3: Empty List
```
✅ Got 0 followers
```
- This is normal if you have no followers!
- Should show "No followers yet" message

---

## Supabase Queries (What's Being Sent)

### Followers Query
```sql
SELECT 
  follower:profiles!follows_follower_id_fkey(
    id, 
    username, 
    full_name, 
    profile_photo_url, 
    bio, 
    followers_count, 
    following_count, 
    is_verified
  )
FROM follows
WHERE following_id = '<profileId>'
LIMIT 50
OFFSET 0
```

### Following Query
```sql
SELECT 
  following:profiles!follows_following_id_fkey(
    id, 
    username, 
    full_name, 
    profile_photo_url, 
    bio, 
    followers_count, 
    following_count, 
    is_verified
  )
FROM follows
WHERE follower_id = '<profileId>'
LIMIT 50
OFFSET 0
```

---

## Common Issues & Fixes

### Issue 1: Foreign Key Error
```
Error: Invalid foreign key
```
**Fix:** Make sure your `follows` table has correct foreign key constraints:
```sql
ALTER TABLE follows 
ADD CONSTRAINT follows_follower_id_fkey 
FOREIGN KEY (follower_id) REFERENCES profiles(id) ON DELETE CASCADE;

ALTER TABLE follows 
ADD CONSTRAINT follows_following_id_fkey 
FOREIGN KEY (following_id) REFERENCES profiles(id) ON DELETE CASCADE;
```

### Issue 2: RLS Policy Blocking
```
Error: new row violates row level security policy
```
**Fix:** Your RLS policies on `follows` table should allow SELECT:
```sql
-- Allow viewing any follows (followers/following lists are public)
CREATE POLICY "Anyone can view follows"
  ON follows FOR SELECT
  USING (true);

-- Allow following/unfollowing own follows
CREATE POLICY "Users can manage own follows"
  ON follows FOR INSERT, UPDATE, DELETE
  USING (follower_id = auth.uid());
```

### Issue 3: Wrong JSON Key
```
// In code, using wrong key:
final user = data[index]['profiles']; // ❌ WRONG
// Should be:
final user = data[index]['follower']; // ✅ RIGHT for followers
final user = data[index]['following']; // ✅ RIGHT for following
```

---

## File Changes Made

### [lib/screens/followers_list_screen.dart](lib/screens/followers_list_screen.dart)
- Simple FutureBuilder implementation (not Riverpod)
- Proper error, loading, empty states
- Pull-to-refresh support
- Follow button in each tile
- Profile navigation on tap

### [lib/services/profile_service.dart](lib/services/profile_service.dart)
- Fixed `getFollowers()` query
- Fixed `getFollowing()` query
- Added proper JSON aliasing (`follower:` and `following:`)
- Added all needed profile fields
- Added debug prints

### [lib/screens/profile/profile_screen.dart](lib/screens/profile/profile_screen.dart)
- Made follower/following counts tappable
- Navigation to FollowersListScreen on tap
- Debug prints for tap detection

---

## Next Steps

1. **Check console output** when clicking followers/following
2. **Share the error message** if you get a black screen
3. **Verify Supabase queries** are being sent correctly
4. **Check RLS policies** are not blocking the query

The implementation is now simpler and more reliable! 🚀
