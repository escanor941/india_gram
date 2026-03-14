-- =====================================================
-- STORY PRIVACY FIX
-- =====================================================
-- Enforces story visibility by account privacy + approved follow status.
-- Also restricts story view list visibility to story owners.

-- =====================================================
-- STORIES RLS (SELECT)
-- =====================================================
DROP POLICY IF EXISTS "Stories are viewable by everyone" ON stories;

CREATE POLICY "Stories visibility by privacy and follow status"
    ON stories
    FOR SELECT
    USING (
        -- Always allow users to view their own stories.
        auth.uid() = user_id
        OR
        -- Public account stories are viewable by signed-in users.
        EXISTS (
            SELECT 1
            FROM profiles p
            WHERE p.id = stories.user_id
              AND COALESCE(p.is_private, FALSE) = FALSE
        )
        OR
        -- Private account stories are viewable by approved followers.
        EXISTS (
            SELECT 1
            FROM followers f
            WHERE f.follower_id = auth.uid()
              AND f.following_id = stories.user_id
              AND f.status = 'approved'
        )
    );

-- =====================================================
-- STORY_VIEWS RLS (SELECT)
-- =====================================================
DROP POLICY IF EXISTS "Story views are viewable by everyone" ON story_views;

CREATE POLICY "Story views visible to owner or viewer"
    ON story_views
    FOR SELECT
    USING (
        -- A viewer can always read their own view row.
        viewer_id = auth.uid()
        OR
        -- Story owner can read all views on their own story.
        EXISTS (
            SELECT 1
            FROM stories s
            WHERE s.id = story_views.story_id
              AND s.user_id = auth.uid()
        )
    );

-- =====================================================
-- RPC: get_story_status
-- =====================================================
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
    AND (
      s.user_id = auth.uid()
      OR EXISTS (
        SELECT 1
        FROM profiles p
        WHERE p.id = s.user_id
          AND COALESCE(p.is_private, FALSE) = FALSE
      )
      OR EXISTS (
        SELECT 1
        FROM followers f
        WHERE f.follower_id = auth.uid()
          AND f.following_id = s.user_id
          AND f.status = 'approved'
      )
    )
  GROUP BY s.user_id;
$$;

-- =====================================================
-- RPC: has_unseen_stories
-- =====================================================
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
    AND s.expires_at > NOW()
    AND (
      s.user_id = auth.uid()
      OR EXISTS (
        SELECT 1
        FROM profiles p
        WHERE p.id = s.user_id
          AND COALESCE(p.is_private, FALSE) = FALSE
      )
      OR EXISTS (
        SELECT 1
        FROM followers f
        WHERE f.follower_id = auth.uid()
          AND f.following_id = s.user_id
          AND f.status = 'approved'
      )
    );
$$;

-- =====================================================
-- RPC: get_user_story_views
-- =====================================================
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
    -- Only the story owner can list all viewers.
    AND EXISTS (
      SELECT 1
      FROM stories s
      WHERE s.id = story_id
        AND s.user_id = auth.uid()
    )
  ORDER BY v.viewed_at DESC;
$$;

-- =====================================================
-- RPC: get_story_rings
-- =====================================================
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
      WHEN s.user_id = current_user_id THEN 0::BIGINT
      ELSE COUNT(DISTINCT v.story_id)::BIGINT
    END as seen_stories
  FROM stories s
  LEFT JOIN story_views v
    ON v.story_id = s.id
    AND v.viewer_id = current_user_id
  WHERE s.expires_at > NOW()
    AND (
      s.user_id = current_user_id
      OR EXISTS (
        SELECT 1
        FROM profiles p
        WHERE p.id = s.user_id
          AND COALESCE(p.is_private, FALSE) = FALSE
      )
      OR EXISTS (
        SELECT 1
        FROM followers f
        WHERE f.follower_id = current_user_id
          AND f.following_id = s.user_id
          AND f.status = 'approved'
      )
    )
  GROUP BY s.user_id;
$$;
