# 📱 Story Upload - Complete Guide

## Current Status ✅
- **Upload Code**: Fixed with provider refresh mechanism
- **App**: Running on Android device
- **Issue**: Stories not visible in home feed due to RLS policy blocking reads

## What's Working
1. ✅ Story upload to storage works
2. ✅ Database record insertion works (sometimes)
3. ✅ Story shows in profile when you tap it
4. ✅ Code now auto-refreshes stories after upload

## What Needs Fixing
❌ **RLS Policies** - Row-Level Security blocking uploads & reads

## Step-by-Step Fix

### 1. Go to Supabase Console
Visit: https://app.supabase.com
- Select your project
- Go to **Storage** → **Buckets**

### 2. Fix Storage Bucket Policies

**Click on "stories" bucket → Policies tab**

#### Create Policy 1: Allow Upload
Click **"New Policy"** → Choose **"For INSERT"**

```sql
-- Paste this SQL:
CREATE POLICY "Allow authenticated upload"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'stories');
```

Click **Review** → **Save Policy**

#### Create Policy 2: Allow Public Read
Click **"New Policy"** → Choose **"For SELECT"**

```sql
CREATE POLICY "Allow public read"
ON storage.objects
FOR SELECT
USING (bucket_id = 'stories');
```

Click **Review** → **Save Policy**

### 3. Fix Database Table Policies

Go to **SQL Editor** (left sidebar)

#### Run this SQL:

```sql
-- Drop old policies if they exist
DROP POLICY IF EXISTS "Enable insert for authenticated users" ON public.stories;
DROP POLICY IF EXISTS "Enable read access for all users" ON public.stories;
DROP POLICY IF EXISTS "Enable delete for own stories" ON public.stories;

-- Create new policies
CREATE POLICY "Enable insert for authenticated users"
ON public.stories
FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "Enable read access for all users"
ON public.stories
FOR SELECT
USING (true);

CREATE POLICY "Enable delete for own stories"
ON public.stories
FOR DELETE
TO authenticated
USING (auth.uid() = user_id);
```

Click **Run** (Ctrl+Enter)

### 4. Test the Upload

1. **Close and reopen the Flutter app** (or hot reload)
2. Go to **Home Feed**
3. Tap **"+" in stories bar**
4. Select a **photo** from gallery
5. **Wait** for upload to complete
6. Your story should now appear in:
   - ✅ **Stories bar** (at the top with your profile pic)
   - ✅ **Visible to yourself**
   - ✅ Can tap to view with full-screen viewer

## Expected Behavior (Like Instagram)

### Before Upload:
```
[+] Your story
[😊] User 2
[😎] User 3
```

### After Your Upload:
```
[😊] YOUR PROFILE  ← Shows your stories here!
[😊] User 2
[😎] User 3
```

When you tap your profile picture:
- Shows a **PageView** with all your stories
- Auto-advances after 5 seconds
- Shows progress bars at top
- Tap left/right to navigate

## If Still Not Working

Check the **Flutter console logs** for messages like:
- `📤 Uploading story...` → Upload started
- `✅ File uploaded successfully` → Storage OK
- `📝 Attempting to save story metadata...` → DB insert
- `❌ Story upload error:` → Error message

If you see `StorageException: new row violates row-level security policy`:
- The RLS policy didn't get created properly
- Go back to **Supabase Console** → **Storage** → **Policies**
- Make sure both policies (INSERT and SELECT) are created
- Verify the policy names in the list

## Database Schema Requirement

Your `stories` table must have:

```sql
CREATE TABLE stories (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id),
  media_url TEXT NOT NULL,
  media_type TEXT NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  expires_at TIMESTAMP WITH TIME ZONE,
  CONSTRAINT stories_user_id_fk FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE
);
```

Enable RLS:
```sql
ALTER TABLE stories ENABLE ROW LEVEL SECURITY;
```

## Code Updated ✅

**File**: `lib/widgets/story_upload_sheet.dart`
- Changed from `StatefulWidget` to `ConsumerStatefulWidget`
- Added import for Riverpod
- Added `ref.refresh(storiesByUserProvider)` after upload
- Stories bar now auto-refreshes when new story is uploaded

This ensures that after you upload, the home screen stories bar immediately shows your new story!

