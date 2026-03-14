# Follow / Unfollow System - Complete Implementation

## 1️⃣ DATABASE DESIGN (Supabase SQL)

### Create Follows Table

Run this in your Supabase SQL Editor:

```sql
-- Create follows table
CREATE TABLE IF NOT EXISTS follows (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  follower_id UUID NOT NULL,
  following_id UUID NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  
  -- Foreign keys to profiles (which references auth.users)
  CONSTRAINT fk_follower FOREIGN KEY (follower_id) REFERENCES profiles(id) ON DELETE CASCADE,
  CONSTRAINT fk_following FOREIGN KEY (following_id) REFERENCES profiles(id) ON DELETE CASCADE,
  
  -- No self-follow
  CONSTRAINT no_self_follow CHECK (follower_id != following_id),
  
  -- No duplicate follows
  CONSTRAINT unique_follow UNIQUE(follower_id, following_id)
);

-- Create indexes for fast lookups
CREATE INDEX idx_follows_follower_id ON follows(follower_id);
CREATE INDEX idx_follows_following_id ON follows(following_id);
CREATE INDEX idx_follows_composite ON follows(follower_id, following_id);
```

### Update profiles table to add counts

```sql
-- Add follower/following counts to profiles (optional but recommended for performance)
ALTER TABLE profiles 
ADD COLUMN IF NOT EXISTS followers_count INT DEFAULT 0,
ADD COLUMN IF NOT EXISTS following_count INT DEFAULT 0;

-- Create trigger to update counts automatically
CREATE OR REPLACE FUNCTION update_follower_counts()
RETURNS TRIGGER AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    -- Increment counts when follow is created
    UPDATE profiles SET followers_count = followers_count + 1 WHERE id = NEW.following_id;
    UPDATE profiles SET following_count = following_count + 1 WHERE id = NEW.follower_id;
  ELSIF TG_OP = 'DELETE' THEN
    -- Decrement counts when follow is deleted
    UPDATE profiles SET followers_count = followers_count - 1 WHERE id = OLD.following_id;
    UPDATE profiles SET following_count = following_count - 1 WHERE id = OLD.follower_id;
  END IF;
  RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Create trigger
DROP TRIGGER IF EXISTS trigger_update_follower_counts ON follows;
CREATE TRIGGER trigger_update_follower_counts
AFTER INSERT OR DELETE ON follows
FOR EACH ROW
EXECUTE FUNCTION update_follower_counts();
```

---

## 2️⃣ ROW LEVEL SECURITY (RLS)

Enable RLS on follows table:

```sql
-- Enable RLS
ALTER TABLE follows ENABLE ROW LEVEL SECURITY;

-- Policy 1: Users can insert (follow) anyone except themselves
CREATE POLICY "Users can insert follows"
ON follows FOR INSERT
WITH CHECK (auth.uid() = follower_id);

-- Policy 2: Users can delete their own follows (unfollow)
CREATE POLICY "Users can delete their own follows"
ON follows FOR DELETE
USING (auth.uid() = follower_id);

-- Policy 3: Users can read follows relevant to them
CREATE POLICY "Users can read follows"
ON follows FOR SELECT
USING (
  auth.uid() = follower_id 
  OR auth.uid() = following_id
);

-- Policy 4: Allow public read of follows (optional - for feed)
-- Uncomment if you want anyone to see follow relationships
-- CREATE POLICY "Public can read follows"
-- ON follows FOR SELECT
-- USING (true);
```

---

## 3️⃣ BEST PRACTICES

### ✅ DO THIS

1. **Use Unique constraint** - prevents duplicate follows
2. **Check constraint** - prevents self-follow
3. **Indexes on both IDs** - fast lookups
4. **Triggers for counts** - automatic count updates
5. **RLS enabled** - security
6. **Cascade delete** - clean up when user deleted

### ❌ DON'T DO THIS

- ❌ Don't allow duplicate follows (use UNIQUE constraint)
- ❌ Don't allow self-follow (use CHECK constraint)
- ❌ Don't manually update counts (use triggers)
- ❌ Don't query without RLS (always use auth context)
- ❌ Don't use COUNT(*) for counts (store in denormalized columns)

---

## 4️⃣ EXAMPLE QUERIES

### Check if user follows another

```dart
final isFollowing = await supabase
  .from('follows')
  .select()
  .eq('follower_id', currentUserId)
  .eq('following_id', targetUserId)
  .maybeSingle();

return isFollowing != null; // true if following
```

### Get followers of a user

```dart
final followers = await supabase
  .from('follows')
  .select('follower_id, profiles!follower_id(id, username, profile_photo_url)')
  .eq('following_id', userId);
```

### Get users that someone is following

```dart
final following = await supabase
  .from('follows')
  .select('following_id, profiles!following_id(id, username, profile_photo_url)')
  .eq('follower_id', userId);
```

### Get follower/following counts

```dart
final profile = await supabase
  .from('profiles')
  .select('followers_count, following_count')
  .eq('id', userId)
  .single();
```

---

## 5️⃣ PERFORMANCE TIPS

### Use Counts Instead of COUNT(*)
```dart
// ✗ SLOW - queries all rows
final count = (await supabase
  .from('follows')
  .select('follower_id', const FetchOptions(count: CountOption.exact))
  .eq('following_id', userId)).length;

// ✓ FAST - uses stored count
final profile = await supabase
  .from('profiles')
  .select('followers_count')
  .eq('id', userId)
  .single();
return profile['followers_count'];
```

### Use Indexes
- follower_id: for "who follows me?"
- following_id: for "who do I follow?"
- Composite (follower_id, following_id): for "do I follow X?"

### Cache Follow Status
```dart
// Don't re-query on every render
// Use Riverpod provider to cache
final isFollowingProvider = StateProvider<bool>((ref) => false);
// Update once, use multiple times
```

### Batch Operations
```dart
// Instead of multiple follow/unfollow requests,
// batch them if possible
List<String> userIds = [...];
for (String id in userIds) {
  await followUser(id); // Consider batching
}
```

---

## 6️⃣ EDGE CASES

### Self-Follow
- ✅ PREVENTED by CHECK constraint
- Error message: "violates check constraint no_self_follow"

### Duplicate Follow
- ✅ PREVENTED by UNIQUE constraint
- Error message: "violates unique constraint unique_follow"

### Follow Deleted User
- ✅ HANDLED by CASCADE DELETE
- Following relationship automatically removed

### Network Failure
- ✓ Retry with exponential backoff
- ✓ Show error snackbar
- ✓ Don't update UI until confirmed

### Rate Limiting
- Consider adding check for rapid follow/unfollow
- Add cooldown if needed

---

## 7️⃣ TESTING

### Test Cases

```dart
// Test 1: Can follow someone
await followService.followUser(userId);
assert(await followService.isFollowing(userId) == true);

// Test 2: Can't follow twice
await followService.followUser(userId);
try {
  await followService.followUser(userId);
  assert(false, "Should fail");
} catch (e) {
  assert(e.toString().contains("unique"));
}

// Test 3: Can't follow self
try {
  await followService.followUser(currentUserId);
  assert(false, "Should fail");
} catch (e) {
  assert(e.toString().contains("no_self_follow"));
}

// Test 4: Can unfollow
await followService.unfollowUser(userId);
assert(await followService.isFollowing(userId) == false);

// Test 5: Counts update correctly
initial = await getFollowerCount(userId);
await followService.followUser(userId);
final after = await getFollowerCount(userId);
assert(after == initial + 1);
```
