-- =====================================================
-- STORY FUNCTIONS
-- =====================================================
-- Functions for checking story viewing status and ring colors

-- =====================================================
-- FUNCTION: get_story_status
-- =====================================================
-- Checks if a user has viewed all active stories from another user
-- 
-- Returns:
-- - total_stories: Count of active stories
-- - viewed_stories: Count of stories viewed by current user
-- - has_unseen: Boolean - TRUE if ring should glow (pink), FALSE if all viewed (blue)
--
-- Usage:
-- SELECT * FROM get_story_status('profile_user_id'::uuid);

CREATE OR REPLACE FUNCTION get_story_status(profile_user_id UUID)
RETURNS TABLE(
  total_stories BIGINT,
  viewed_stories BIGINT,
  has_unseen BOOLEAN
)
LANGUAGE SQL
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    COUNT(s.id)::BIGINT as total_stories,
    COUNT(v.story_id)::BIGINT as viewed_stories,
    COUNT(s.id) > COUNT(v.story_id) as has_unseen
  FROM stories s
  LEFT JOIN story_views v
    ON v.story_id = s.id
    AND v.viewer_id = auth.uid()
  WHERE s.user_id = profile_user_id
    AND s.expires_at > NOW()
  GROUP BY s.user_id;
$$;

-- =====================================================
-- FUNCTION: has_unseen_stories
-- =====================================================
-- Simple boolean check - does user have unseen stories?
--
-- Returns: TRUE if ring should glow (has unseen), FALSE if all viewed
--
-- Usage:
-- SELECT has_unseen_stories('profile_user_id'::uuid);

CREATE OR REPLACE FUNCTION has_unseen_stories(profile_user_id UUID)
RETURNS BOOLEAN
LANGUAGE SQL
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    COUNT(s.id) > COUNT(v.story_id)
  FROM stories s
  LEFT JOIN story_views v
    ON v.story_id = s.id
    AND v.viewer_id = auth.uid()
  WHERE s.user_id = profile_user_id
    AND s.expires_at > NOW();
$$;

-- =====================================================
-- FUNCTION: get_user_story_views
-- =====================================================
-- Get list of user IDs who have viewed a specific story
--
-- Usage:
-- SELECT * FROM get_user_story_views('story_id'::uuid);

CREATE OR REPLACE FUNCTION get_user_story_views(story_id UUID)
RETURNS TABLE(
  viewer_id UUID,
  username TEXT,
  viewed_at TIMESTAMP WITH TIME ZONE
)
LANGUAGE SQL
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    v.viewer_id,
    p.username,
    v.viewed_at
  FROM story_views v
  LEFT JOIN profiles p ON p.id = v.viewer_id
  WHERE v.story_id = story_id
  ORDER BY v.viewed_at DESC;
$$;

-- =====================================================
-- FUNCTION: get_story_rings
-- =====================================================
-- Get story ring data for all users' stories (relative to current user)
-- 
-- For own stories: always returns seen_stories = total_stories
-- For other users: returns actual view count
--
-- Returns:
-- - user_id: UUID of story owner
-- - total_stories: Count of active stories
-- - seen_stories: Count of stories viewed by current user
--
-- Usage:
-- SELECT * FROM get_story_rings('current_user_id'::uuid);

CREATE OR REPLACE FUNCTION get_story_rings(current_user_id UUID)
RETURNS TABLE(
  user_id UUID,
  total_stories BIGINT,
  seen_stories BIGINT
)
LANGUAGE SQL
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    s.user_id,
    COUNT(DISTINCT s.id)::BIGINT as total_stories,
    CASE
      -- ✅ Own stories: set seen_stories = 0 so they show YELLOW (new, unseen by others)
      WHEN s.user_id = current_user_id THEN 0::BIGINT
      -- Other users' stories: count actual views by current user
      ELSE COUNT(DISTINCT v.story_id)::BIGINT
    END as seen_stories
  FROM stories s
  LEFT JOIN story_views v
    ON v.story_id = s.id
    AND v.viewer_id = current_user_id
  WHERE s.expires_at > NOW()
  GROUP BY s.user_id;
$$;

-- =====================================================
-- INDEXES for story_views
-- =====================================================
CREATE INDEX IF NOT EXISTS idx_story_views_story_id ON story_views(story_id);
CREATE INDEX IF NOT EXISTS idx_story_views_viewer_id ON story_views(viewer_id);
CREATE INDEX IF NOT EXISTS idx_story_views_story_viewer ON story_views(story_id, viewer_id);
CREATE INDEX IF NOT EXISTS idx_story_views_viewed_at ON story_views(viewed_at DESC);
