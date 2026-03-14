# 🚀 8-STEP EDGE FUNCTION - QUICK START (5 MINUTES)

## What You Have

✅ Flutter code updated to use new 8-step architecture
✅ Edge Function created with FFmpeg transcoding
✅ Complete documentation (4 guides + visuals)

## What You Need to Do

### 1️⃣ Install Supabase CLI (If Not Done)

```bash
npm install -g supabase
```

Verify:
```bash
supabase --version
```

### 2️⃣ Link to Your Project (1 minute)

```bash
cd c:\indiagravscode\1\india_gram
supabase link --project-ref=YOUR_PROJECT_REF
```

**Get YOUR_PROJECT_REF** from:
https://app.supabase.com/project/**YOUR_PROJECT_REF**/

### 3️⃣ Create Storage Buckets (2 minutes)

Go to: https://app.supabase.com/project/YOUR_PROJECT/storage/buckets

**Create 2 buckets:**
- Name: `raw-reels` → Visibility: Public
- Name: `reels` → Visibility: Public

### 4️⃣ Deploy Function (1 minute)

```bash
supabase functions deploy process_reel
```

**Expected output:**
```
✓ Function process_reel deployed successfully
```

### 5️⃣ Test (1 minute)

```bash
flutter run -d chrome
```

Create a reel and check console (F12) for:
- `✅ [STEP 2]` - Raw upload done
- `✅ [STEP 6]` - Function complete
- `✅ [STEP 7]` - Database saved

---

## Complete!

Your app now has **production-grade video processing**! 🎉

---

## Need Help?

📖 **Full Setup:** Read `EDGE_FUNCTION_8STEP_SETUP.md`
📋 **Checklist:** Use `EDGE_FUNCTION_DEPLOYMENT_CHECKLIST.md`
🎨 **Visual:** See `EDGE_FUNCTION_VISUAL_GUIDE.md`
⚡ **Quick Ref:** Check `EDGE_FUNCTION_8STEP_QUICK_REFERENCE.md`

---

## Files Changed

```
✅ lib/screens/create/create_reel_screen.dart
   (Updated _shareReel() method for 8-step flow)

✅ supabase/functions/process_reel/index.ts
   (NEW: Edge Function with FFmpeg)

✅ 5 Documentation files (NEW)
```

---

**Status:** Ready to test! 🚀
