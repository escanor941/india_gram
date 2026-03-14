# India Gram - Database Schema Reference

Complete reference for the PostgreSQL database schema.

## Table of Contents

1. [Schema Overview](#schema-overview)
2. [Tables](#tables)
3. [Enums](#enums)
4. [Indexes](#indexes)
5. [Triggers](#triggers)
6. [Functions](#functions)
7. [Row Level Security](#row-level-security)
8. [Storage Buckets](#storage-buckets)

---

## Schema Overview

The database consists of 6 main tables with relationships:

```
auth.users (Supabase Auth)
    ↓
profiles (1:1)
    ↓
posts (1:N) ←→ likes (N:M) ←→ profiles
    ↓
comments (1:N) ←→ comment_likes (N:M) ←→ profiles
    
profiles ←→ follows (N:M) ←→ profiles
```

---

## Tables

### `profiles`

User profile information linked to Supabase Auth.

| Column | Type | Constraints | Description |
|--------|------|-------------|-------------|
| `id` | UUID | PK, FK → auth.users.id | User ID |
| `username` | TEXT | UNIQUE, NOT NULL | Username (3-30 chars, alphanumeric + . _) |
| `full_name` | TEXT | | Display name |
| `bio` | TEXT | | User biography |
| `profile_photo_url` | TEXT | | Profile photo URL |
| `language` | TEXT | DEFAULT 'en' | Preferred language |
| `followers_count` | INTEGER | DEFAULT 0, >= 0 | Number of followers |
| `following_count` | INTEGER | DEFAULT 0, >= 0 | Number of following |
| `is_verified` | BOOLEAN | DEFAULT FALSE | Verification status |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Account creation time |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Last update time |

**Indexes:**
- `idx_profiles_username` on `username`
- `idx_profiles_created_at` on `created_at DESC`

**Triggers:**
- `update_profiles_updated_at` - Updates `updated_at` on modification

---

### `posts`

User-generated content (videos, images, text).

| Column | Type | Constraints | Description |
|--------|------|-------------|-------------|
| `id` | UUID | PK, DEFAULT uuid_generate_v4() | Post ID |
| `user_id` | UUID | NOT NULL, FK → profiles.id | Post author |
| `post_type` | post_type | NOT NULL | Type: video, image, text |
| `caption` | TEXT | | Post caption |
| `media_url` | TEXT | | Media file URL |
| `thumbnail_url` | TEXT | | Thumbnail URL |
| `audio_name` | TEXT | DEFAULT 'Original Audio' | Audio track name |
| `hashtags` | TEXT[] | DEFAULT '{}' | Array of hashtags |
| `aspect_ratio` | DECIMAL(5,3) | DEFAULT 0.562 | Media aspect ratio (9:16) |
| `likes_count` | INTEGER | DEFAULT 0, >= 0 | Number of likes |
| `comments_count` | INTEGER | DEFAULT 0, >= 0 | Number of comments |
| `shares_count` | INTEGER | DEFAULT 0, >= 0 | Number of shares |
| `views_count` | INTEGER | DEFAULT 0, >= 0 | Number of views |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Post creation time |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Last update time |

**Constraints:**
- `media_url_required`: text posts can have null media_url, others must have it

**Indexes:**
- `idx_posts_user_id` on `user_id`
- `idx_posts_created_at` on `created_at DESC`
- `idx_posts_post_type` on `post_type`
- `idx_posts_hashtags` on `hashtags` (GIN index)
- `idx_posts_views_count` on `views_count DESC`
- `idx_posts_likes_count` on `likes_count DESC`
- `idx_posts_feed` on `(post_type, created_at DESC, views_count DESC)`

**Triggers:**
- `update_posts_updated_at` - Updates `updated_at` on modification

---

### `follows`

Follow relationships between users.

| Column | Type | Constraints | Description |
|--------|------|-------------|-------------|
| `follower_id` | UUID | PK, FK → profiles.id | User who follows |
| `following_id` | UUID | PK, FK → profiles.id | User being followed |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Follow time |

**Constraints:**
- `no_self_follow`: follower_id ≠ following_id
- Composite PK: `(follower_id, following_id)`

**Indexes:**
- `idx_follows_follower_id` on `follower_id`
- `idx_follows_following_id` on `following_id`
- `idx_follows_created_at` on `created_at DESC`

**Triggers:**
- `update_follow_counts` - Updates followers_count and following_count

---

### `likes`

Post likes by users.

| Column | Type | Constraints | Description |
|--------|------|-------------|-------------|
| `user_id` | UUID | PK, FK → profiles.id | User who liked |
| `post_id` | UUID | PK, FK → posts.id | Post that was liked |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Like time |

**Constraints:**
- Composite PK: `(user_id, post_id)`

**Indexes:**
- `idx_likes_user_id` on `user_id`
- `idx_likes_post_id` on `post_id`
- `idx_likes_created_at` on `created_at DESC`

**Triggers:**
- `update_post_like_counts` - Updates posts.likes_count

---

### `comments`

Comments on posts (with reply support).

| Column | Type | Constraints | Description |
|--------|------|-------------|-------------|
| `id` | UUID | PK, DEFAULT uuid_generate_v4() | Comment ID |
| `post_id` | UUID | NOT NULL, FK → posts.id | Post being commented on |
| `user_id` | UUID | NOT NULL, FK → profiles.id | Comment author |
| `comment_text` | TEXT | NOT NULL, 1-2000 chars | Comment content |
| `reply_to_id` | UUID | FK → comments.id | Parent comment (for replies) |
| `likes_count` | INTEGER | DEFAULT 0, >= 0 | Number of likes |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Comment creation time |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Last update time |

**Constraints:**
- `comment_text_length`: 1 ≤ length ≤ 2000

**Indexes:**
- `idx_comments_post_id` on `(post_id, created_at DESC)`
- `idx_comments_user_id` on `user_id`
- `idx_comments_reply_to_id` on `reply_to_id`
- `idx_comments_created_at` on `created_at DESC`

**Triggers:**
- `update_comments_updated_at` - Updates `updated_at` on modification
- `update_post_comment_counts` - Updates posts.comments_count

---

### `comment_likes`

Likes on comments.

| Column | Type | Constraints | Description |
|--------|------|-------------|-------------|
| `user_id` | UUID | PK, FK → profiles.id | User who liked |
| `comment_id` | UUID | PK, FK → comments.id | Comment that was liked |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Like time |

**Constraints:**
- Composite PK: `(user_id, comment_id)`

**Indexes:**
- `idx_comment_likes_user_id` on `user_id`
- `idx_comment_likes_comment_id` on `comment_id`

**Triggers:**
- `update_comment_like_counts` - Updates comments.likes_count

---

## Enums

### `post_type`

```sql
CREATE TYPE post_type AS ENUM ('video', 'image', 'text');
```

**Values:**
- `video` - Video content
- `image` - Image content
- `text` - Text-only post

---

## Indexes

### Performance Indexes

All indexes are created for optimal query performance:

1. **Primary Keys** - Automatic B-tree indexes
2. **Foreign Keys** - Indexes on all FK columns
3. **Sorting** - Indexes on `created_at DESC` for timeline queries
4. **Filtering** - Indexes on frequently filtered columns
5. **Full-text** - GIN index on `hashtags` array
6. **Composite** - Multi-column index for feed queries

---

## Triggers

### Automatic Timestamp Updates

```sql
CREATE TRIGGER update_[table]_updated_at
    BEFORE UPDATE ON [table]
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at_column();
```

**Applies to:** profiles, posts, comments

### Counter Updates

#### Follow Counters
```sql
CREATE TRIGGER update_follow_counts
    AFTER INSERT OR DELETE ON follows
    FOR EACH ROW
    EXECUTE FUNCTION update_followers_count();
```

**Updates:**
- `profiles.followers_count` (following_id)
- `profiles.following_count` (follower_id)

#### Like Counters
```sql
CREATE TRIGGER update_post_like_counts
    AFTER INSERT OR DELETE ON likes
    FOR EACH ROW
    EXECUTE FUNCTION update_post_likes_count();
```

**Updates:** `posts.likes_count`

#### Comment Counters
```sql
CREATE TRIGGER update_post_comment_counts
    AFTER INSERT OR DELETE ON comments
    FOR EACH ROW
    EXECUTE FUNCTION update_post_comments_count();
```

**Updates:** `posts.comments_count`

#### Comment Like Counters
```sql
CREATE TRIGGER update_comment_like_counts
    AFTER INSERT OR DELETE ON comment_likes
    FOR EACH ROW
    EXECUTE FUNCTION update_comment_likes_count();
```

**Updates:** `comments.likes_count`

### Profile Creation

```sql
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW
    EXECUTE FUNCTION handle_new_user();
```

**Action:** Automatically creates profile entry when user signs up

---

## Functions

### Feed Algorithm

#### `get_reel_feed(p_user_id, p_limit, p_offset)`

Smart feed algorithm with ranking:

**Ranking Formula:**
```
score = following_boost + recency_boost + engagement_score + random_factor

where:
  following_boost = 1000 (if user follows post author)
  recency_boost = 500 (< 1 day) | 300 (< 3 days) | 100 (< 7 days) | 0
  engagement_score = (likes × 2) + (comments × 3) + (views × 0.1)
  random_factor = 0-50 (for diversity)
```

**Returns:** Posts with user info, sorted by score DESC

#### `get_trending_posts(p_user_id, p_limit, p_offset, p_time_range)`

Trending posts by engagement.

**Engagement Formula:**
```
engagement_score = (likes × 3) + (comments × 5) + (shares × 7) + (views × 0.1)
```

**Returns:** Posts sorted by engagement_score DESC

#### `get_post_with_profile(p_post_id, p_user_id)`

Single post with complete profile data.

**Returns:** Post object with user information

#### `get_user_posts(p_profile_id, p_viewer_id, p_limit, p_offset)`

All posts by a specific user.

**Returns:** User's posts sorted by created_at DESC

#### `increment_view_count(p_post_id)`

Atomically increments view count.

**Returns:** void

#### `get_post_comments(p_post_id, p_viewer_id, p_limit, p_offset)`

Comments for a post with user info.

**Returns:** Comments sorted by created_at DESC

#### `search_posts_by_hashtag(p_hashtag, p_user_id, p_limit, p_offset)`

Posts containing specific hashtag.

**Returns:** Matching posts sorted by created_at DESC

---

## Row Level Security

All tables have RLS enabled with the following policies:

### `profiles`

- **SELECT:** Public read access
- **INSERT:** Users can insert their own profile
- **UPDATE:** Users can update only their own profile
- **DELETE:** Users can delete only their own profile

### `posts`

- **SELECT:** Public read access
- **INSERT:** Authenticated users can create posts
- **UPDATE:** Users can update only their own posts
- **DELETE:** Users can delete only their own posts

### `follows`

- **SELECT:** Public read access
- **INSERT:** Users can follow others (as follower)
- **DELETE:** Users can unfollow (their own follow records)

### `likes`

- **SELECT:** Public read access
- **INSERT:** Users can like posts
- **DELETE:** Users can unlike (their own likes)

### `comments`

- **SELECT:** Public read access
- **INSERT:** Authenticated users can create comments
- **UPDATE:** Users can update only their own comments
- **DELETE:** Users can delete only their own comments

### `comment_likes`

- **SELECT:** Public read access
- **INSERT:** Users can like comments
- **DELETE:** Users can unlike (their own comment likes)

---

## Storage Buckets

### `profile-photos`

**Purpose:** User profile photos  
**Access:** Public read, authenticated write  
**Size Limit:** 5MB  
**Allowed Types:** image/jpeg, image/png, image/webp, image/gif

### `post-images`

**Purpose:** Post images  
**Access:** Public read, authenticated write  
**Size Limit:** 10MB  
**Allowed Types:** image/jpeg, image/png, image/webp, image/gif

### `post-videos`

**Purpose:** Post videos  
**Access:** Public read, authenticated write  
**Size Limit:** 100MB  
**Allowed Types:** video/mp4, video/quicktime, video/x-msvideo, video/webm

### `thumbnails`

**Purpose:** Video thumbnails  
**Access:** Public read, authenticated write  
**Size Limit:** 2MB  
**Allowed Types:** image/jpeg, image/png, image/webp

---

## Migration Files

1. **001_initial_schema.sql** - Tables, indexes, triggers
2. **002_rls_policies.sql** - Row Level Security policies
3. **003_storage_setup.sql** - Storage buckets and policies
4. **004_feed_functions.sql** - Database functions

---

## Best Practices

1. **Always use indexes** for frequently queried columns
2. **Use transactions** for operations that must succeed together
3. **Monitor query performance** using Supabase dashboard
4. **Keep counters in sync** via triggers (don't update manually)
5. **Use RLS policies** instead of application-level security
6. **Optimize images/videos** before upload
7. **Use pagination** for large result sets
8. **Cache frequently accessed data** on client side

---

## Maintenance

### Regular Tasks

1. **Vacuum tables** monthly to reclaim space
2. **Analyze tables** weekly to update statistics
3. **Monitor index usage** and remove unused indexes
4. **Check slow queries** in Supabase logs
5. **Review storage usage** and clean up old media
6. **Backup database** regularly (Supabase does this automatically)

### Performance Monitoring

Check these metrics in Supabase dashboard:
- Query execution time
- Index hit rate
- Table sizes
- Storage usage
- Connection pool usage

---

## Support

For schema-related issues:
1. Check migration files in `supabase/migrations/`
2. Review [SUPABASE_SETUP.md](./SUPABASE_SETUP.md)
3. Check Supabase Postgres logs
4. Review [Supabase Database Documentation](https://supabase.com/docs/guides/database)
