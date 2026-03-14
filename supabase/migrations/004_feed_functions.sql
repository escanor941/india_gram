-- =====================================================
-- INDIA GRAM - FEED FUNCTIONS
-- =====================================================
-- This migration creates database functions for the reel feed
-- including smart feed algorithm, post fetching, and analytics
-- =====================================================

-- =====================================================
-- REEL FEED FUNCTION (SMART ALGORITHM)
-- =====================================================
-- Fetches video posts with smart ranking:
-- 1. Posts from followed users (prioritized)
-- 2. Recent posts (within last 7 days get boost)
-- 3. Light engagement scoring (likes + comments)
-- 4. Pagination support

CREATE OR REPLACE FUNCTION get_reel_feed(
    p_user_id UUID,
    p_limit INTEGER DEFAULT 20,
    p_offset INTEGER DEFAULT 0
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
    is_liked BOOLEAN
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
        ORDER BY rank_score DESC, p.created_at DESC
        LIMIT p_limit
        OFFSET p_offset
    )
    SELECT 
        rp.id,
        rp.post_type,
        rp.caption,
        rp.media_url,
        rp.thumbnail_url,
        rp.audio_name,
        rp.hashtags,
        rp.aspect_ratio,
        rp.likes_count,
        rp.comments_count,
        rp.shares_count,
        rp.views_count,
        rp.created_at,
        rp.profile_id,
        rp.username,
        rp.full_name,
        rp.profile_photo_url,
        rp.is_verified,
        rp.is_following,
        rp.is_liked
    FROM ranked_posts rp;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- GET POST WITH PROFILE (SINGLE POST)
-- =====================================================
-- Fetches a single post with complete profile information

CREATE OR REPLACE FUNCTION get_post_with_profile(
    p_post_id UUID,
    p_user_id UUID DEFAULT NULL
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
    is_liked BOOLEAN
) AS $$
BEGIN
    RETURN QUERY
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
        prof.id,
        prof.username,
        prof.full_name,
        prof.profile_photo_url,
        prof.is_verified,
        CASE 
            WHEN p_user_id IS NULL THEN false
            ELSE EXISTS(
                SELECT 1 FROM follows f 
                WHERE f.follower_id = p_user_id 
                AND f.following_id = p.user_id
            )
        END AS is_following,
        CASE 
            WHEN p_user_id IS NULL THEN false
            ELSE EXISTS(
                SELECT 1 FROM likes l 
                WHERE l.user_id = p_user_id 
                AND l.post_id = p.id
            )
        END AS is_liked
    FROM posts p
    INNER JOIN profiles prof ON p.user_id = prof.id
    WHERE p.id = p_post_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- GET USER POSTS
-- =====================================================
-- Fetches all posts by a specific user

CREATE OR REPLACE FUNCTION get_user_posts(
    p_profile_id UUID,
    p_viewer_id UUID DEFAULT NULL,
    p_limit INTEGER DEFAULT 20,
    p_offset INTEGER DEFAULT 0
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
    is_liked BOOLEAN
) AS $$
BEGIN
    RETURN QUERY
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
        CASE 
            WHEN p_viewer_id IS NULL THEN false
            ELSE EXISTS(
                SELECT 1 FROM likes l 
                WHERE l.user_id = p_viewer_id 
                AND l.post_id = p.id
            )
        END AS is_liked
    FROM posts p
    WHERE p.user_id = p_profile_id
    ORDER BY p.created_at DESC
    LIMIT p_limit
    OFFSET p_offset;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- INCREMENT VIEW COUNT (ATOMIC)
-- =====================================================
-- Safely increments view count for a post

CREATE OR REPLACE FUNCTION increment_view_count(p_post_id UUID)
RETURNS VOID AS $$
BEGIN
    UPDATE posts 
    SET views_count = views_count + 1 
    WHERE id = p_post_id;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- GET TRENDING POSTS (DISCOVER FEED)
-- =====================================================
-- Fetches trending posts based on engagement

CREATE OR REPLACE FUNCTION get_trending_posts(
    p_user_id UUID DEFAULT NULL,
    p_limit INTEGER DEFAULT 20,
    p_offset INTEGER DEFAULT 0,
    p_time_range INTERVAL DEFAULT INTERVAL '7 days'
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
    engagement_score NUMERIC
) AS $$
BEGIN
    RETURN QUERY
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
        prof.id,
        prof.username,
        prof.full_name,
        prof.profile_photo_url,
        prof.is_verified,
        CASE 
            WHEN p_user_id IS NULL THEN false
            ELSE EXISTS(
                SELECT 1 FROM follows f 
                WHERE f.follower_id = p_user_id 
                AND f.following_id = p.user_id
            )
        END AS is_following,
        CASE 
            WHEN p_user_id IS NULL THEN false
            ELSE EXISTS(
                SELECT 1 FROM likes l 
                WHERE l.user_id = p_user_id 
                AND l.post_id = p.id
            )
        END AS is_liked,
        -- Engagement score for sorting
        (
            (p.likes_count * 3.0) + 
            (p.comments_count * 5.0) + 
            (p.shares_count * 7.0) + 
            (p.views_count * 0.1)
        ) AS engagement_score
    FROM posts p
    INNER JOIN profiles prof ON p.user_id = prof.id
    WHERE p.created_at > NOW() - p_time_range
    ORDER BY engagement_score DESC, p.created_at DESC
    LIMIT p_limit
    OFFSET p_offset;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- GET COMMENTS FOR POST
-- =====================================================
-- Fetches comments for a specific post with user info

CREATE OR REPLACE FUNCTION get_post_comments(
    p_post_id UUID,
    p_viewer_id UUID DEFAULT NULL,
    p_limit INTEGER DEFAULT 50,
    p_offset INTEGER DEFAULT 0
)
RETURNS TABLE (
    comment_id UUID,
    comment_text TEXT,
    likes_count INTEGER,
    reply_to_id UUID,
    comment_created_at TIMESTAMP WITH TIME ZONE,
    user_id UUID,
    username TEXT,
    full_name TEXT,
    profile_photo_url TEXT,
    is_verified BOOLEAN,
    is_liked BOOLEAN
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        c.id,
        c.comment_text,
        c.likes_count,
        c.reply_to_id,
        c.created_at,
        prof.id,
        prof.username,
        prof.full_name,
        prof.profile_photo_url,
        prof.is_verified,
        CASE 
            WHEN p_viewer_id IS NULL THEN false
            ELSE EXISTS(
                SELECT 1 FROM comment_likes cl 
                WHERE cl.user_id = p_viewer_id 
                AND cl.comment_id = c.id
            )
        END AS is_liked
    FROM comments c
    INNER JOIN profiles prof ON c.user_id = prof.id
    WHERE c.post_id = p_post_id
    ORDER BY c.created_at DESC
    LIMIT p_limit
    OFFSET p_offset;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- SEARCH POSTS BY HASHTAG
-- =====================================================
-- Searches posts containing specific hashtags

CREATE OR REPLACE FUNCTION search_posts_by_hashtag(
    p_hashtag TEXT,
    p_user_id UUID DEFAULT NULL,
    p_limit INTEGER DEFAULT 20,
    p_offset INTEGER DEFAULT 0
)
RETURNS TABLE (
    post_id UUID,
    post_type post_type,
    caption TEXT,
    media_url TEXT,
    thumbnail_url TEXT,
    likes_count INTEGER,
    comments_count INTEGER,
    views_count INTEGER,
    post_created_at TIMESTAMP WITH TIME ZONE,
    user_id UUID,
    username TEXT,
    profile_photo_url TEXT,
    is_liked BOOLEAN
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        p.id,
        p.post_type,
        p.caption,
        p.media_url,
        p.thumbnail_url,
        p.likes_count,
        p.comments_count,
        p.views_count,
        p.created_at,
        prof.id,
        prof.username,
        prof.profile_photo_url,
        CASE 
            WHEN p_user_id IS NULL THEN false
            ELSE EXISTS(
                SELECT 1 FROM likes l 
                WHERE l.user_id = p_user_id 
                AND l.post_id = p.id
            )
        END AS is_liked
    FROM posts p
    INNER JOIN profiles prof ON p.user_id = prof.id
    WHERE p_hashtag = ANY(p.hashtags)
    ORDER BY p.created_at DESC
    LIMIT p_limit
    OFFSET p_offset;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- COMMENTS
-- =====================================================
-- Feed functions created successfully
-- Functions: get_reel_feed, get_post_with_profile, get_user_posts,
--            increment_view_count, get_trending_posts, get_post_comments,
--            search_posts_by_hashtag
-- Next: Integrate with Flutter using Supabase client
