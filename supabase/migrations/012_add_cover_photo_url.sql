-- =====================================================
-- ADD COVER PHOTO TO PROFILES
-- =====================================================
-- Enables large profile header background image uploads

ALTER TABLE profiles
ADD COLUMN IF NOT EXISTS cover_photo_url TEXT;

-- Optional index for future querying/filtering by cover usage
CREATE INDEX IF NOT EXISTS idx_profiles_cover_photo_url
ON profiles(cover_photo_url)
WHERE cover_photo_url IS NOT NULL;
