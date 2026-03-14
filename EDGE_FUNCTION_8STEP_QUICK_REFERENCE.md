# 8-STEP ARCHITECTURE - QUICK REFERENCE

## The 8 Steps Explained

### CLIENT SIDE (Flutter)

**STEP 1:** ✅ User picks video file
- No processing on client

**STEP 2:** 📤 Upload raw video to `raw-reels` bucket
- ANY format accepted (HEVC, PRORES, etc.)
- No wait for playback
- ~10 MB/min of video

**STEP 6:** ⚙️ Call Edge Function to transcode
- `supabase.functions.invoke('process_reel')`
- Pass: rawPath, profileId
- Wait for response (2-5 min)

**STEP 7:** 💾 Save processed video URL to database
- Get public URL from `reels` bucket
- Insert into posts table
- post_type = 'video'

**STEP 8:** ▶️ Play video
- VideoPlayerController.networkUrl()
- Works on web + mobile

---

### SERVER SIDE (Supabase)

**STEP 3:** 📥 Download raw video
- From `raw-reels` bucket

**STEP 4:** ⚙️ Transcode with FFmpeg
```bash
ffmpeg -i input.mp4 \
  -c:v libx264      # H.264 codec
  -preset fast      # Speed vs quality
  -c:a aac          # AAC audio codec
  -movflags faststart  # Required for web!
  output.mp4
```

**STEP 5:** 📤 Upload processed video
- To `reels` bucket
- MIME type: video/mp4

---

## Files Changed

### Flutter
- `lib/screens/create/create_reel_screen.dart`
  - Changed `_shareReel()` method
  - Now uploads raw → calls function → saves URL

### Server
- `supabase/functions/process_reel/index.ts`
  - NEW: Edge Function with FFmpeg

### Documentation
- `EDGE_FUNCTION_8STEP_SETUP.md` - Full setup guide
- `EDGE_FUNCTION_8STEP_QUICK_REFERENCE.md` - This file

---

## Deployment Command

```bash
cd c:\indiagravscode\1\india_gram
supabase functions deploy process_reel
```

---

## Video Quality Settings

Current: `-preset fast`

| Preset | Speed | Quality | File Size |
|--------|-------|---------|-----------|
| ultrafast | Very fast | Lowest | Largest |
| superfast | Fast | Low | Large |
| veryfast | Medium | Medium | Medium |
| **faster** | **Normal** | **Good** | **Good** |
| **fast** | **Slightly slow** | **Very good** | **Small** |
| medium | Slow | Excellent | Smaller |
| slow | Very slow | Best | Smallest |

---

## Required Storage Buckets

| Bucket | Purpose | Keep? |
|--------|---------|-------|
| `raw-reels` | Raw uploads from clients | Optional (cleanup after processing) |
| `reels` | Final processed videos | ✅ Keep forever |

---

## Database Schema (No Changes Needed!)

```sql
posts table:
- media_url: stores public URL from reels bucket
- post_type: set to 'video' for reels
- Everything else: same as before
```

---

## Expected Timeline

1. User picks video: ~1 second
2. Upload to raw-reels: ~30 sec - 2 min (depends on video size)
3. Function invocation + FFmpeg transcode: ~2-5 min (depends on video length)
4. Database insert: ~1 second
5. **Total: 2.5 - 7 minutes** (most time is FFmpeg processing)

---

## Console Output (When Successful)

```
📤 [STEP 2] Uploading raw video to raw-reels bucket...
✅ [STEP 2] Raw video uploaded successfully

⚙️ [STEP 6] Invoking Edge Function (process_reel)...
✅ [STEP 6] Function invoked successfully

📍 [STEP 7] Getting public URL...
✅ [STEP 7] Video URL: https://...

💾 [STEP 7] Saving reel to database...
✅ [STEP 7] Reel saved to database

🎉 8-STEP Edge Function upload complete!
```

---

## What If Errors Happen?

### Function never completes
- FFmpeg timed out
- Video too long (> 5 min)
- Server resource limit hit

### Video won't play after upload
- FFmpeg failed to transcode
- Missing faststart flag
- Wrong MIME type

### Upload to raw-reels fails
- Bucket doesn't exist
- User not authenticated
- Network issue

---

## Key Advantages

✅ **Client doesn't do heavy work** - Just uploads raw video
✅ **Guaranteed output format** - FFmpeg always produces H.264 + AAC
✅ **Web playable** - faststart flag required for streaming
✅ **Consistent quality** - Same preset for all users
✅ **Scalable** - Server handles processing, not client
✅ **Works everywhere** - NetworkUrl player works on all platforms

---

## Next Enhancements (Optional)

1. Video length validation (reject videos > 10 min)
2. File size warning (alert if > 100 MB)
3. Progress indicator (show "Transcoding 45%...")
4. Retry logic (auto-retry failed function calls)
5. Cleanup task (delete raw video after processing)

---

**Status:** ✅ IMPLEMENTATION COMPLETE & READY FOR TESTING
