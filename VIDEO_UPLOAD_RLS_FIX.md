# 🔐 VIDEO UPLOAD RLS POLICY FIX

**Problem:** 
```
❌ StorageException: new row violates row-level security policy (403)
```

**Root Cause:** 
Supabase storage bucket `reels` missing RLS policy to allow uploads.

---

## 🔧 FIX (2 MINUTES)

### Step 1: Go to Supabase Dashboard
```
https://app.supabase.com → Your Project → Storage
```

### Step 2: Click "Policies" button on `reels` bucket
- If no policies exist, you'll see "No policies yet"

### Step 3: Create Upload Policy
Click **"New Policy"** → **"For inserts"**

```sql
CREATE POLICY "Users can upload their own reels"
ON storage.objects FOR INSERT
WITH CHECK (
  bucket_id = 'reels' 
  AND (storage.foldername(name))[1] = auth.uid()::text
);
```

**What this does:**
- ✅ Allows INSERT into `reels` bucket
- ✅ Only if folder name matches user ID
- ✅ File path: `reels/{userId}/filename.mp4`

### Step 4: Create Read Policy (Optional but recommended)
```sql
CREATE POLICY "Anyone can view reels"
ON storage.objects FOR SELECT
USING (bucket_id = 'reels');
```

### Step 5: Create Delete Policy (For cleanup)
```sql
CREATE POLICY "Users can delete their own reels"
ON storage.objects FOR DELETE
USING (
  bucket_id = 'reels'
  AND (storage.foldername(name))[1] = auth.uid()::text
);
```

---

## ✅ VERIFY

After adding policies:

1. Go back to app
2. **Refresh page** (Ctrl+R)
3. Try uploading reel again
4. Should work without 403 error!

---

## 📝 FILE PATH FORMAT

The code uses:
```
reels/{userId}/{userId}_{timestamp}.mp4

Example: reels/550e8400-e29b-41d4-a716/550e8400-e29b-41d4-a716_1705846234567.mp4
```

This matches the RLS policy requirement:
```
(storage.foldername(name))[1] = auth.uid()::text
        ↑                    ↑
    Gets first folder     Gets first folder
    from path             which is userId
```

---

## 🚀 AFTER FIX

Video upload will:
1. ✅ Read bytes (2.17MB)
2. ✅ Create file path: `reels/{userId}/{filename}.mp4`
3. ✅ Upload to storage (RLS allows it now)
4. ✅ Get public URL
5. ✅ Insert into posts table
6. ✅ Show success message

---

**Status:** RLS Policy Missing  
**Fix Time:** 2 minutes  
**Difficulty:** Easy  

**Do this now and video upload will work!** 🎬
