-- =====================================================
-- INDIA GRAM - ROW LEVEL SECURITY POLICIES
-- =====================================================
-- This migration enables RLS and creates security policies
-- for all tables in the India Gram platform
-- =====================================================

-- =====================================================
-- ENABLE ROW LEVEL SECURITY
-- =====================================================

ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE posts ENABLE ROW LEVEL SECURITY;
ALTER TABLE follows ENABLE ROW LEVEL SECURITY;
ALTER TABLE likes ENABLE ROW LEVEL SECURITY;
ALTER TABLE comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE comment_likes ENABLE ROW LEVEL SECURITY;

-- =====================================================
-- PROFILES TABLE POLICIES
-- =====================================================

-- Public read access for all profiles
CREATE POLICY "Profiles are viewable by everyone"
    ON profiles
    FOR SELECT
    USING (true);

-- Users can insert their own profile (handled by trigger, but allow explicit inserts)
CREATE POLICY "Users can insert their own profile"
    ON profiles
    FOR INSERT
    WITH CHECK (auth.uid() = id);

-- Users can update only their own profile
CREATE POLICY "Users can update their own profile"
    ON profiles
    FOR UPDATE
    USING (auth.uid() = id)
    WITH CHECK (auth.uid() = id);

-- Users can delete their own profile
CREATE POLICY "Users can delete their own profile"
    ON profiles
    FOR DELETE
    USING (auth.uid() = id);

-- =====================================================
-- POSTS TABLE POLICIES
-- =====================================================

-- Public read access for all posts
CREATE POLICY "Posts are viewable by everyone"
    ON posts
    FOR SELECT
    USING (true);

-- Authenticated users can create posts
CREATE POLICY "Authenticated users can create posts"
    ON posts
    FOR INSERT
    WITH CHECK (auth.uid() = user_id);

-- Users can update only their own posts
CREATE POLICY "Users can update their own posts"
    ON posts
    FOR UPDATE
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- Users can delete only their own posts
CREATE POLICY "Users can delete their own posts"
    ON posts
    FOR DELETE
    USING (auth.uid() = user_id);

-- =====================================================
-- FOLLOWS TABLE POLICIES
-- =====================================================

-- Public read access for follows (to see who follows whom)
CREATE POLICY "Follows are viewable by everyone"
    ON follows
    FOR SELECT
    USING (true);

-- Authenticated users can follow others
CREATE POLICY "Users can follow others"
    ON follows
    FOR INSERT
    WITH CHECK (auth.uid() = follower_id);

-- Users can unfollow (delete their own follow relationships)
CREATE POLICY "Users can unfollow others"
    ON follows
    FOR DELETE
    USING (auth.uid() = follower_id);

-- =====================================================
-- LIKES TABLE POLICIES
-- =====================================================

-- Public read access for likes (to see who liked what)
CREATE POLICY "Likes are viewable by everyone"
    ON likes
    FOR SELECT
    USING (true);

-- Authenticated users can like posts
CREATE POLICY "Users can like posts"
    ON likes
    FOR INSERT
    WITH CHECK (auth.uid() = user_id);

-- Users can unlike posts (delete their own likes)
CREATE POLICY "Users can unlike posts"
    ON likes
    FOR DELETE
    USING (auth.uid() = user_id);

-- =====================================================
-- COMMENTS TABLE POLICIES
-- =====================================================

-- Public read access for all comments
CREATE POLICY "Comments are viewable by everyone"
    ON comments
    FOR SELECT
    USING (true);

-- Authenticated users can create comments
CREATE POLICY "Users can create comments"
    ON comments
    FOR INSERT
    WITH CHECK (auth.uid() = user_id);

-- Users can update only their own comments
CREATE POLICY "Users can update their own comments"
    ON comments
    FOR UPDATE
    USING (auth.uid() = user_id)
    WITH CHECK (auth.uid() = user_id);

-- Users can delete only their own comments
CREATE POLICY "Users can delete their own comments"
    ON comments
    FOR DELETE
    USING (auth.uid() = user_id);

-- =====================================================
-- COMMENT LIKES TABLE POLICIES
-- =====================================================

-- Public read access for comment likes
CREATE POLICY "Comment likes are viewable by everyone"
    ON comment_likes
    FOR SELECT
    USING (true);

-- Authenticated users can like comments
CREATE POLICY "Users can like comments"
    ON comment_likes
    FOR INSERT
    WITH CHECK (auth.uid() = user_id);

-- Users can unlike comments (delete their own comment likes)
CREATE POLICY "Users can unlike comments"
    ON comment_likes
    FOR DELETE
    USING (auth.uid() = user_id);

-- =====================================================
-- HELPER FUNCTIONS FOR RLS
-- =====================================================

-- Function to check if user follows another user
CREATE OR REPLACE FUNCTION is_following(follower_id UUID, following_id UUID)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM follows 
        WHERE follows.follower_id = $1 AND follows.following_id = $2
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to check if user liked a post
CREATE OR REPLACE FUNCTION has_liked_post(user_id UUID, post_id UUID)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM likes 
        WHERE likes.user_id = $1 AND likes.post_id = $2
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Function to check if user liked a comment
CREATE OR REPLACE FUNCTION has_liked_comment(user_id UUID, comment_id UUID)
RETURNS BOOLEAN AS $$
BEGIN
    RETURN EXISTS (
        SELECT 1 FROM comment_likes 
        WHERE comment_likes.user_id = $1 AND comment_likes.comment_id = $2
    );
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- =====================================================
-- COMMENTS
-- =====================================================
-- RLS policies created successfully
-- All tables are now secured with appropriate access controls
-- Next: Run 003_storage_setup.sql to configure storage buckets
