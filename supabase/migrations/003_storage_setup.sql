-- =====================================================
-- INDIA GRAM - STORAGE BUCKETS SETUP
-- =====================================================
-- This migration creates storage buckets and policies
-- for media files (profile photos, posts, videos, thumbnails, reels)
-- =====================================================

-- =====================================================
-- CREATE STORAGE BUCKETS
-- =====================================================

-- Profile photos bucket (public)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
    'profile-photos',
    'profile-photos',
    true,
    5242880, -- 5MB limit
    ARRAY['image/jpeg', 'image/png', 'image/webp', 'image/gif']
)
ON CONFLICT (id) DO NOTHING;

-- Post images bucket (public)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
    'post-images',
    'post-images',
    true,
    10485760, -- 10MB limit
    ARRAY['image/jpeg', 'image/png', 'image/webp', 'image/gif']
)
ON CONFLICT (id) DO NOTHING;

-- Post videos bucket (public)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
    'post-videos',
    'post-videos',
    true,
    104857600, -- 100MB limit
    ARRAY['video/mp4', 'video/quicktime', 'video/x-msvideo', 'video/webm']
)
ON CONFLICT (id) DO NOTHING;

-- Reels bucket (public) - For Instagram-style short videos
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
    'reels',
    'reels',
    true,
    524288000, -- 500MB limit for reels
    ARRAY['video/mp4', 'video/quicktime', 'video/x-msvideo', 'video/webm']
)
ON CONFLICT (id) DO NOTHING;

-- Thumbnails bucket (public)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
    'thumbnails',
    'thumbnails',
    true,
    2097152, -- 2MB limit
    ARRAY['image/jpeg', 'image/png', 'image/webp']
)
ON CONFLICT (id) DO NOTHING;

-- =====================================================
-- STORAGE POLICIES - PROFILE PHOTOS
-- =====================================================

-- Public read access for profile photos
CREATE POLICY "Profile photos are publicly accessible"
    ON storage.objects
    FOR SELECT
    USING (bucket_id = 'profile-photos');

-- Authenticated users can upload profile photos
CREATE POLICY "Authenticated users can upload profile photos"
    ON storage.objects
    FOR INSERT
    WITH CHECK (
        bucket_id = 'profile-photos' 
        AND auth.role() = 'authenticated'
    );

-- Users can update their own profile photos
CREATE POLICY "Users can update their own profile photos"
    ON storage.objects
    FOR UPDATE
    USING (
        bucket_id = 'profile-photos' 
        AND auth.uid()::text = (storage.foldername(name))[1]
    )
    WITH CHECK (
        bucket_id = 'profile-photos' 
        AND auth.uid()::text = (storage.foldername(name))[1]
    );

-- Users can delete their own profile photos
CREATE POLICY "Users can delete their own profile photos"
    ON storage.objects
    FOR DELETE
    USING (
        bucket_id = 'profile-photos' 
        AND auth.uid()::text = (storage.foldername(name))[1]
    );

-- =====================================================
-- STORAGE POLICIES - POST IMAGES
-- =====================================================

-- Public read access for post images
CREATE POLICY "Post images are publicly accessible"
    ON storage.objects
    FOR SELECT
    USING (bucket_id = 'post-images');

-- Authenticated users can upload post images
CREATE POLICY "Authenticated users can upload post images"
    ON storage.objects
    FOR INSERT
    WITH CHECK (
        bucket_id = 'post-images' 
        AND auth.role() = 'authenticated'
    );

-- Users can update their own post images
CREATE POLICY "Users can update their own post images"
    ON storage.objects
    FOR UPDATE
    USING (
        bucket_id = 'post-images' 
        AND auth.uid()::text = (storage.foldername(name))[1]
    )
    WITH CHECK (
        bucket_id = 'post-images' 
        AND auth.uid()::text = (storage.foldername(name))[1]
    );

-- Users can delete their own post images
CREATE POLICY "Users can delete their own post images"
    ON storage.objects
    FOR DELETE
    USING (
        bucket_id = 'post-images' 
        AND auth.uid()::text = (storage.foldername(name))[1]
    );

-- =====================================================
-- STORAGE POLICIES - POST VIDEOS
-- =====================================================

-- Public read access for post videos
CREATE POLICY "Post videos are publicly accessible"
    ON storage.objects
    FOR SELECT
    USING (bucket_id = 'post-videos');

-- Authenticated users can upload post videos
CREATE POLICY "Authenticated users can upload post videos"
    ON storage.objects
    FOR INSERT
    WITH CHECK (
        bucket_id = 'post-videos' 
        AND auth.role() = 'authenticated'
    );

-- Users can update their own post videos
CREATE POLICY "Users can update their own post videos"
    ON storage.objects
    FOR UPDATE
    USING (
        bucket_id = 'post-videos' 
        AND auth.uid()::text = (storage.foldername(name))[1]
    )
    WITH CHECK (
        bucket_id = 'post-videos' 
        AND auth.uid()::text = (storage.foldername(name))[1]
    );

-- Users can delete their own post videos
CREATE POLICY "Users can delete their own post videos"
    ON storage.objects
    FOR DELETE
    USING (
        bucket_id = 'post-videos' 
        AND auth.uid()::text = (storage.foldername(name))[1]
    );

-- =====================================================
-- STORAGE POLICIES - THUMBNAILS
-- =====================================================

-- Public read access for thumbnails
CREATE POLICY "Thumbnails are publicly accessible"
    ON storage.objects
    FOR SELECT
    USING (bucket_id = 'thumbnails');

-- Authenticated users can upload thumbnails
CREATE POLICY "Authenticated users can upload thumbnails"
    ON storage.objects
    FOR INSERT
    WITH CHECK (
        bucket_id = 'thumbnails' 
        AND auth.role() = 'authenticated'
    );

-- Users can update their own thumbnails
CREATE POLICY "Users can update their own thumbnails"
    ON storage.objects
    FOR UPDATE
    USING (
        bucket_id = 'thumbnails' 
        AND auth.uid()::text = (storage.foldername(name))[1]
    )
    WITH CHECK (
        bucket_id = 'thumbnails' 
        AND auth.uid()::text = (storage.foldername(name))[1]
    );

-- Users can delete their own thumbnails
CREATE POLICY "Users can delete their own thumbnails"
    ON storage.objects
    FOR DELETE
    USING (
        bucket_id = 'thumbnails' 
        AND auth.uid()::text = (storage.foldername(name))[1]
    );

-- =====================================================
-- STORAGE POLICIES - REELS (for video creation)
-- =====================================================

-- Public read access for reels
CREATE POLICY "Reels are publicly accessible"
    ON storage.objects
    FOR SELECT
    USING (bucket_id = 'reels');

-- Authenticated users can upload reels
CREATE POLICY "Authenticated users can upload reels"
    ON storage.objects
    FOR INSERT
    WITH CHECK (
        bucket_id = 'reels' 
        AND auth.role() = 'authenticated'
    );

-- Users can update their own reels
CREATE POLICY "Users can update their own reels"
    ON storage.objects
    FOR UPDATE
    USING (
        bucket_id = 'reels' 
        AND auth.uid()::text = (storage.foldername(name))[1]
    )
    WITH CHECK (
        bucket_id = 'reels' 
        AND auth.uid()::text = (storage.foldername(name))[1]
    );

-- Users can delete their own reels
CREATE POLICY "Users can delete their own reels"
    ON storage.objects
    FOR DELETE
    USING (
        bucket_id = 'reels' 
        AND auth.uid()::text = (storage.foldername(name))[1]
    );

-- =====================================================
-- HELPER FUNCTIONS FOR STORAGE
-- =====================================================

-- Function to get storage URL for a file
CREATE OR REPLACE FUNCTION get_storage_url(bucket_name TEXT, file_path TEXT)
RETURNS TEXT AS $$
DECLARE
    base_url TEXT;
BEGIN
    -- Get the Supabase project URL from settings
    SELECT value INTO base_url 
    FROM pg_settings 
    WHERE name = 'app.settings.supabase_url';
    
    -- If not found, return a placeholder
    IF base_url IS NULL THEN
        base_url := 'https://your-project.supabase.co';
    END IF;
    
    RETURN base_url || '/storage/v1/object/public/' || bucket_name || '/' || file_path;
END;
$$ LANGUAGE plpgsql;

-- =====================================================
-- COMMENTS
-- =====================================================
-- Storage buckets and policies created successfully
-- Buckets: profile-photos, post-images, post-videos, reels, thumbnails
-- All buckets have public read and authenticated write access
-- Next: Run 004_feed_functions.sql to create feed query functions
