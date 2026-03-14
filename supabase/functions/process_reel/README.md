# Configuration for process_reel Edge Function

The `process_reel` function handles server-side video transcoding using FFmpeg.

## How It Works

1. **Receives raw video path** from Flutter client
2. **Downloads raw video** from `raw-reels` storage bucket
3. **Transcodes to H.264 + AAC** with faststart flag (required for web)
4. **Uploads processed video** to `reels` bucket
5. **Returns processed path** to Flutter client

## Deployment

Deploy this function to Supabase:

```bash
supabase functions deploy process_reel
```

## Environment Variables

The function automatically uses:
- `SUPABASE_URL` - Your Supabase project URL
- `SUPABASE_SERVICE_ROLE_KEY` - Service role key for server-side operations

These are set automatically by Supabase.

## Storage Buckets Required

Make sure these buckets exist in your Supabase project:

1. **raw-reels** (public) - Stores raw videos from clients
2. **reels** (public) - Stores processed videos

## Video Codec Guarantee

✅ **Input:** Any format (HEVC, H.264, PRORES, MOV, etc.)
✅ **Output:** H.264 + AAC + faststart (guaranteed web-playable)
✅ **Quality:** Preset "fast" for acceptable quality and speed

## Error Handling

The function will return clear error messages if:
- Missing rawPath or profileId
- Raw video file not found
- FFmpeg transcode fails
- Storage upload fails

All errors are logged server-side for debugging.
