-- =====================================================
-- ADD REEL UPLOAD METADATA COLUMNS
-- =====================================================
-- Stores reel duration and smart-thumbnail offset for analytics/playback UX.

ALTER TABLE posts
ADD COLUMN IF NOT EXISTS duration INTEGER;

ALTER TABLE posts
ADD COLUMN IF NOT EXISTS thumb_offset INTEGER;

ALTER TABLE posts
ADD CONSTRAINT posts_duration_non_negative CHECK (duration IS NULL OR duration >= 0);

ALTER TABLE posts
ADD CONSTRAINT posts_thumb_offset_non_negative CHECK (thumb_offset IS NULL OR thumb_offset >= 0);
