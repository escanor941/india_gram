-- =====================================================
-- ENSURE POSTS REEL METADATA COLUMNS EXIST
-- =====================================================
-- Fixes environments where schema drift left posts without reel columns
-- (notably aspect_ratio), causing PostgREST schema cache errors.

ALTER TABLE posts
ADD COLUMN IF NOT EXISTS aspect_ratio DECIMAL(5,3) DEFAULT 0.562;

ALTER TABLE posts
ADD COLUMN IF NOT EXISTS duration INTEGER;

ALTER TABLE posts
ADD COLUMN IF NOT EXISTS thumb_offset INTEGER;

-- Backfill NULL aspect ratios for existing rows.
UPDATE posts
SET aspect_ratio = 0.562
WHERE aspect_ratio IS NULL;
