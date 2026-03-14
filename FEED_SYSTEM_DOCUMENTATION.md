# Feed System Documentation

## Overview

A production-ready 3-state feed system that handles:
- Empty feeds for new users
- Loading states
- Smart feed with posts from followed users + own posts
- Infinite scroll with lazy loading

---

## Why Empty Feed is Expected (New Users)

### Scenario: New User Logs In

```
User A creates account (Day 1)
↓
Profile row created ✓
↓
User A's posts = EMPTY (they haven't created any)
↓
User A's follows = EMPTY (they don't follow anyone)
↓
Feed = EMPTY (no posts to show from nobody)
↓
App shows EmptyFeedState ✓
↓
User navigates to Discover → Follows User B, User C
↓
User B and C have posts → Feed now shows posts ✓
```

### This is Normal!

- **Instagram**: New users also see empty feed initially
- **TikTok**: New users must follow creators first
- **YouTube**: New users see "Subscribe to channels for personalized feed"

Your app is correct!

---

## 3-State Feed System

### State 1: LOADING
```
Loading indicator shown while fetching posts from Supabase
Duration: Usually < 1 second
```

### State 2: EMPTY (New User / No Follows)
```
Custom UI shown:
- Welcome message
- "Explore Users" button → Goes to Discover tab
- "Create Post" button → Goes to Create tab
- Helpful tip about following accounts
```

### State 3: NORMAL (Feed Has Posts)
```
PageView with vertical scrolling
Each page = one reel/post
Pull to refresh at top
Infinite scroll at bottom (loads more when near end)
```

---

## Supabase Queries

### Option 1: Direct SQL (if using RPC function - RECOMMENDED)

**Create this function in Supabase SQL Editor:**

```sql
CREATE OR REPLACE FUNCTION get_user_feed(
  p_user_id UUID,
  p_limit INT DEFAULT 20,
  p_offset INT DEFAULT 0
)
RETURNS TABLE (
  id UUID,
  user_id UUID,
  caption TEXT,
  video_url TEXT,
  thumbnail_url TEXT,
  likes_count INT,
  comments_count INT,
  created_at TIMESTAMP,
  profile_username VARCHAR,
  profile_photo_url TEXT
) AS $$
BEGIN
  RETURN QUERY
  SELECT 
    p.id,
    p.user_id,
    p.caption,
    p.video_url,
    p.thumbnail_url,
    p.likes_count,
    p.comments_count,
    p.created_at,
    pr.username,
    pr.profile_photo_url
  FROM posts p
  JOIN profiles pr ON p.user_id = pr.id
  WHERE 
    -- Own posts OR posts from followed users
    p.user_id = p_user_id
    OR
    p.user_id IN (
      SELECT following_id 
      FROM follows 
      WHERE follower_id = p_user_id
    )
  ORDER BY p.created_at DESC
  LIMIT p_limit
  OFFSET p_offset;
END;
$$ LANGUAGE plpgsql;
```

**Call from Flutter:**

```dart
final response = await supabase.rpc(
  'get_user_feed',
  params: {
    'p_user_id': userId,
    'p_limit': 20,
    'p_offset': 0,
  },
);
```

### Option 2: Direct Query (if function doesn't exist)

```dart
// Get posts from followed users + own posts
final response = await supabase
  .from('posts')
  .select('''
    id,
    user_id,
    caption,
    video_url,
    thumbnail_url,
    likes_count,
    comments_count,
    created_at,
    profiles:user_id(id, username, profile_photo_url)
  ''')
  .or('user_id.eq.$userId,user_id.in.($followingIds)')
  .order('created_at', ascending: false)
  .limit(20)
  .offset(0);
```

### Option 3: Manual Follow Check (Simple Approach)

```dart
// Get all users this user follows
final following = await supabase
  .from('follows')
  .select('following_id')
  .eq('follower_id', userId);

List<String> followingIds = (following as List)
  .map((f) => f['following_id'] as String)
  .toList();

// Add own ID to include own posts
followingIds.add(userId);

// Get posts from those users
final posts = await supabase
  .from('posts')
  .select('...')
  .in_('user_id', followingIds)
  .order('created_at', ascending: false)
  .limit(20);
```

---

## Database Tables Structure

### profiles
```
id (UUID)
username (VARCHAR)
full_name (VARCHAR)
bio (TEXT)
profile_photo_url (TEXT)
followers_count (INT)
following_count (INT)
created_at (TIMESTAMP)
```

### posts
```
id (UUID)
user_id (UUID) -- Foreign key to profiles
caption (TEXT)
video_url (TEXT)
thumbnail_url (TEXT)
likes_count (INT)
comments_count (INT)
created_at (TIMESTAMP)
```

### follows
```
id (UUID)
follower_id (UUID) -- User doing the following
following_id (UUID) -- User being followed
created_at (TIMESTAMP)
```

---

## Best Practices to Prevent Login Redirect

### ✅ DO THIS

1. **Save Session Locally**
   ```dart
   // Supabase SDK automatically persists session
   final session = supabase.auth.currentSession;
   // Session survives app restart
   ```

2. **Load Profile on App Start**
   ```dart
   @override
   void initState() {
     // In AuthGate or MainScreen
     ref.read(profileProvider.notifier).loadProfile();
     ref.read(feedProvider.notifier).loadFeed();
   }
   ```

3. **Only Show Login on Session Null**
   ```dart
   if (session != null) {
     return HomeScreen(); // User is authenticated
   } else {
     return LoginScreen(); // No session = no auth
   }
   ```

4. **Handle Logout Properly**
   ```dart
   // Sign out from Supabase
   await supabase.auth.signOut();
   
   // Clear local state
   ref.read(profileProvider.notifier).clear();
   ref.read(feedProvider.notifier).clear();
   
   // AuthGate automatically shows LoginScreen
   ```

### ❌ DON'T DO THIS

- ❌ Don't fetch profile on every build
- ❌ Don't store auth state in shared preferences (Supabase does it)
- ❌ Don't manually redirect to login in screens (use AuthGate)
- ❌ Don't clear feed on every profile check

---

## Implementation in Your App

### Step 1: Use the new HomeScreen

Replace in `lib/screens/home/home_screen.dart`:

```dart
// Import the new provider
import '../../providers/feed_provider.dart';
import '../../widgets/feed/empty_feed_state.dart';

// Use the 3-state logic
final feedState = ref.watch(feedProvider);

if (feedState.isLoading) {
  return const Scaffold(body: Center(child: CircularProgressIndicator()));
}

if (feedState.isEmpty) {
  return Scaffold(
    body: EmptyFeedState(
      onExplorePressed: () => _navigateToExplore(),
      onCreatePressed: () => _navigateToCreate(),
    ),
  );
}

// Show normal feed...
```

### Step 2: Create Supabase Function

1. Go to Supabase Dashboard
2. SQL Editor → New Query
3. Paste the `get_user_feed` function above
4. Run

### Step 3: Load Feed on App Start

In `AuthGate`:

```dart
Future<void> _loadAppData() async {
  // Load profile
  await ref.read(profileProvider.notifier).loadProfile();
  
  // Load feed
  await ref.read(feedProvider.notifier).loadFeed();
}

@override
void initState() {
  super.initState();
  if (_hasSession) {
    _loadAppData();
  }
}
```

### Step 4: Handle Empty State

In `home_screen.dart`:

```dart
if (feedState.isEmpty) {
  return Scaffold(
    body: EmptyFeedState(
      onExplorePressed: () => ref.read(navigationIndexProvider.notifier).state = 1,
      onCreatePressed: () => ref.read(navigationIndexProvider.notifier).state = 2,
    ),
  );
}
```

---

## Why This Works

1. **User Creates Account**
   - Profile row created with auto-generated username
   - No follows yet
   - No posts

2. **User Opens App**
   - AuthGate loads profile ✓
   - AuthGate loads feed ✓
   - Feed is empty → EmptyFeedState shown ✓

3. **User Follows Someone**
   - Navigates to Discover tab
   - Follows users
   - Feed automatically shows their posts

4. **User Creates Post**
   - Post added to database
   - Post added to feed
   - Feed is no longer empty

5. **User Logs Out & Logs Back In**
   - Session persists (Supabase)
   - Profile reloads
   - Feed reloads
   - No redirect to login ✓

---

## Performance Tips

### Use RPC Function (Faster)
- Single database query
- Efficient JOIN
- Best for production

### Pagination Required
```dart
// Load 20 posts at a time
limit: 20,
offset: 0, 1*20, 2*20, etc.

// Load more when user scrolls to position 18/20
if (index == posts.length - 2) {
  ref.read(feedProvider.notifier).loadMore();
}
```

### Cache Profile
- Load once on app start
- Reuse in all screens
- Refresh on demand (pull to refresh)

### Don't Reload on Every Navigation
```dart
// ✗ Bad
if (mounted) {
  ref.read(feedProvider.notifier).loadFeed(); // Every time user returns
}

// ✓ Good
@override
void initState() {
  super.initState();
  ref.read(feedProvider.notifier).loadFeed(); // Once on init
}
```

---

## Summary

| Aspect | Solution |
|--------|----------|
| **Empty Feed** | EmptyFeedState widget with CTA buttons |
| **Loading** | CircularProgressIndicator |
| **Feed Query** | RPC function or manual follow check |
| **Pagination** | Offset-based with 20 posts per page |
| **Session Persistence** | Supabase handles it automatically |
| **Profile Load** | AuthGate on app start |
| **No Login Redirect** | Session check in AuthGate only |
| **Logout** | Clear session + clear providers |

Your app is production-ready! 🚀
