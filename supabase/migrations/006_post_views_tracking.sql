-- =====================================================
-- INDIA GRAM - POST VIEWS TRACKING
-- =====================================================
-- This migration adds accurate view count tracking
-- with 3-second continuous playback requirement
-- =====================================================

-- =====================================================
-- POST VIEWS TABLE
-- =====================================================
-- Tracks which users have viewed which posts
-- Ensures one view count per user per post

CREATE TABLE post_views (
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    post_id UUID NOT NULL REFERENCES posts(id) ON DELETE CASCADE,
    viewed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),

    -- Composite primary key ensures one view per user per post
    PRIMARY KEY (user_id, post_id)
);

-- Indexes for performance
CREATE INDEX idx_post_views_user_id ON post_views(user_id);
CREATE INDEX idx_post_views_post_id ON post_views(post_id);
CREATE INDEX idx_post_views_viewed_at ON post_views(viewed_at DESC);

-- =====================================================
-- ROW LEVEL SECURITY POLICIES
-- =====================================================

ALTER TABLE post_views ENABLE ROW LEVEL SECURITY;

-- Public read access for post views (for analytics)
CREATE POLICY "Post views are viewable by everyone"
    ON post_views
    FOR SELECT
    USING (true);

-- Authenticated users can insert their own views
CREATE POLICY "Users can record their own post views"
    ON post_views
    FOR INSERT
    WITH CHECK (auth.uid() = user_id);

-- Users can delete their own views (if needed)
CREATE POLICY "Users can delete their own post views"
    ON post_views
    FOR DELETE
    USING (auth.uid() = user_id);

-- =====================================================
-- TRIGGER TO INCREMENT VIEWS_COUNT
-- =====================================================
-- Automatically increments posts.views_count when a new view is recorded

CREATE OR REPLACE FUNCTION increment_post_views_count()
RETURNS TRIGGER AS $$
BEGIN
    -- Increment views_count for the post
    UPDATE posts
    SET views_count = views_count + 1
    WHERE id = NEW.post_id;

    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Trigger for post_views
CREATE TRIGGER trigger_increment_post_views
    AFTER INSERT ON post_views
    FOR EACH ROW
    EXECUTE FUNCTION increment_post_views_count();

-- =====================================================
-- FUNCTION TO RECORD POST VIEW
-- =====================================================
-- Safely records a post view (idempotent - won't duplicate)

CREATE OR REPLACE FUNCTION record_post_view(
    p_user_id UUID,
    p_post_id UUID
)
RETURNS BOOLEAN AS $$
DECLARE
    view_exists BOOLEAN;
BEGIN
    -- Check if view already exists
    SELECT EXISTS(
        SELECT 1 FROM post_views
        WHERE user_id = p_user_id AND post_id = p_post_id
    ) INTO view_exists;

    -- If view doesn't exist, insert it
    IF NOT view_exists THEN
        INSERT INTO post_views (user_id, post_id)
        VALUES (p_user_id, p_post_id);
        RETURN TRUE; -- View recorded
    ELSE
        RETURN FALSE; -- View already existed
    END IF;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- FUNCTION TO GET VIEW STATUS
-- =====================================================
-- Checks if a user has already viewed a post

CREATE OR REPLACE FUNCTION has_user_viewed_post(
    p_user_id UUID,
    p_post_id UUID
)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS(
        SELECT 1 FROM post_views
        WHERE user_id = p_user_id AND post_id = p_post_id
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- COMMENTS
-- =====================================================
-- Post views tracking implemented successfully
-- Features:
-- - One view per user per post
-- - Automatic views_count increment via trigger
-- - RLS policies for security
-- - Helper functions for view management
-- Next: Implement 3-second timer in Flutter
