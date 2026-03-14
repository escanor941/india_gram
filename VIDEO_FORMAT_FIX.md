# 🎥 VIDEO FORMAT ERROR FIX

## Error Message You're Seeing

```
❌ Only MP4 videos with H.264 codec are supported
Please use H.264 codec
```

OR

```
MEDIA_ERR_SRC_NOT_SUPPORTED
Format error, The video has been found to be unsuitable
```

---

## What This Means

Your video file is **NOT** compatible. Browsers can ONLY play videos with:
- **Container:** MP4 (.mp4)
- **Video Codec:** H.264 (AVC)
- **Audio Codec:** AAC

**Common unsupported formats:**
- ❌ MOV files (iPhone videos)
- ❌ HEVC/H.265 codec (Mac/new iPhone)
- ❌ MKV files
- ❌ AVI files
- ❌ QuickTime format

---

## ✅ How to Fix It

### Option 1: Online Converter (Easiest, 2 minutes)

1. Go to: **https://convertio.co/**
2. Click "Select Files" → Pick your video
3. Select **MP4** from right dropdown
4. Click **"Convert"**
5. Download converted video
6. **Test in app** ✅

### Option 2: FFmpeg Command (Free, 5 minutes)

**On Windows/Mac/Linux:**

```bash
ffmpeg -i yourfile.mov -c:v libx264 -c:a aac -q:v 5 output.mp4
```

Replace `yourfile.mov` with your actual file name.

Result: `output.mp4` (ready to upload)

### Option 3: iPhone Export (Built-in, 2 minutes)

If video is from iPhone:

1. Open Photos app
2. Select video
3. Click **"Share"**
4. Select **"Save Video"**
5. Choose **"Most Compatible"** format
6. Saves as MP4 ✅

### Option 4: Mac iMovie (Built-in, 3 minutes)

1. Open **iMovie**
2. Import your video
3. File → **Share** → **File**
4. Select **MP4** format
5. Click **Save**
6. Done ✅

---

## How to Check Your Video Codec

Before uploading, verify it's H.264:

### Method 1: Online (Easiest)
1. Go to: **https://www.mediainfo.online/**
2. Upload your video
3. Look for these lines:
   ```
   Video Format: AVC or H.264  ← GOOD
   Audio Format: AAC           ← GOOD
   ```
   OR:
   ```
   Video Format: HEVC or H.265 ← BAD! Convert it
   ```

### Method 2: Desktop
1. Download **MediaInfo**: https://mediaarea.net/en/MediaInfo/Download
2. Open your MP4 file
3. Look at "Video codec" and "Audio codec"
4. Should show:
   - Video: **AVC** or **H.264** ✅
   - Audio: **AAC** ✅

---

## Quick Test Steps

1. **Get MP4 with H.264 codec** (use options above)
2. **Open app** (should still be running)
3. **Click "+" button** to create reel
4. **Select your MP4 video**
5. **Look at error message** or see preview
6. **If still see error** → Format is wrong, convert again
7. **If no error** → Format is correct! ✅

---

## Why This Matters

**Unsupported Video:**
```
Video in HEVC format
    ↓
Browser can't read it
    ↓
Shows error: "Format Not Supported"
    ↓
Won't upload OR uploads but won't play
```

**Supported Video:**
```
Video in H.264 format
    ↓
Browser can read it
    ↓
No errors
    ↓
Uploads and plays perfectly ✅
```

---

## File Size Tips

Once converted to H.264 MP4:
- **Good:** Under 20MB
- **Acceptable:** 20-50MB
- **May fail:** Over 50MB

**If too large:**
1. Use online converter with quality slider
2. Set to 720p instead of 1080p
3. Result: Smaller file + same playback quality

---

## After Conversion

Once you have a proper H.264 MP4 file:

1. ✅ Open app
2. ✅ Create Reel
3. ✅ Select MP4 file
4. ✅ Should show NO ERROR
5. ✅ Add caption
6. ✅ Click "Share"
7. ✅ See "Reel shared successfully!" ✅

---

## Common Issues

### "Still getting format error after conversion"
→ Online converter didn't work properly  
→ Try different converter or use FFmpeg

### "File too large after conversion"
→ Use converter's quality slider  
→ Or use FFmpeg with lower bitrate:
```
ffmpeg -i input.mov -c:v libx264 -c:a aac -b:v 2000k output.mp4
```

### "Don't know if my video is H.264"
→ Use https://www.mediainfo.online/  
→ Upload your video  
→ Look for "H.264" or "AVC"

---

## Video Specs

**Perfect video for upload:**
- Container: **MP4** (.mp4)
- Video Codec: **H.264** (AVC)
- Audio Codec: **AAC**
- Resolution: **1080p** or smaller
- Size: **Under 20MB** (ideally)
- Frame rate: **30 fps** (any fps works)

---

## Still Not Working?

1. **Open browser DevTools:** Press F12
2. **Go to Console tab**
3. **Look for error messages**
4. **Check if it says:**
   - `MEDIA_ERR_SRC_NOT_SUPPORTED` → Wrong codec (convert again)
   - `403 Forbidden` → RLS policy not set (see other guide)
   - `Upload timeout` → File too large (compress it)

---

## Next Steps

1. ✅ Use one of the 4 conversion options above
2. ✅ Verify with MediaInfo.online
3. ✅ Test in app
4. ✅ Upload video

**You'll have it working in 5 minutes!** 🚀
