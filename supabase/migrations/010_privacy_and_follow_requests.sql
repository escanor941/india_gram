-- =====================================================
-- PRIVACY AND FOLLOW REQUESTS MIGRATION
-- =====================================================
-- Adds is_private column to profiles and creates followers table
-- with status support for follow request functionality

-- =====================================================
-- ALTER PROFILES TABLE
-- =====================================================
-- Add is_private column for private account feature
ALTER TABLE profiles 
ADD COLUMN is_private BOOLEAN DEFAULT FALSE;

-- =====================================================
-- CREATE FOLLOWERS TABLE
-- =====================================================
-- New table to track follow requests with status
-- Status can be: 'pending' (awaiting approval) or 'approved' (accepted follow)
-- This replaces the simple follows table for private accounts

CREATE TABLE followers (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    follower_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    following_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    status TEXT NOT NULL DEFAULT 'approved' CHECK (status IN ('pending', 'approved')),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    -- Unique constraint: one follow relationship per follower-following pair
    UNIQUE(follower_id, following_id),
    
    -- Prevent self-following
    CONSTRAINT no_self_follow_followers CHECK (follower_id != following_id)
);

-- Indexes for followers table
CREATE INDEX idx_followers_follower_id ON followers(follower_id);
CREATE INDEX idx_followers_following_id ON followers(following_id);
CREATE INDEX idx_followers_status ON followers(status);
CREATE INDEX idx_followers_created_at ON followers(created_at DESC);

-- Composite index for common queries
CREATE INDEX idx_followers_following_status ON followers(following_id, status);

-- =====================================================
-- FUNCTION: Update is_private status
-- =====================================================
-- When a user sets their account to private, convert all pending follows to pending status
-- When a user sets their account to public, all existing follows remain as approved

CREATE OR REPLACE FUNCTION handle_privacy_status_change()
RETURNS TRIGGER AS $$
BEGIN
    -- When account becomes private, pending follows stay pending
    -- When account becomes public, no action needed (followers keep their status)
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger for privacy status changes
DROP TRIGGER IF EXISTS trigger_handle_privacy_status_change ON profiles;
CREATE TRIGGER trigger_handle_privacy_status_change
AFTER UPDATE OF is_private ON profiles
FOR EACH ROW
EXECUTE FUNCTION handle_privacy_status_change();

-- =====================================================
-- FUNCTION: Update follower counts on follow changes
-- =====================================================
-- Updates the followers_count and following_count when follows/followers change

CREATE OR REPLACE FUNCTION update_follower_counts_on_action()
RETURNS TRIGGER AS $$
BEGIN
    -- When a new follow is added with 'approved' status
    IF TG_OP = 'INSERT' AND NEW.status = 'approved' THEN
        UPDATE profiles SET followers_count = followers_count + 1 WHERE id = NEW.following_id;
        UPDATE profiles SET following_count = following_count + 1 WHERE id = NEW.follower_id;
    END IF;
    
    -- When a follow is approved (from pending)
    IF TG_OP = 'UPDATE' AND OLD.status = 'pending' AND NEW.status = 'approved' THEN
        UPDATE profiles SET followers_count = followers_count + 1 WHERE id = NEW.following_id;
        UPDATE profiles SET following_count = following_count + 1 WHERE id = NEW.follower_id;
    END IF;
    
    -- When a follow is deleted or rejected
    IF TG_OP = 'DELETE' AND OLD.status = 'approved' THEN
        UPDATE profiles SET followers_count = followers_count - 1 WHERE id = OLD.following_id;
        UPDATE profiles SET following_count = following_count - 1 WHERE id = OLD.follower_id;
    END IF;
    
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create trigger for follower count updates
DROP TRIGGER IF EXISTS trigger_update_follower_counts ON followers;
CREATE TRIGGER trigger_update_follower_counts
AFTER INSERT OR UPDATE OR DELETE ON followers
FOR EACH ROW
EXECUTE FUNCTION update_follower_counts_on_action();

-- =====================================================
-- RLS POLICIES FOR FOLLOWERS TABLE
-- =====================================================
-- Enable RLS on followers table
ALTER TABLE followers ENABLE ROW LEVEL SECURITY;

-- Users can view approved follows (anyone can see who follows whom if public or approved)
CREATE POLICY "Users can view approved followers"
ON followers FOR SELECT
USING (status = 'approved');

-- Users can view pending follows sent to them
CREATE POLICY "Users can view their pending follow requests"
ON followers FOR SELECT
USING (
    auth.uid() = following_id AND status = 'pending'
);

-- Users can insert (create) follow relationships
CREATE POLICY "Users can create follow requests"
ON followers FOR INSERT
WITH CHECK (
    auth.uid() = follower_id
);

-- Users can approve their pending follow requests
CREATE POLICY "Users can approve follow requests"
ON followers FOR UPDATE
USING (
    auth.uid() = following_id AND status = 'pending'
)
WITH CHECK (
    auth.uid() = following_id
);

-- Users can delete their own follows
CREATE POLICY "Users can unfollow"
ON followers FOR DELETE
USING (
    auth.uid() = follower_id OR auth.uid() = following_id
);
