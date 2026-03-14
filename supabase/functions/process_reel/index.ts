import { serve } from "https://deno.land/std@0.208.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.45.0";

// ⚠️ IMPORTANT: This function requires FFmpeg to be available in the Supabase environment
// Supabase Functions come with FFmpeg pre-installed in the container
// If not available, the function will fail with a clear error message

serve(async (req) => {
  try {
    // Parse request body
    const { rawPath, profileId } = await req.json();

    if (!rawPath || !profileId) {
      return new Response(
        JSON.stringify({ error: "Missing rawPath or profileId" }),
        { status: 400, headers: { "Content-Type": "application/json" } }
      );
    }

    console.log(`🎬 Processing reel: ${rawPath} for profile: ${profileId}`);

    // Initialize Supabase client with service role key
    // This bypasses RLS to allow server-side operations
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const supabaseServiceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

    if (!supabaseUrl || !supabaseServiceKey) {
      throw new Error("Missing Supabase environment variables");
    }

    const supabase = createClient(supabaseUrl, supabaseServiceKey);

    // ✅ STEP 1: Download raw video from storage
    console.log("📥 Downloading raw video from storage...");
    
    const { data, error: downloadError } = await supabase.storage
      .from("raw-reels")
      .download(rawPath);

    if (downloadError) {
      console.error("❌ Download error:", downloadError);
      throw new Error(`Failed to download video: ${downloadError.message}`);
    }

    if (!data) {
      throw new Error("No data returned from download");
    }

    console.log("✅ Video downloaded successfully");

    // ✅ STEP 2: Write raw video to temp file
    console.log("💾 Writing raw video to temporary file...");
    
    const rawFile = "/tmp/input.mp4";
    const outputFile = "/tmp/output.mp4";

    // Convert blob to Uint8Array
    const arrayBuffer = await data.arrayBuffer();
    const bytes = new Uint8Array(arrayBuffer);

    // Write to temp file
    await Deno.writeFile(rawFile, bytes);
    console.log(`✅ Raw file written: ${bytes.length} bytes`);

    // ✅ STEP 3: Transcode with FFmpeg
    console.log("⚙️ Transcoding video with FFmpeg...");
    console.log("   Codec: H.264 + AAC");
    console.log("   Adding: faststart flag (required for web streaming)");

    // Run FFmpeg command
    // -c:v libx264: Use H.264 video codec
    // -preset fast: Faster encoding (slightly lower quality but acceptable)
    // -c:a aac: Use AAC audio codec
    // -movflags faststart: Move MP4 metadata to start (required for web streaming)
    const command = new Deno.Command("ffmpeg", {
      args: [
        "-i", rawFile,
        "-c:v", "libx264",
        "-preset", "fast",
        "-c:a", "aac",
        "-movflags", "faststart",
        "-y", // Overwrite output file
        outputFile,
      ],
      stdout: "piped",
      stderr: "piped",
    });

    const process = command.spawn();
    const { success } = await process.output();

    if (!success) {
      throw new Error("FFmpeg transcoding failed");
    }

    console.log("✅ Transcoding complete");

    // ✅ STEP 4: Read processed video
    console.log("📖 Reading processed video...");
    
    const processedBytes = await Deno.readFile(outputFile);
    console.log(
      `✅ Processed video read: ${processedBytes.length} bytes`
    );

    // ✅ STEP 5: Upload processed video to reels bucket
    console.log("📤 Uploading processed video to reels bucket...");

    const timestamp = Date.now();
    const processedPath = `reels/${profileId}/${timestamp}.mp4`;

    const { error: uploadError } = await supabase.storage
      .from("reels")
      .upload(processedPath, processedBytes, {
        contentType: "video/mp4",
        upsert: false,
      });

    if (uploadError) {
      console.error("❌ Upload error:", uploadError);
      throw new Error(`Failed to upload processed video: ${uploadError.message}`);
    }

    console.log(`✅ Processed video uploaded: ${processedPath}`);

    // ✅ STEP 6: Clean up temp files
    console.log("🗑️ Cleaning up temporary files...");
    try {
      await Deno.remove(rawFile);
      await Deno.remove(outputFile);
      console.log("✅ Cleanup complete");
    } catch (e) {
      console.warn("⚠️ Could not clean up temp files:", e);
      // Don't fail if cleanup fails
    }

    // ✅ Return success response
    console.log("🎉 Reel processing complete!");
    return new Response(
      JSON.stringify({
        success: true,
        processedPath,
        message: "Video transcoded and uploaded successfully",
      }),
      {
        status: 200,
        headers: { "Content-Type": "application/json" },
      }
    );
  } catch (error) {
    console.error("❌ Function error:", error.message);
    return new Response(
      JSON.stringify({
        error: error.message || "Internal server error",
      }),
      {
        status: 500,
        headers: { "Content-Type": "application/json" },
      }
    );
  }
});
