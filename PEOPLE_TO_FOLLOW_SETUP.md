# People to Follow Feature - Database Setup

## Required Tables

Your Supabase must have these tables:

### profiles table
```sql
CREATE TABLE profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  username text UNIQUE NOT NULL,
  full_name text,
  bio text,
  avatar_url text,
  followers_count integer DEFAULT 0,
  following_count integer DEFAULT 0,
  onboarding_completed boolean DEFAULT false,
  created_at timestamp DEFAULT now()
);
```

### follows table
```sql
CREATE TABLE follows (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  follower_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  following_id uuid NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
  created_at timestamp DEFAULT now(),
  
  -- Prevent duplicate follows
  UNIQUE(follower_id, following_id),
  
  -- Prevent self-follows
  CONSTRAINT no_self_follow CHECK (follower_id != following_id)
);
```

---

## Required SQL Functions

These functions are called by `PeopleToFollowService` to update counts:

### 1. Increment followers count
```sql
CREATE OR REPLACE FUNCTION increment_followers(target_id uuid)
RETURNS void AS $$
BEGIN
  UPDATE profiles
  SET followers_count = followers_count + 1
  WHERE id = target_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
```

### 2. Decrement followers count
```sql
CREATE OR REPLACE FUNCTION decrement_followers(target_id uuid)
RETURNS void AS $$
BEGIN
  UPDATE profiles
  SET followers_count = GREATEST(followers_count - 1, 0)
  WHERE id = target_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
```

### 3. Increment following count
```sql
CREATE OR REPLACE FUNCTION increment_following(target_id uuid)
RETURNS void AS $$
BEGIN
  UPDATE profiles
  SET following_count = following_count + 1
  WHERE id = target_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
```

### 4. Decrement following count
```sql
CREATE OR REPLACE FUNCTION decrement_following(target_id uuid)
RETURNS void AS $$
BEGIN
  UPDATE profiles
  SET following_count = GREATEST(following_count - 1, 0)
  WHERE id = target_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
```

---

## Required Indexes

For optimal query performance:

```sql
-- Index for profile lookups
CREATE INDEX idx_profiles_onboarding_completed 
ON profiles(onboarding_completed)
WHERE onboarding_completed = true;

-- Indexes for follows table
CREATE INDEX idx_follows_follower_id 
ON follows(follower_id);

CREATE INDEX idx_follows_following_id 
ON follows(following_id);

-- Composite index for follow checks
CREATE INDEX idx_follows_both 
ON follows(follower_id, following_id);
```

---

## Row-Level Security (RLS) Policies

### profiles table
```sql
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

-- Allow authenticated users to read completed profiles
CREATE POLICY "auth_users_read_completed_profiles"
ON profiles FOR SELECT
TO authenticated
USING (onboarding_completed = true);

-- Allow users to read their own profile
CREATE POLICY "users_read_own_profile"
ON profiles FOR SELECT
USING (auth.uid() = id);

-- Allow users to update their own profile
CREATE POLICY "users_update_own_profile"
ON profiles FOR UPDATE
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);
```

### follows table
```sql
ALTER TABLE follows ENABLE ROW LEVEL SECURITY;

-- Allow authenticated users to read all follow relationships
CREATE POLICY "auth_users_read_follows"
ON follows FOR SELECT
TO authenticated
USING (true);

-- Allow users to insert their own follows
CREATE POLICY "users_insert_own_follows"
ON follows FOR INSERT
WITH CHECK (auth.uid() = follower_id);

-- Allow users to delete their own follows
CREATE POLICY "users_delete_own_follows"
ON follows FOR DELETE
USING (auth.uid() = follower_id);
```

---

## How It Works

### Fetch People to Follow Flow
1. **Check session** - Verify user is logged in
2. **Get following list** - Query `follows` table for users current user already follows
3. **Fetch profiles** - Query `profiles` where:
   - `onboarding_completed = true` (only completed profiles)
   - `id != current_user_id` (exclude self)
   - `id NOT IN (following_ids)` (exclude already followed)
4. **Return results** - Sorted by creation date, limited to 50

### Follow User Flow
1. **Check session** - Verify user is logged in
2. **Check duplicate** - Verify not already following
3. **Insert follow** - Add row to `follows` table
4. **Update counts** - Call `increment_followers()` and `increment_following()`

### Unfollow User Flow
1. **Check session** - Verify user is logged in
2. **Delete follow** - Remove row from `follows` table
3. **Update counts** - Call `decrement_followers()` and `decrement_following()`

---

## Testing the Setup

### Test Queries (Run in Supabase SQL Editor)

**1. Check profiles exist**
```sql
SELECT id, username, onboarding_completed, followers_count
FROM profiles
WHERE onboarding_completed = true
LIMIT 5;
```

**2. Check follows table structure**
```sql
SELECT * FROM follows LIMIT 1;
```

**3. Test follow/unfollow counts**
```sql
-- Check current user's following count
SELECT following_count FROM profiles WHERE id = auth.uid();

-- Check a target user's follower count
SELECT followers_count FROM profiles WHERE id = '<target-user-id>';
```

**4. Test the people to follow query**
```sql
-- This mimics the service's fetchPeopleToFollow() query
WITH following AS (
  SELECT following_id
  FROM follows
  WHERE follower_id = auth.uid()
)
SELECT 
  id, username, full_name, bio, followers_count, onboarding_completed
FROM profiles
WHERE onboarding_completed = true
  AND id != auth.uid()
  AND id NOT IN (SELECT following_id FROM following)
ORDER BY created_at DESC
LIMIT 50;
```

---

## Troubleshooting

### "Function does not exist"
- Ensure all 4 functions (increment/decrement followers/following) are created
- Check function names match exactly in the service code

### "Not allowed to insert/update"
- Verify RLS policies are set correctly
- Check `auth.uid()` is returning correct user ID
- Ensure user is authenticated before calling

### "No people to follow"
- Verify profiles exist with `onboarding_completed = true`
- Check follows table isn't empty (no existing follows)
- Verify current user is excluded correctly

### "Follow button doesn't work"
- Check browser console for error messages
- Verify Supabase project has RLS policies enabled
- Check network tab to see actual error from server

---

## Usage in Flutter

### Basic Setup

```dart
// In your widget
import 'screens/people_to_follow_screen.dart';

// Navigate to screen
Navigator.of(context).push(
  MaterialPageRoute(
    builder: (context) => const PeopleToFollowScreen(),
  ),
);
```

### Manual Service Usage

```dart
import 'services/people_to_follow_service.dart';

final service = PeopleToFollowService();

// Fetch people
try {
  final people = await service.fetchPeopleToFollow();
  print('Found ${people.length} people to follow');
} catch (e) {
  print('Error: $e');
}

// Follow user
try {
  await service.followUser('user-id-here');
  print('Followed!');
} catch (e) {
  print('Error: $e');
}

// Check if following
final isFollowing = await service.isFollowing('user-id-here');
print('Is following: $isFollowing');
```

### With Riverpod

```dart
// In your widget with ConsumerWidget
class MyScreen extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch the provider
    final peopleAsync = ref.watch(peopleToFollowProvider);
    
    return peopleAsync.when(
      loading: () => const CircularProgressIndicator(),
      error: (e, st) => Text('Error: $e'),
      data: (people) => ListView(
        children: people.map((p) => Text(p['username'])).toList(),
      ),
    );
  }
}
```

---

## Security Notes

### RLS Protections
- ✅ Users can only follow other people (verified by RLS)
- ✅ Users can only delete their own follows
- ✅ Users can only see completed profiles
- ✅ Self-follows are prevented by database constraint

### App-Level Safeguards
- ✅ Session gate before all queries
- ✅ Duplicate follow check
- ✅ User ID validation
- ✅ Proper error handling

### Best Practices
- Always gate on `currentSession` before queries
- Use RLS policies + app-level checks (defense in depth)
- Validate user input
- Handle errors gracefully

---

## Files Provided

| File | Purpose |
|------|---------|
| `lib/services/people_to_follow_service.dart` | Service layer (Supabase queries) |
| `lib/providers/people_to_follow_provider.dart` | Riverpod providers for state management |
| `lib/screens/people_to_follow_screen.dart` | UI screen with list and follow buttons |

All files are production-ready with:
- ✅ Session gating
- ✅ Error handling
- ✅ Loading states
- ✅ Empty states
- ✅ Follow/unfollow logic
- ✅ Real-time UI updates
