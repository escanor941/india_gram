# 8-STEP EDGE FUNCTION DEPLOYMENT CHECKLIST

## STEP-BY-STEP DEPLOYMENT

### ✅ PRE-DEPLOYMENT

- [ ] Supabase CLI installed: `supabase --version`
- [ ] You have Supabase project created
- [ ] You have project reference ID (from dashboard URL)
- [ ] You're logged in: `supabase projects list`

### ✅ STEP 1: LINK TO YOUR PROJECT

```bash
cd c:\indiagravscode\1\india_gram
supabase link --project-ref=YOUR_PROJECT_REF
```

**Get YOUR_PROJECT_REF from:**
https://app.supabase.com/project/**YOUR_PROJECT_REF**/

**Expected output:**
```
✓ Linked to project YOUR_PROJECT_REF
```

**If error:** Check CLI is logged in with `supabase login`

### ✅ STEP 2: CREATE STORAGE BUCKETS

Go to Supabase Dashboard:
1. Click **Storage** (left sidebar)
2. Click **Create New Bucket**
3. Create `raw-reels` (public)
4. Create `reels` (public)

**Bucket settings:**
- **Name:** `raw-reels` or `reels`
- **Visibility:** Public
- **File size limit:** 1000 MB (or adjust for your needs)

### ✅ STEP 3: DEPLOY EDGE FUNCTION

```bash
supabase functions deploy process_reel
```

**Expected output:**
```
✓ Function process_reel deployed successfully
  Deployed URL: https://YOUR_PROJECT.supabase.co/functions/v1/process_reel
```

**If error:** 
```bash
# Try with --no-verify-jwt
supabase functions deploy process_reel --no-verify-jwt

# Or check logs
supabase functions logs process_reel
```

### ✅ STEP 4: VERIFY FUNCTION EXISTS

Go to Supabase Dashboard:
1. Click **Edge Functions** (left sidebar)
2. You should see `process_reel` listed
3. Click it to see details and logs

### ✅ STEP 5: TEST FUNCTION (OPTIONAL)

```bash
supabase functions invoke process_reel \
  --body '{"rawPath":"test.mp4","profileId":"test-user"}'
```

**Expected response:**
```json
{
  "error": "Failed to download video: ..."
}
```

(Error is OK because we don't have a real test file - just verifying function runs)

---

## FLUTTER IMPLEMENTATION CHECK

- [x] `lib/screens/create/create_reel_screen.dart` updated
  - ✅ STEP 2: Upload to `raw-reels` bucket
  - ✅ STEP 6: Invoke `process_reel` function
  - ✅ STEP 7: Save processed URL to database

---

## TESTING THE COMPLETE FLOW

### 1. Start App
```bash
flutter run -d chrome
```

### 2. Create a Reel
- Tap **+** button
- Click **Start Creating**
- Select **Reel**
- Pick a video (any format!)
- Type a caption
- Click **Share**

### 3. Monitor Console
Open browser DevTools (F12 → Console) and watch for:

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

### 4. Verify Storage Buckets
Go to Supabase → Storage:
- [ ] New file in `raw-reels` bucket
- [ ] New file in `reels` bucket (processed video)

### 5. Check Feed
- [ ] Video appears in feed
- [ ] Video plays without errors

### 6. Check Function Logs
```bash
supabase functions logs process_reel
```

Should see:
```
🎬 Processing reel: raw/USER_ID/TIMESTAMP.mp4
📥 Downloading raw video from storage...
✅ Video downloaded successfully
⚙️ Transcoding video with FFmpeg...
✅ Transcoding complete
📤 Uploading processed video to reels bucket...
✅ Processed video uploaded: reels/USER_ID/TIMESTAMP.mp4
🎉 Reel processing complete!
```

---

## TROUBLESHOOTING

### Problem: "Function not found" error in Flutter

**Cause:** Function not deployed yet

**Solution:**
```bash
supabase functions deploy process_reel
supabase functions list  # Verify it appears
```

### Problem: Function times out

**Cause:** FFmpeg taking too long

**Solution:**
```dart
// In create_reel_screen.dart, increase timeout
.timeout(const Duration(minutes: 15), ...)  // Was 10, now 15
```

### Problem: "Raw video bucket doesn't exist"

**Cause:** Storage bucket `raw-reels` not created

**Solution:**
- Go to Supabase Dashboard → Storage
- Create `raw-reels` bucket manually
- Make it **public**

### Problem: "Function returned invalid response"

**Cause:** FFmpeg transcode failed

**Solution:**
```bash
# Check function logs
supabase functions logs process_reel

# Look for FFmpeg errors - might be:
# - FFmpeg not installed (shouldn't happen on Supabase)
# - Invalid video format
# - Out of disk space
```

### Problem: Video won't play after upload

**Cause:** Maybe missing `faststart` flag or MIME type issue

**Solution:**
- Check `reels` bucket for the file
- Verify file MIME type is `video/mp4`
- Check function code has `-movflags faststart`

---

## OPTIONAL: PRODUCTION ENHANCEMENTS

### 1. Cleanup Raw Videos After Processing

Add to Edge Function (after upload):
```typescript
// Delete raw video after successful processing
await supabase.storage.from('raw-reels').remove([rawPath]);
```

### 2. Add Video Validation

In Flutter before upload:
```dart
// Reject videos > 5 minutes
final info = await VideoCompress.getMediaInfo(widget.file.path);
if (info.duration! > 300) {  // 5 minutes
  throw Exception('Video must be under 5 minutes');
}
```

### 3. Progress Indicator

Replace "Processing..." with animated progress:
```dart
// Show progress dialog with timer
showDialog(context: context, builder: (_) => ProcessingDialog());

// Update every second as function processes
Timer.periodic(Duration(seconds: 1), (timer) {
  setState(() => processingSeconds++);
});
```

### 4. Retry Logic

Wrap function invocation:
```dart
int retries = 0;
while (retries < 3) {
  try {
    final response = await supabase.functions.invoke('process_reel', ...);
    break;
  } catch (e) {
    retries++;
    if (retries >= 3) rethrow;
    await Future.delayed(Duration(seconds: 5 * retries));
  }
}
```

---

## MONITORING & MAINTENANCE

### Weekly
- [ ] Check function logs for errors
- [ ] Verify videos are being created
- [ ] Monitor storage usage

### Monthly
- [ ] Check if raw-reels bucket needs cleanup
- [ ] Monitor function execution times
- [ ] Adjust FFmpeg preset if needed (quality vs speed)

### Quarterly
- [ ] Review video quality metrics
- [ ] Analyze user feedback on videos
- [ ] Plan for feature enhancements

---

## DEPLOYMENT COMPLETE ✅

When all checks are done:

1. **Verified:** Function deployed and accessible
2. **Verified:** Storage buckets exist (raw-reels, reels)
3. **Verified:** Flutter code updated to use new flow
4. **Verified:** Tested end-to-end with real reel upload
5. **Verified:** Video appears in feed and plays

**Status:** Ready for production! 🚀

---

## QUICK REFERENCE COMMANDS

```bash
# Deploy function
supabase functions deploy process_reel

# View function logs
supabase functions logs process_reel

# List all functions
supabase functions list

# Invoke function manually (test)
supabase functions invoke process_reel \
  --body '{"rawPath":"test.mp4","profileId":"test"}'

# Remove function (if needed)
supabase functions delete process_reel

# Start local development (optional)
supabase start
supabase functions serve
```

---

**Deployment Date:** _______________

**Deployed By:** _______________

**Notes:** 
_______________________________________________
_______________________________________________

