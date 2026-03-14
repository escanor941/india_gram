# 📊 INSTAGRAM-LEVEL VIDEO UPLOAD - VISUAL ARCHITECTURE

## Complete Upload Pipeline

```
┌─────────────────────────────────────────────────────────────────┐
│                  USER SELECTS VIDEO                             │
│         (Camera recording or Gallery selection)                │
└──────────────────────┬──────────────────────────────────────────┘
                       │
                       ▼
     ┌─────────────────────────────────────────────┐
     │     VALIDATION & VERIFICATION               │
     ├─────────────────────────────────────────────┤
     │ ✓ File exists?                             │
     │ ✓ Is MP4 or convertible format?            │
     │ ✓ File has content?                        │
     └────────────┬────────────────────────────────┘
                  │
                  ▼
     ┌──────────────────────────────────────────────┐
     │ 🟢 STEP 1: RE-ENCODE VIDEO                 │
     ├──────────────────────────────────────────────┤
     │ Function: prepareVideoForWeb()              │
     │ Input: ANY video format                     │
     │ Process:                                    │
     │ • Detect current codec                     │
     │ • Re-encode to H.264 (if needed)           │
     │ • Re-encode audio to AAC (if needed)       │
     │ • Optimize quality (MediumQuality)         │
     │ Output: H.264 + AAC MP4                    │
     │ Timeout: 2 minutes max                     │
     │ Fallback: Use original if fails            │
     └────────────┬─────────────────────────────────┘
                  │
          Success │ Timeout │ Error
            ┌─────┴────┬──────┴─────┬────────┐
            │          │            │        │
            ▼          ▼            ▼        ▼
       [H.264]   [2min up]    [Error]   [Original]
            │          │            │        │
            └─────┬────┴──────┬─────┴────┬───┘
                  │           │          │
                  ▼           ▼          ▼
     ┌──────────────────────────────────────────────────┐
     │ ✓ File exists?                                  │
     │ ✓ File readable?                                │
     │ ✓ File has content (not empty)?                 │
     │ ✓ Bytes available?                              │
     └────────────┬─────────────────────────────────────┘
                  │
         Success  │ Failure
            ┌─────┴─────────┐
            │               │
            ▼               ▼
       Continue       Show Error
            │               │
            │               └──► [END - User sees error]
            │
            ▼
     ┌──────────────────────────────────────────────────┐
     │ 🟢 STEP 2: UPLOAD WITH CRITICAL MIME TYPE      │
     ├──────────────────────────────────────────────────┤
     │ supabase.storage                                │
     │   .from('reels')                                │
     │   .uploadBinary(                                │
     │     path: 'reels/{userId}/{timestamp}.mp4'     │
     │     bytes: videoBytes,                          │
     │     fileOptions: FileOptions(                  │
     │       contentType: 'video/mp4'  ← CRITICAL    │
     │       cacheControl: '3600'                      │
     │       upsert: false                             │
     │     )                                           │
     │   )                                             │
     │                                                 │
     │ Timeout: 5 minutes max                          │
     │ Size limit: ~100 MB (depends on internet)      │
     └────────────┬──────────────────────────────────────┘
                  │
         Success  │ Timeout         │ Error
            ┌─────┴────────┬────────┴──────┬──────┐
            │              │               │      │
            ▼              ▼               ▼      ▼
       Continue      [5min Error]  [Storage Error] [Generic Error]
            │              │               │      │
            │              └─ [All show: "Upload failed" to user]
            │
            ▼
     ┌──────────────────────────────────────────────────┐
     │ 🟢 STEP 3: GET PUBLIC URL FROM STORAGE          │
     ├──────────────────────────────────────────────────┤
     │ const videoUrl =                                │
     │   supabase.storage                              │
     │     .from('reels')                              │
     │     .getPublicUrl('reels/{path}/{file}.mp4')   │
     │                                                 │
     │ Result: https://...bucket.supabase.co/...      │
     └────────────┬──────────────────────────────────────┘
                  │
                  ▼
     ┌──────────────────────────────────────────────────┐
     │ 🟢 STEP 4: SETUP WEB-SAFE VIDEO PLAYER         │
     ├──────────────────────────────────────────────────┤
     │ if (!kIsWeb) {                                  │
     │   // Native: File-based player                 │
     │   controller = VideoPlayerController.file(     │
     │     File(originalPath)                         │
     │   )                                             │
     │ } else {                                        │
     │   // Web: MUST use networkUrl() ← CRITICAL    │
     │   controller = VideoPlayerController.networkUrl(
     │     Uri.parse(videoUrl)                        │
     │   )                                             │
     │ }                                               │
     │                                                 │
     │ Web fallback UI: Show play icon while loading  │
     └────────────┬──────────────────────────────────────┘
                  │
                  ▼
     ┌──────────────────────────────────────────────────┐
     │ 🟢 STEP 5: CREATE REEL RECORD IN DATABASE      │
     ├──────────────────────────────────────────────────┤
     │ supabase.from('posts').insert({                │
     │   user_id: currentUser.id,                      │
     │   media_url: videoUrl,    ← From STEP 3      │
     │   caption: userCaption,                        │
     │   post_type: 'video',                          │
     │   thumbnail_url: videoUrl,                     │
     │   created_at: now,                             │
     │ })                                              │
     │                                                 │
     │ Timeout: Standard DB timeout                   │
     └────────────┬──────────────────────────────────────┘
                  │
         Success  │ Failure
            ┌─────┴─────────┐
            │               │
            ▼               ▼
       Continue        [DB Error]
            │               │
            │               └──► [END - User sees error]
            │
            ▼
     ┌──────────────────────────────────────────────────┐
     │ 📱 REFRESH FEED & USER FEEDBACK                │
     ├──────────────────────────────────────────────────┤
     │ • Refresh feed via Riverpod                     │
     │ • Show snackbar: "✅ Reel shared successfully!" │
     │ • Pop back to previous screen                   │
     └────────────┬──────────────────────────────────────┘
                  │
                  ▼
     ┌──────────────────────────────────────────────────┐
     │ 🎉 SUCCESS! VIDEO IN FEED                       │
     ├──────────────────────────────────────────────────┤
     │ • Video URL in database ✅                      │
     │ • Video in storage ✅                           │
     │ • Video playable in feed ✅                     │
     │ • Web and native both work ✅                   │
     └──────────────────────────────────────────────────┘
```

---

## Error Handling Flowchart

```
                    Upload Error?
                        │
         ┌──────────────┬┴──────────────┬──────────────┐
         │              │               │              │
         ▼              ▼               ▼              ▼
    [STEP 1]      [STEP 2]          [STEP 4]       [STEP 5]
    Compression   Upload            Player DB      Insert
         │              │               │              │
    ┌────┴────┐    ┌────┴────┐    ┌────┴────┐   ┌────┴────┐
    │          │    │         │    │         │   │         │
    ▼          ▼    ▼         ▼    ▼         ▼   ▼         ▼
  Timeout   Error Timeout  Storage Unsupported Error  Error
    │       │      │       Error   Format    │      │
    │       │      │        │        │       │      │
    └───┬───┘      │        │        │       │      │
        │          │        │        │       │      │
        └──────────┴────────┴────────┴───────┴──────┘
               │
               ▼
    [FALLBACK: Use Original File]
    (For STEP 1 only)
               │
           Success
               │
               ▼
       [CONTINUE WITH UPLOAD]
```

---

## Code Locations Map

```
lib/screens/create/create_reel_screen.dart

┌─────────────────────────────────────────────────┐
│ Class: _CreateReelScreenState                   │
├─────────────────────────────────────────────────┤
│                                                 │
│ ┌─── STEP 1 ─────────────────────────────┐    │
│ │ prepareVideoForWeb(File file)          │    │
│ │ Lines: 38-77                           │    │
│ │ • Compress video                       │    │
│ │ • 2-minute timeout                     │    │
│ │ • Fallback to original                 │    │
│ └─────────────────────────────────────────┘    │
│                                                 │
│ ┌─── STEP 4 ─────────────────────────────┐    │
│ │ _initializeVideo()                     │    │
│ │ Lines: 85-110                          │    │
│ │ • Web check (kIsWeb)                   │    │
│ │ • Native: file() player                │    │
│ │ • Web: networkUrl() player             │    │
│ │ • Fallback UI for web                  │    │
│ └─────────────────────────────────────────┘    │
│                                                 │
│ ┌─── BUILD UI ─────────────────────────────┐   │
│ │ build(BuildContext context)            │   │
│ │ Lines: 215-350                          │   │
│ │ • Video preview                         │   │
│ │ • Play/pause overlay                    │   │
│ │ • Caption input                         │   │
│ │ • Web fallback icon (play circle)       │   │
│ └─────────────────────────────────────────┘    │
│                                                 │
│ ┌─── STEPS 2-5 ──────────────────────────┐    │
│ │ _shareReel()                           │    │
│ │ Lines: 354-490                         │    │
│ │ • STEP 1: Call prepareVideoForWeb()    │    │
│ │ • STEP 2: Upload with MIME type       │    │
│ │ • STEP 3: Get public URL               │    │
│ │ • STEP 4: Setup web-safe player       │    │
│ │ • STEP 5: Create database record      │    │
│ │ • Logging for each step                │    │
│ │ • Error handling                       │    │
│ │ • User feedback                        │    │
│ └─────────────────────────────────────────┘    │
│                                                 │
└─────────────────────────────────────────────────┘
```

---

## Platform-Specific Code Paths

```
┌─────────────────────────────────────────────────┐
│          USER SELECTS VIDEO                     │
└──────────────────┬──────────────────────────────┘
                   │
        ┌──────────┴──────────┐
        │                     │
        ▼                     ▼
    [Native]             [Web/Chrome]
    (Android,            (Browser)
     iOS)
        │                     │
        ▼                     ▼
   STEP 1: YES           STEP 1: YES
   Compress              Compress
   (same for both)       (same for both)
        │                     │
        ▼                     ▼
   STEP 2: YES           STEP 2: YES
   Upload to             Upload to
   Supabase              Supabase
   (same for both)       (same for both)
        │                     │
        ▼                     ▼
   STEP 3: YES           STEP 3: YES
   Get URL               Get URL
   (same for both)       (same for both)
        │                     │
        ▼                     ▼
   STEP 4:               STEP 4:
   file()                networkUrl() ← DIFFERENT!
   player                player
        │                     │
        ▼                     ▼
   STEP 5: YES           STEP 5: YES
   Create DB             Create DB
   record                record
   (same for both)       (same for both)
        │                     │
        ▼                     ▼
   ✅ SUCCESS           ✅ SUCCESS
   Video plays          Video plays
   in feed              in feed
```

---

## MIME Type Importance

```
┌─────────────────────────────────────────────────┐
│ UPLOAD WITHOUT contentType: 'video/mp4'        │
└──────────────────┬──────────────────────────────┘
                   │
        Browser receives bytes:
        01011010 11110000 10101010...
                   │
        Browser: "What is this? I don't know..."
                   │
        Result: MEDIA_ERR_SRC_NOT_SUPPORTED ❌


┌─────────────────────────────────────────────────┐
│ UPLOAD WITH contentType: 'video/mp4'           │
└──────────────────┬──────────────────────────────┘
                   │
        Browser receives bytes + header:
        "Content-Type: video/mp4"
        01011010 11110000 10101010...
                   │
        Browser: "Ah, this is a video! I can play it!"
                   │
        Result: VIDEO PLAYS PERFECTLY ✅
```

---

## Console Output Timeline

```
TIME    CONSOLE OUTPUT                          WHAT'S HAPPENING
────────────────────────────────────────────────────────────────
T+0s    🎬 Starting Instagram-level upload...   User clicked Share
        📱 Platform: Web

T+1s    🔄 [STEP 1] Re-encoding...             Compression started
        
T+30-60s ✅ [STEP 1] Video re-encoded         Compression completed
        📦 Video prepared: 15.5 MB

T+61s   📤 [STEP 2] Uploading to Supabase...   Upload started
        File: reels/...timestamp.mp4
        Size: 15.00 MB

T+61-91s [Upload in progress...]               Network transfer

T+91s   ✅ [STEP 2] Upload successful          Upload completed

T+92s   📍 [STEP 3] Getting public URL...      Getting URL

T+93s   ✅ [STEP 3] Video URL: https://...    URL obtained

T+94s   📺 [STEP 4] Setting up web player...   Player setup

T+95s   💾 [STEP 5] Creating reel record...    Database insert

T+96s   ✅ [STEP 5] Reel created successfully  DB record created

T+97s   🎉 Instagram-level upload complete!   SUCCESS!
```

---

## Success Criteria

```
✅ STEP 1: Re-encode
   └─ Output: H.264 + AAC MP4 file

✅ STEP 2: Upload
   └─ Status code: 200 OK
   └─ File in storage: reels/... location

✅ STEP 3: Get URL
   └─ URL format: https://...reels/file.mp4

✅ STEP 4: Video Player
   └─ Controller initialized
   └─ Video loadable from URL
   └─ Play button works

✅ STEP 5: Database
   └─ Record in posts table
   └─ media_url column has video URL

✅ FEED
   └─ Video appears in feed
   └─ Video plays when tapped
   └─ Multiple formats supported
   └─ Works on web and native
```

---

**Status:** 🟢 COMPLETE AND PRODUCTION-READY
