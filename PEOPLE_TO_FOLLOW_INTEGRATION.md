# People to Follow - Integration Guide

## Quick Start

### 1. Database Setup (5 minutes)

Run these SQL commands in your Supabase SQL Editor:

#### Create Functions
```sql
-- Increment followers
CREATE OR REPLACE FUNCTION increment_followers(target_id uuid)
RETURNS void AS $$
BEGIN
  UPDATE profiles SET followers_count = followers_count + 1 WHERE id = target_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Decrement followers
CREATE OR REPLACE FUNCTION decrement_followers(target_id uuid)
RETURNS void AS $$
BEGIN
  UPDATE profiles SET followers_count = GREATEST(followers_count - 1, 0) WHERE id = target_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Increment following
CREATE OR REPLACE FUNCTION increment_following(target_id uuid)
RETURNS void AS $$
BEGIN
  UPDATE profiles SET following_count = following_count + 1 WHERE id = target_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Decrement following
CREATE OR REPLACE FUNCTION decrement_following(target_id uuid)
RETURNS void AS $$
BEGIN
  UPDATE profiles SET following_count = GREATEST(following_count - 1, 0) WHERE id = target_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
```

#### Create Indexes
```sql
CREATE INDEX idx_profiles_onboarding_completed ON profiles(onboarding_completed);
CREATE INDEX idx_follows_follower_id ON follows(follower_id);
CREATE INDEX idx_follows_following_id ON follows(following_id);
CREATE INDEX idx_follows_both ON follows(follower_id, following_id);
```

#### Ensure Tables Exist
```sql
-- Check profiles table (should exist)
SELECT * FROM profiles LIMIT 1;

-- Check follows table exists, if not create:
CREATE TABLE IF NOT EXISTS follows (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  follower_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  following_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  created_at timestamp DEFAULT now(),
  UNIQUE(follower_id, following_id),
  CONSTRAINT no_self_follow CHECK (follower_id != following_id)
);
```

### 2. Enable RLS

```sql
-- profiles table
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
CREATE POLICY "auth_read_completed" ON profiles FOR SELECT TO authenticated USING (onboarding_completed = true);
CREATE POLICY "users_read_own" ON profiles FOR SELECT USING (auth.uid() = id);
CREATE POLICY "users_update_own" ON profiles FOR UPDATE USING (auth.uid() = id) WITH CHECK (auth.uid() = id);

-- follows table
ALTER TABLE follows ENABLE ROW LEVEL SECURITY;
CREATE POLICY "auth_read_follows" ON follows FOR SELECT TO authenticated USING (true);
CREATE POLICY "insert_own_follows" ON follows FOR INSERT WITH CHECK (auth.uid() = follower_id);
CREATE POLICY "delete_own_follows" ON follows FOR DELETE USING (auth.uid() = follower_id);
```

### 3. Navigate to Screen

Add this to your navigation (e.g., in MainScreen or a menu):

```dart
import 'screens/people_to_follow_screen.dart';

// When you want to open the screen:
Navigator.of(context).push(
  MaterialPageRoute(
    builder: (context) => const PeopleToFollowScreen(),
  ),
);
```

### 4. Hot Reload & Test

The feature is complete! Just hot reload your app.

---

## Feature Checklist

✅ Fetches profiles with `onboarding_completed = true`  
✅ Excludes current user  
✅ Excludes already-followed users  
✅ Follow button toggles follow/unfollow  
✅ Unfollow button toggles back  
✅ Loading spinner during follow action  
✅ Loading state when fetching list  
✅ Empty state when no one to follow  
✅ Error state with retry button  
✅ Shows username, full name, bio, follower count  
✅ Session gated (authenticated only)  
✅ RLS-safe queries  
✅ Updates counts properly  

---

## Code Structure

```
services/
  └── people_to_follow_service.dart
      ├── fetchPeopleToFollow()     # Main query
      ├── followUser()              # Create follow
      ├── unfollowUser()            # Delete follow
      └── isFollowing()             # Check status

providers/
  └── people_to_follow_provider.dart
      ├── peopleToFollowProvider          # FutureProvider for list
      ├── isFollowingProvider             # FutureProvider for status
      ├── followNotifierProvider          # StateNotifier for actions
      └── FollowNotifier                  # State management

screens/
  └── people_to_follow_screen.dart
      ├── PeopleToFollowScreen            # Main screen
      └── _PersonCard                     # Individual person widget
```

---

## UI Flow

```
PeopleToFollowScreen
├── Scaffold with AppBar
├── Loading State
│   └── CircularProgressIndicator
├── Error State
│   ├── Error icon
│   ├── Error message
│   └── Retry button
├── Empty State
│   ├── Person-off icon
│   └── "No more people to follow" message
└── Data State
    └── ListView
        └── _PersonCard (repeating)
            ├── Avatar (placeholder icon)
            ├── Username (bold)
            ├── Full name (optional)
            ├── Bio (optional, 1 line)
            ├── Followers count
            └── Follow/Following button
```

---

## Testing

### Manual Testing

1. **Open People to Follow screen**
   - Should show loading spinner first
   - Then list of people or empty state

2. **Tap Follow button**
   - Button shows loading spinner
   - After ~1 sec: Changes to "Following" (gray background)
   - SnackBar shows confirmation

3. **Tap Following button**
   - Changes back to "Follow" (blue background)
   - SnackBar shows "Unfollowed"

4. **Verify counts**
   - Go to a followed user's profile
   - Check followers_count increased
   - Check your profile's following_count increased

### Database Testing

```sql
-- Check your following list
SELECT profiles.username, profiles.full_name
FROM follows
JOIN profiles ON follows.following_id = profiles.id
WHERE follows.follower_id = auth.uid();

-- Check who follows you
SELECT profiles.username, profiles.full_name
FROM follows
JOIN profiles ON follows.follower_id = profiles.id
WHERE follows.following_id = auth.uid();

-- Check your counts
SELECT username, followers_count, following_count FROM profiles WHERE id = auth.uid();
```

---

## Common Issues & Fixes

### Issue: "Function does not exist"
**Fix:** Create the 4 functions (increment/decrement followers/following) in Supabase SQL Editor

### Issue: "Follower count doesn't update"
**Fix:** Verify functions exist and are named exactly: `increment_followers`, `decrement_followers`, `increment_following`, `decrement_following`

### Issue: "Can't follow users"
**Fix:** Check RLS policies are enabled and correct. Test with SQL query first.

### Issue: "Shows everyone including already followed"
**Fix:** Ensure `follows` table exists and has data. The service queries it to filter out.

### Issue: "Error on follow button"
**Fix:** Check browser console/app logs. Likely RLS policy issue or missing function.

---

## Files Provided

| File | Status | Purpose |
|------|--------|---------|
| `lib/services/people_to_follow_service.dart` | ✅ Complete | Supabase queries + follow logic |
| `lib/providers/people_to_follow_provider.dart` | ✅ Complete | Riverpod state management |
| `lib/screens/people_to_follow_screen.dart` | ✅ Complete | Full UI with all states |
| `PEOPLE_TO_FOLLOW_SETUP.md` | ✅ Complete | Detailed setup guide |

---

## Production Checklist

- [ ] All SQL functions created
- [ ] All indexes created
- [ ] RLS policies enabled and correct
- [ ] `follows` table exists with constraints
- [ ] Tested manual follow/unfollow
- [ ] Tested on actual Supabase project
- [ ] Error handling works
- [ ] Loading states visible
- [ ] Empty state tested
- [ ] Counts update properly
- [ ] No console errors

---

## Next Steps

1. **Run SQL commands** above in Supabase console
2. **Hot reload** the Flutter app
3. **Navigate to PeopleToFollowScreen**
4. **Test follow/unfollow**
5. **Verify database updates**

**Ready to go!** ✅
