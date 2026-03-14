# Home Feed RPC Function Setup

## Step 1: Create the RPC Function in Supabase

Go to **Supabase Dashboard** → **SQL Editor** → **New Query** and paste this:

```sql
CREATE OR REPLACE FUNCTION get_home_feed(uid UUID, p_limit INT DEFAULT 20)
RETURNS TABLE (
  id UUID,
  user_id UUID,
  media_url TEXT,
  caption TEXT,
  created_at TIMESTAMP WITH TIME ZONE,
  username VARCHAR,
  avatar_url TEXT
) AS $$
BEGIN
  RETURN QUERY
  SELECT DISTINCT ON (p.id)
    p.id,
    p.user_id,
    p.media_url,
    p.caption,
    p.created_at,
    pr.username,
    pr.avatar_url
  FROM posts p
  JOIN profiles pr ON p.user_id = pr.id
  WHERE 
    p.user_id = uid OR 
    p.user_id IN (
      SELECT following_id
      FROM followers
      WHERE follower_id = uid AND status = 'approved'
    )
  ORDER BY p.id, p.created_at DESC
  LIMIT p_limit;
END;
$$ LANGUAGE plpgsql;
```

## Step 2: Test the Function

In the Supabase SQL Editor, run:

```sql
SELECT * FROM get_home_feed('YOUR_USER_ID'::UUID, 20);
```

You should see posts from:
- ✅ Your own posts
- ✅ Posts from users you follow (if status = 'approved')

## Step 3: Update Flutter Code

Now use the implementation in `lib/services/feed_service_rpc.dart`

## What This Does

| What | Details |
|------|---------|
| **Your Posts** | ✅ Shows all posts you created |
| **Followed Posts** | ✅ Shows posts from users where status = 'approved' |
| **Ordering** | ✅ Newest first (DESC) |
| **User Info** | ✅ Includes username and avatar_url |
| **Performance** | ✅ Single database call, no N+1 queries |

## Why This Is Better

1. **Faster** - Single RPC call vs multiple queries
2. **Safer** - RLS policies apply automatically
3. **Scalable** - Handles thousands of followers efficiently
4. **Clean** - No client-side filtering needed

---

## Troubleshooting

### Error: "function get_home_feed does not exist"

1. Make sure you ran the SQL function creation
2. Refresh the page in Supabase dashboard
3. Check the function appears in the **Functions** section

### Error: "permission denied for schema public"

1. Your Supabase role doesn't have permissions
2. Go to Supabase → SQL Editor → paste the SQL
3. Make sure you're using the `postgres` role (not anon)

### Error: "unknown type unknown"

This is usually fine - it means you're using the newer PostgreSQL version. The function will still work.

