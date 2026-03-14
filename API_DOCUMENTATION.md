# India Gram - API Documentation

Complete reference for the Supabase backend integration.

## Table of Contents

1. [Service Layer Overview](#service-layer-overview)
2. [Authentication Service](#authentication-service)
3. [Feed Service](#feed-service)
4. [Post Service](#post-service)
5. [Profile Service](#profile-service)
6. [Comment Service](#comment-service)
7. [Database Functions](#database-functions)
8. [Error Handling](#error-handling)

---

## Service Layer Overview

All services are located in `lib/services/` and follow a consistent pattern:

```dart
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

class ServiceName {
  final SupabaseClient _supabase = SupabaseConfig.client;
  
  // Service methods...
}
```

### Usage Example

```dart
// Initialize service
final feedService = FeedService();

// Call methods
try {
  final posts = await feedService.getReelFeed(limit: 20);
  // Handle success
} catch (e) {
  // Handle error
  print('Error: $e');
}
```

---

## Authentication Service

**File:** `lib/services/auth_service.dart`

### Methods

#### `signInWithPhone(String phoneNumber)`
Sends OTP to phone number for authentication.

```dart
final authService = AuthService();
await authService.signInWithPhone('+1234567890');
```

#### `verifyPhoneOTP({required String phone, required String token})`
Verifies OTP code and authenticates user.

```dart
final response = await authService.verifyPhoneOTP(
  phone: '+1234567890',
  token: '123456',
);
```

#### `signUpWithEmail({required String email, required String password, required String username, String? fullName})`
Creates new user account with email/password.

```dart
final response = await authService.signUpWithEmail(
  email: 'user@example.com',
  password: 'securePassword123',
  username: 'johndoe',
  fullName: 'John Doe',
);
```

#### `signInWithEmail({required String email, required String password})`
Authenticates user with email/password.

```dart
final response = await authService.signInWithEmail(
  email: 'user@example.com',
  password: 'securePassword123',
);
```

#### `signOut()`
Signs out current user.

```dart
await authService.signOut();
```

#### `getCurrentUser()`
Returns currently authenticated user or null.

```dart
final user = authService.getCurrentUser();
```

#### `isAuthenticated()`
Checks if user is currently signed in.

```dart
if (authService.isAuthenticated()) {
  // User is signed in
}
```

#### `authStateChanges`
Stream of authentication state changes.

```dart
authService.authStateChanges.listen((AuthState state) {
  // Handle auth state change
});
```

---

## Feed Service

**File:** `lib/services/feed_service.dart`

### Methods

#### `getReelFeed({int limit = 20, int offset = 0})`
Fetches video posts using smart feed algorithm.

**Algorithm Priority:**
1. Posts from followed users (1000 points)
2. Recent posts (500-100 points based on age)
3. Engagement score (likes × 2 + comments × 3 + views × 0.1)
4. Random diversity factor (0-50 points)

```dart
final feedService = FeedService();
final posts = await feedService.getReelFeed(limit: 20, offset: 0);
```

#### `getTrendingPosts({int limit = 20, int offset = 0, Duration timeRange})`
Fetches trending posts sorted by engagement.

```dart
final trendingPosts = await feedService.getTrendingPosts(
  limit: 20,
  timeRange: Duration(days: 7),
);
```

#### `getPostById(String postId)`
Fetches single post with profile information.

```dart
final post = await feedService.getPostById('post-uuid');
```

#### `incrementViewCount(String postId)`
Atomically increments view count (fails silently).

```dart
await feedService.incrementViewCount('post-uuid');
```

#### `searchByHashtag({required String hashtag, int limit = 20, int offset = 0})`
Searches posts containing specific hashtag.

```dart
final posts = await feedService.searchByHashtag(
  hashtag: 'india',
  limit: 20,
);
```

---

## Post Service

**File:** `lib/services/post_service.dart`

### Methods

#### `createPost({required String caption, required PostType type, File? mediaFile, File? thumbnailFile, List<String> hashtags, String audioName, double aspectRatio})`
Creates new post with media upload.

```dart
final postService = PostService();
final post = await postService.createPost(
  caption: 'Check out this amazing view!',
  type: PostType.video,
  mediaFile: File('/path/to/video.mp4'),
  thumbnailFile: File('/path/to/thumbnail.jpg'),
  hashtags: ['travel', 'india', 'nature'],
  audioName: 'Original Audio',
  aspectRatio: 9 / 16,
);
```

#### `deletePost(String postId)`
Deletes post and associated media.

```dart
await postService.deletePost('post-uuid');
```

#### `likePost(String postId)`
Likes a post (increments counter via trigger).

```dart
await postService.likePost('post-uuid');
```

#### `unlikePost(String postId)`
Unlikes a post (decrements counter via trigger).

```dart
await postService.unlikePost('post-uuid');
```

#### `updatePost({required String postId, String? caption, List<String>? hashtags})`
Updates post caption and hashtags.

```dart
await postService.updatePost(
  postId: 'post-uuid',
  caption: 'Updated caption',
  hashtags: ['new', 'tags'],
);
```

---

## Profile Service

**File:** `lib/services/profile_service.dart`

### Methods

#### `getProfile(String userId)`
Fetches user profile by ID.

```dart
final profileService = ProfileService();
final profile = await profileService.getProfile('user-uuid');
```

#### `getCurrentUserProfile()`
Fetches authenticated user's profile.

```dart
final myProfile = await profileService.getCurrentUserProfile();
```

#### `updateProfile({String? username, String? fullName, String? bio, String? language})`
Updates current user's profile.

```dart
await profileService.updateProfile(
  username: 'newusername',
  fullName: 'New Name',
  bio: 'Updated bio',
  language: 'en',
);
```

#### `uploadProfilePhoto(File photoFile)`
Uploads new profile photo.

```dart
final photoUrl = await profileService.uploadProfilePhoto(
  File('/path/to/photo.jpg'),
);
```

#### `followUser(String userId)`
Follows a user (increments counters via trigger).

```dart
await profileService.followUser('user-uuid');
```

#### `unfollowUser(String userId)`
Unfollows a user (decrements counters via trigger).

```dart
await profileService.unfollowUser('user-uuid');
```

#### `getFollowers({required String userId, int limit = 50, int offset = 0})`
Fetches list of followers.

```dart
final followers = await profileService.getFollowers(
  userId: 'user-uuid',
  limit: 50,
);
```

#### `getFollowing({required String userId, int limit = 50, int offset = 0})`
Fetches list of following.

```dart
final following = await profileService.getFollowing(
  userId: 'user-uuid',
  limit: 50,
);
```

#### `searchUsers({required String query, int limit = 20})`
Searches users by username.

```dart
final users = await profileService.searchUsers(
  query: 'john',
  limit: 20,
);
```

#### `isFollowing(String userId)`
Checks if current user follows another user.

```dart
final following = await profileService.isFollowing('user-uuid');
```

---

## Comment Service

**File:** `lib/services/comment_service.dart`

### Methods

#### `getPostComments({required String postId, int limit = 50, int offset = 0})`
Fetches comments for a post.

```dart
final commentService = CommentService();
final comments = await commentService.getPostComments(
  postId: 'post-uuid',
  limit: 50,
);
```

#### `createComment({required String postId, required String text, String? replyToId})`
Creates new comment or reply.

```dart
final comment = await commentService.createComment(
  postId: 'post-uuid',
  text: 'Great post!',
  replyToId: null, // or 'comment-uuid' for replies
);
```

#### `deleteComment(String commentId)`
Deletes a comment.

```dart
await commentService.deleteComment('comment-uuid');
```

#### `likeComment(String commentId)`
Likes a comment.

```dart
await commentService.likeComment('comment-uuid');
```

#### `unlikeComment(String commentId)`
Unlikes a comment.

```dart
await commentService.unlikeComment('comment-uuid');
```

#### `getCommentReplies({required String commentId, int limit = 20})`
Fetches replies to a comment.

```dart
final replies = await commentService.getCommentReplies(
  commentId: 'comment-uuid',
  limit: 20,
);
```

#### `updateComment({required String commentId, required String newText})`
Updates comment text.

```dart
await commentService.updateComment(
  commentId: 'comment-uuid',
  newText: 'Updated comment text',
);
```

---

## Database Functions

These PostgreSQL functions are called by the services via `supabase.rpc()`.

### `get_reel_feed(p_user_id, p_limit, p_offset)`
Smart feed algorithm for video posts.

**Returns:** List of posts with user information and engagement flags.

### `get_trending_posts(p_user_id, p_limit, p_offset, p_time_range)`
Trending posts sorted by engagement score.

**Returns:** List of posts with engagement metrics.

### `get_post_with_profile(p_post_id, p_user_id)`
Single post with complete profile information.

**Returns:** Post object with user data.

### `get_user_posts(p_profile_id, p_viewer_id, p_limit, p_offset)`
All posts by a specific user.

**Returns:** List of user's posts.

### `increment_view_count(p_post_id)`
Atomically increments post view count.

**Returns:** void

### `get_post_comments(p_post_id, p_viewer_id, p_limit, p_offset)`
Comments for a post with user information.

**Returns:** List of comments with user data.

### `search_posts_by_hashtag(p_hashtag, p_user_id, p_limit, p_offset)`
Posts containing specific hashtag.

**Returns:** List of matching posts.

---

## Error Handling

All service methods throw exceptions on error. Always wrap calls in try-catch:

```dart
try {
  final posts = await feedService.getReelFeed();
  // Handle success
} catch (e) {
  // Handle error
  if (e.toString().contains('not authenticated')) {
    // Redirect to login
  } else {
    // Show error message
    print('Error: $e');
  }
}
```

### Common Errors

- **"User not authenticated"** - User must be signed in
- **"Failed to fetch..."** - Network or database error
- **"Failed to upload..."** - Storage error
- **"RLS policy violation"** - Permission denied

---

## Best Practices

1. **Always check authentication** before calling protected methods
2. **Handle errors gracefully** with user-friendly messages
3. **Use pagination** for large lists (limit + offset)
4. **Cache data** when appropriate to reduce API calls
5. **Optimize images/videos** before upload to reduce storage costs
6. **Validate input** on client side before sending to server
7. **Use transactions** for operations that must succeed together
8. **Monitor performance** and optimize slow queries

---

## Rate Limiting

Supabase has built-in rate limiting:
- **Anonymous requests:** 100 requests per hour
- **Authenticated requests:** 1000 requests per hour

For production, consider implementing client-side caching and request throttling.

---

## Security Notes

1. **Never expose service role key** - Only use anon key in client
2. **RLS policies protect data** - All tables have Row Level Security
3. **Validate on server** - Don't rely solely on client validation
4. **Use HTTPS** - All Supabase connections are encrypted
5. **Rotate keys regularly** - Update anon key periodically

---

## Support

For issues or questions:
1. Check [SUPABASE_SETUP.md](./SUPABASE_SETUP.md) for setup help
2. Review [Supabase Documentation](https://supabase.com/docs)
3. Check database logs in Supabase dashboard
4. Review Flutter logs: `flutter logs`
