-- =====================================================
-- INDIA GRAM - CURSOR-BASED FEED FUNCTION
-- =====================================================
-- This migration adds cursor-based pagination for the reel feed
-- to support infinite scroll and better performance
-- =====================================================

-- =====================================================
-- REEL FEED FUNCTION (SMART ALGORITHM) - CURSOR PAGINATION
-- =====================================================
-- Fetches video posts with smart ranking:
-- 1. Posts from followed users (prioritized)
-- 2. Recent posts (within last 7 days get boost)
-- 3. Light engagement scoring (likes + comments)
-- 4. Cursor-based pagination using created_at

CREATE OR REPLACE FUNCTION get_reel_feed_cursor(
    p_user_id UUID,
    p_limit INTEGER DEFAULT 20,
    p_cursor TIMESTAMP WITH TIME ZONE DEFAULT NULL
)
RETURNS TABLE (
    post_id UUID,
    post_type post_type,
    caption TEXT,
    media_url TEXT,
    thumbnail_url TEXT,
    audio_name TEXT,
    hashtags TEXT[],
    aspect_ratio DECIMAL,
    likes_count INTEGER,
    comments_count INTEGER,
    shares_count INTEGER,
    views_count INTEGER,
    post_created_at TIMESTAMP WITH TIME ZONE,
    user_id UUID,
    username TEXT,
    full_name TEXT,
    profile_photo_url TEXT,
    is_verified BOOLEAN,
    is_following BOOLEAN,
    is_liked BOOLEAN,
    next_cursor TIMESTAMP WITH TIME ZONE
) AS $$
BEGIN
    RETURN QUERY
    WITH ranked_posts AS (
        SELECT
            p.id,
            p.post_type,
            p.caption,
            p.media_url,
            p.thumbnail_url,
            p.audio_name,
            p.hashtags,
            p.aspect_ratio,
            p.likes_count,
            p.comments_count,
            p.shares_count,
            p.views_count,
            p.created_at,
            prof.id AS profile_id,
            prof.username,
            prof.full_name,
            prof.profile_photo_url,
            prof.is_verified,
            -- Check if current user follows this post's author
            EXISTS(
                SELECT 1 FROM follows f
                WHERE f.follower_id = p_user_id
                AND f.following_id = p.user_id
            ) AS is_following,
            -- Check if current user liked this post
            EXISTS(
                SELECT 1 FROM likes l
                WHERE l.user_id = p_user_id
                AND l.post_id = p.id
            ) AS is_liked,
            -- Ranking score calculation
            (
                -- Following boost (highest priority)
                CASE WHEN EXISTS(
                    SELECT 1 FROM follows f
                    WHERE f.follower_id = p_user_id
                    AND f.following_id = p.user_id
                ) THEN 1000 ELSE 0 END

                -- Recency boost (posts within last 7 days)
                + CASE
                    WHEN p.created_at > NOW() - INTERVAL '1 day' THEN 500
                    WHEN p.created_at > NOW() - INTERVAL '3 days' THEN 300
                    WHEN p.created_at > NOW() - INTERVAL '7 days' THEN 100
                    ELSE 0
                END

                -- Engagement score (light algorithm)
                + (p.likes_count * 2)
                + (p.comments_count * 3)
                + (p.views_count * 0.1)

                -- Random factor for diversity (0-50 points)
                + (RANDOM() * 50)
            ) AS rank_score
        FROM posts p
        INNER JOIN profiles prof ON p.user_id = prof.id
        WHERE p.post_type = 'video' -- Only video posts for reel feed
        AND (p_cursor IS NULL OR p.created_at < p_cursor)
        ORDER BY rank_score DESC, p.created_at DESC
        LIMIT p_limit
    ),
    paginated_posts AS (
        SELECT * FROM ranked_posts
        ORDER BY created_at DESC
    )
    SELECT
        pp.id,
        pp.post_type,
        pp.caption,
        pp.media_url,
        pp.thumbnail_url,
        pp.audio_name,
        pp.hashtags,
        pp.aspect_ratio,
        pp.likes_count,
        pp.comments_count,
        pp.shares_count,
        pp.views_count,
        pp.created_at,
        pp.profile_id,
        pp.username,
        pp.full_name,
        pp.profile_photo_url,
        pp.is_verified,
        pp.is_following,
        pp.is_liked,
        -- Next cursor is the oldest created_at in this batch
        (SELECT MIN(created_at) FROM paginated_posts) AS next_cursor
    FROM paginated_posts pp;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- COMMENTS
-- =====================================================
-- Cursor-based feed function created successfully
-- Function: get_reel_feed_cursor
-- Supports infinite scroll with cursor-based pagination
-- Next: Update Flutter FeedService to use cursor pagination
