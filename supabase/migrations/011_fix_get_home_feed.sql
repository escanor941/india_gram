-- =====================================================
-- CREATE OR UPDATE get_home_feed FUNCTION
-- =====================================================
-- Fetches home feed with is_liked information for current user
-- Used by PostsNotifier to load feed posts
-- ✅ Includes is_liked field (Flutter NEVER changes counts)

CREATE OR REPLACE FUNCTION get_home_feed(
    uid UUID,
    p_limit INTEGER DEFAULT 20,
    p_cursor TIMESTAMP WITH TIME ZONE DEFAULT NULL
)
RETURNS TABLE (
    post_id UUID,
    user_id UUID,
    post_type TEXT,
    caption TEXT,
    media_url TEXT,
    likes_count INTEGER,
    comments_count INTEGER,
    views_count INTEGER,
    post_created_at TIMESTAMP WITH TIME ZONE,
    is_liked BOOLEAN,
    username TEXT,
    full_name TEXT,
    profile_photo_url TEXT,
    is_verified BOOLEAN
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        p.id AS post_id,
        p.user_id,
        p.post_type::text,
        p.caption,
        p.media_url,
        p.likes_count,
        p.comments_count,
        p.views_count,
        p.created_at AS post_created_at,
        -- ✅ CHECK if current user liked this post (Database = Authority)
        EXISTS(
            SELECT 1 FROM likes l 
            WHERE l.user_id = uid 
            AND l.post_id = p.id
        ) AS is_liked,
        prof.username,
        prof.full_name,
        prof.profile_photo_url,
        prof.is_verified
    FROM posts p
    INNER JOIN profiles prof ON p.user_id = prof.id
    -- Show user's own posts + posts from followed users (approved)
    WHERE 
        (p_cursor IS NULL OR p.created_at < p_cursor)
        AND (
        p.user_id = uid  -- User's own posts
        OR EXISTS(
            SELECT 1 FROM followers f
            WHERE f.follower_id = uid
            AND f.following_id = p.user_id
            AND f.status = 'approved'  -- Only approved follows
        )
        )
    ORDER BY p.created_at DESC
    LIMIT p_limit;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;
