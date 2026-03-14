-- =====================================================
-- INDIA GRAM - STORIES TABLE & STORY VIEWS
-- =====================================================
-- This migration creates the stories table and story_views tracking
-- for Instagram-style ephemeral stories (24-hour expiry)
-- =====================================================

-- =====================================================
-- STORIES TABLE
-- =====================================================
-- Stores user stories (images/videos) that expire after 24 hours

CREATE TABLE IF NOT EXISTS stories (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    media_url TEXT NOT NULL,
    media_type TEXT NOT NULL CHECK (media_type IN ('image', 'video')),
    thumbnail_url TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    expires_at TIMESTAMP WITH TIME ZONE NOT NULL,
    
    -- Ensure expiry is in future
    CONSTRAINT expiry_in_future CHECK (expires_at > created_at)
);

-- Indexes for performance
CREATE INDEX IF NOT EXISTS idx_stories_user_id ON stories(user_id);
CREATE INDEX IF NOT EXISTS idx_stories_created_at ON stories(created_at DESC);
CREATE INDEX IF NOT EXISTS idx_stories_expires_at ON stories(expires_at);

-- =====================================================
-- STORY VIEWS TABLE
-- =====================================================
-- Tracks which users have viewed which stories
-- Ensures one view per user per story (using composite primary key)

CREATE TABLE IF NOT EXISTS story_views (
    story_id UUID NOT NULL REFERENCES stories(id) ON DELETE CASCADE,
    viewer_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    viewed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Composite primary key ensures one view per user per story
    -- This is CRITICAL for UPSERT to work properly
    PRIMARY KEY (story_id, viewer_id)
);

-- Indexes for performance
CREATE INDEX IF NOT EXISTS idx_story_views_story_id ON story_views(story_id);
CREATE INDEX IF NOT EXISTS idx_story_views_viewer_id ON story_views(viewer_id);
CREATE INDEX IF NOT EXISTS idx_story_views_story_viewer ON story_views(story_id, viewer_id);
CREATE INDEX IF NOT EXISTS idx_story_views_viewed_at ON story_views(viewed_at DESC);

-- =====================================================
-- ROW LEVEL SECURITY POLICIES
-- =====================================================

ALTER TABLE stories ENABLE ROW LEVEL SECURITY;
ALTER TABLE story_views ENABLE ROW LEVEL SECURITY;

-- Stories: Public read access (everyone can view stories)
CREATE POLICY "Stories are viewable by everyone"
    ON stories
    FOR SELECT
    USING (true);

-- Stories: Users can only create their own stories
CREATE POLICY "Users can create their own stories"
    ON stories
    FOR INSERT
    WITH CHECK (auth.uid() = user_id);

-- Stories: Users can delete their own stories
CREATE POLICY "Users can delete their own stories"
    ON stories
    FOR DELETE
    USING (auth.uid() = user_id);

-- Story Views: Public read access for analytics
CREATE POLICY "Story views are viewable by everyone"
    ON story_views
    FOR SELECT
    USING (true);

-- Story Views: Users can record their own views
CREATE POLICY "Users can record their own story views"
    ON story_views
    FOR INSERT
    WITH CHECK (auth.uid() = viewer_id);

-- Story Views: Users can delete their own views
CREATE POLICY "Users can delete their own story views"
    ON story_views
    FOR DELETE
    USING (auth.uid() = viewer_id);

-- =====================================================
-- INDEXES created successfully
-- Tables ready for story feature
-- =====================================================
