# 🧪 VIDEO UPLOAD TESTING GUIDE

## Quick Test (5 minutes)

### Before You Start
- [ ] Supabase RLS policy added to 'reels' bucket
- [ ] MP4 video file ready (H.264 codec)
- [ ] App running in Chrome
- [ ] Logged in to the app

### Test Steps

#### 1. Click Create (+) Button
- Look for the floating action button or menu
- Click "New Reel" or video upload option

#### 2. Select Video
- Click "Select Video"
- Choose your MP4 file
- Video preview should appear

#### 3. Check Format Validation
**Expected:**
- ✅ Video plays in preview (if supported)
- ✅ No error message yet

**If you see error:**
```
❌ Only MP4 videos with H.264 codec are supported
```
→ Your video has wrong codec. See "Video Conversion" section below.

#### 4. Add Caption (Optional)
- Type any caption you want
- Or leave blank

#### 5. Click "Share" Button
- Button shows loading spinner (2-10 seconds)
- Wait for completion

#### 6. Success Check
**Look for ONE of these:**

✅ **SUCCESS MESSAGE:**
```
✅ Reel shared successfully!
```
Then app goes back to previous screen.

❌ **ERROR MESSAGES YOU MIGHT SEE:**

**Error 1:**
```
Failed to share reel:
StorageException: new row violates row-level security policy
```
→ RLS policy not added to Supabase. See setup guide.

**Error 2:**
```
Failed to share reel:
Only MP4 videos are supported. Selected: video/quicktime
```
→ Video format is wrong. Convert to MP4 H.264.

**Error 3:**
```
Failed to share reel:
Upload timeout - video file may be too large
```
→ File too large. Compress video or upload smaller file.

#### 7. Verify in Feed
- Go back to Home feed
- Look for your video in the feed
- Tap on it to play
- Should play without errors

---

## Video Conversion Guide

### Option 1: Online Converter (Easiest)

1. Go to https://convertio.co/
2. Upload your video
3. Select "MP4" as output format
4. Click "Convert"
5. Download converted video
6. Test upload in app

**Time:** 2-5 minutes
**Cost:** Free (small files)

### Option 2: FFmpeg (Desktop, Free)

1. Download FFmpeg: https://ffmpeg.org/download.html
2. Install it
3. Open Command Prompt / Terminal
4. Run this command:
```
ffmpeg -i yourfile.mov -c:v libx264 -c:a aac -q:v 5 output.mp4
```
5. Replace `yourfile.mov` with your file
6. Test output.mp4 in app

**Time:** 5-15 minutes (includes download/install)
**Cost:** Free

### Option 3: Mac iMovie (If on Mac)

1. Open iMovie
2. Import your video
3. File → Share → File
4. Choose MP4 format
5. Click Save
6. Test in app

**Time:** 3-5 minutes
**Cost:** Free (built-in on Mac)

### Option 4: Windows Photos App (If on Windows)

1. Open Photos app
2. Import your video
3. Click the three dots (...)
4. Select "Trim video" or "Edit"
5. Once done, export as MP4
6. Test in app

**Time:** 3-5 minutes
**Cost:** Free (built-in on Windows)

---

## Verifying Video Codec (Before Uploading)

### Check if Your Video is H.264

**Online Tool:**
1. Go to https://www.mediainfo.online/
2. Upload your video
3. Look for these exact lines:
   ```
   Video codec: AVC or H.264
   Audio codec: AAC
   ```
4. If you see "HEVC" or "H.265" → Video needs conversion

**Desktop Tool:**
1. Download MediaInfo: https://mediaarea.net/en/MediaInfo
2. Open your video file
3. Look for Video codec and Audio codec
4. Should show "AVC" or "H.264"

---

## Troubleshooting

### Problem 1: "Only MP4 videos with H.264 codec are supported"

**Root Cause:** Video uses HEVC codec (common on iPhone/Mac)

**Solution:**
1. Convert video using Option 1-4 above
2. Try again

**To prevent:** Export from iPhone as "Most Compatible" format

### Problem 2: "row-level security policy" Error

**Root Cause:** Supabase RLS policy not added

**Solution:**
1. Go to Supabase Dashboard
2. Navigate to Storage → reels bucket
3. Click "Policies" tab
4. Click "+ New policy"
5. Paste this policy:
```sql
CREATE POLICY "Users can upload their own reels"
ON storage.objects
FOR INSERT
WITH CHECK (
  bucket_id = 'reels' 
  AND (storage.foldername(name))[1] = auth.uid()::text
);
```
6. Click "Review" then "Save policy"
7. Try uploading again

### Problem 3: "Upload timeout"

**Root Cause:** Video file too large or internet slow

**Solution:**
1. Compress video to smaller size (< 20MB)
2. Or upload from faster internet
3. Try again

**To compress:**
- Use ffmpeg: `ffmpeg -i input.mp4 -s 1280x720 output.mp4`
- Or use online tool with quality slider

### Problem 4: Video Plays but Shows "Format Not Supported" Error Screen

**Root Cause:** Browser still detected unsupported format

**Solution:**
1. Clear browser cache
2. Close and reopen Chrome
3. Verify video is truly H.264 (use MediaInfo)
4. Re-upload

---

## Success Criteria Checklist

- [ ] Video selected without "format not supported" error
- [ ] Upload starts (loading spinner appears)
- [ ] Within 10 seconds, see "✅ Reel shared successfully!" message
- [ ] App returns to previous screen
- [ ] Video appears in home feed
- [ ] Video plays when tapped
- [ ] No red error screen during playback

---

## Debug Information (If Things Break)

If something goes wrong, check the browser console:

1. Open Chrome Developer Tools: **F12** or **Ctrl+Shift+I**
2. Click "Console" tab
3. Look for red errors with text like:
   - "MEDIA_ERR_" → Video format issue
   - "403" → RLS policy issue
   - "StorageException" → Upload issue
4. Copy the error
5. Show it to developer

**For developers:** Error messages from the app appear both in:
- Snackbar on app UI
- Browser DevTools Console (F12 → Console tab)

---

## Still Need Help?

✅ Check [VIDEO_UPLOAD_FIXES_COMPLETE.md](VIDEO_UPLOAD_FIXES_COMPLETE.md)
✅ Check [ERROR_DIAGNOSIS_VIDEO.md](ERROR_DIAGNOSIS_VIDEO.md)
✅ Check [SUPABASE_INTEGRATION_COMPLETE.md](SUPABASE_INTEGRATION_COMPLETE.md)

Everything you need is in those files!
