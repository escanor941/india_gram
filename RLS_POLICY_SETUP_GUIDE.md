# 🔐 SUPABASE RLS POLICY SETUP (Copy-Paste Guide)

## What is RLS?

RLS = "Row Level Security"  
Translation: "Only the owner can upload to their folder"

Without it: Anyone can upload videos to anyone else's folder (security problem)  
With it: Only you can upload to your folder (secure)

---

## ✅ STEP-BY-STEP SETUP (2 minutes)

### Step 1: Go to Supabase Dashboard

Open: https://app.supabase.com

Log in with your account (the one you created the database with)

---

### Step 2: Select Your Project

Click on your project in the list

---

### Step 3: Go to Storage

Left sidebar → **Storage** section  
(Look for a folder icon)

---

### Step 4: Find "reels" Bucket

Click on **"reels"** bucket in the list  
(This is where videos are stored)

---

### Step 5: Open Policies Tab

Top of the screen, click **"Policies"** tab  
(Next to "Files" tab)

---

### Step 6: Create New Policy

Click **"+ New policy"** button (top right)

Or click **"Create a policy"** if no policies exist yet

---

### Step 7: Choose INSERT

A dropdown appears asking what type of policy:
```
- SELECT: Reading files
- INSERT: Uploading files ← Pick this one
- UPDATE: Modifying files
- DELETE: Deleting files
```

**Select: INSERT**

---

### Step 8: Copy-Paste the Policy Code

**Copy this entire code:**

```sql
CREATE POLICY "Users can upload their own reels"
ON storage.objects
FOR INSERT
WITH CHECK (
  bucket_id = 'reels' 
  AND (storage.foldername(name))[1] = auth.uid()::text
);
```

**Paste it into the policy editor**

---

### Step 9: Save Policy

Click **"Save"** button at the bottom right

Wait for it to say "✅ Policy created" or similar success message

---

### Step 10: Verify It's There

Refresh the page or go back to the Policies tab

You should see:
```
Policy Name: "Users can upload their own reels"
Status: Enabled ✅
```

---

## ✅ DONE!

The policy is now active. You can now upload videos from the app!

---

## What This Policy Does (In English)

```
"Users can upload their own reels"
├── CREATE POLICY = Make a new security rule
├── "Users can upload..." = Human readable name
├── ON storage.objects = Apply to file storage
├── FOR INSERT = Only for uploads (not downloads)
├── WITH CHECK = Before saving, check these conditions:
│   ├── bucket_id = 'reels' = Must be going to "reels" bucket
│   └── folder name[1] = auth.uid() = Folder must match user ID
```

**Translation:** "Only allow uploads to the reels bucket, and only to the folder matching the user's ID"

---

## Troubleshooting

### Problem: Can't find "Policies" tab

**Solution:**
1. Make sure you clicked on "reels" bucket (the name should be highlighted)
2. Look for these tabs near the top: Files | Policies
3. Click "Policies"

### Problem: "Create a policy" button not visible

**Solution:**
1. You might be in the wrong place
2. Make sure you're in Storage → reels bucket → Policies tab
3. Scroll down to see the "+ New policy" button

### Problem: Error when saving policy

**Solution:**
1. Make sure you copied the EXACT code above
2. Don't add or remove anything
3. Check that you selected "INSERT" as the policy type
4. Try again

### Problem: Policy shows as "Disabled"

**Solution:**
1. Find the toggle switch next to the policy name
2. Click it to enable it
3. Should turn green ✅

---

## Verification Checklist

After saving:
- [ ] Policy name is "Users can upload their own reels"
- [ ] Policy type is "INSERT"
- [ ] Status is "Enabled" (checkmark visible)
- [ ] You're in the right bucket: "reels"
- [ ] Page shows no error messages

---

## Quick Reference

| What | Where |
|------|-------|
| Login | https://app.supabase.com |
| Project | Supabase Dashboard main page |
| Storage | Left sidebar → Storage icon |
| Bucket | Click "reels" in the bucket list |
| Policies | Top tabs → "Policies" |
| New Policy | "+ New policy" button |

---

## Policy Code Explained Line-by-Line

```
CREATE POLICY "Users can upload their own reels"
│       │      │
│       │      └─ Human-readable name
│       └────────── Create a new rule
└─────────────────── SQL command

ON storage.objects
│  │
│  └─ Apply to files in storage
└──── Location

FOR INSERT
│   │
│   └─ Allow uploads
└───── Action type

WITH CHECK (
│    │
│    └─ Check these conditions before allowing
└──── Conditional part

  bucket_id = 'reels'
  │          │
  │          └─ Must be the "reels" bucket
  └────────────── Condition 1: Right bucket

  AND (storage.foldername(name))[1] = auth.uid()::text
  │   │                              │ │
  │   │                              │ └─ Convert to text
  │   │                              └─ Get current user ID
  │   │
  │   └─ Get folder name from file path
  └────── Condition 2: User ID must match folder name
);
```

---

## Common Questions

**Q: Can I change the policy name?**
A: Yes, but keep it simple: "Users can upload their own reels"

**Q: Can I have multiple policies?**
A: Yes! You can have separate policies for SELECT, UPDATE, DELETE

**Q: What if I mess up the code?**
A: Delete the policy and create a new one with the correct code

**Q: How do I delete a policy?**
A: Click the three dots (...) next to the policy name → Delete

**Q: When does this take effect?**
A: Immediately after you click Save

**Q: Do I need to restart the app?**
A: No, policy takes effect instantly

---

## What Happens Without This Policy

```
User uploads video from app
         ↓
App tries to save to storage
         ↓
Supabase checks: "Does this user own this folder?"
         ↓
No policy exists...
         ↓
Supabase says: "I don't know if you should access this"
         ↓
Upload fails with error: 403 Forbidden
```

---

## What Happens With This Policy

```
User uploads video from app
         ↓
App uploads to: reels/{user-id}/{timestamp}.mp4
         ↓
Supabase checks policy:
  - Is it going to "reels" bucket? YES ✅
  - Does folder match user ID? YES ✅
         ↓
All checks pass!
         ↓
Upload succeeds! ✅
```

---

## Security Note

This policy is SECURE because:
- ✅ Users can only upload to their own folder
- ✅ Users cannot see other users' folders
- ✅ Users cannot delete others' videos
- ✅ Users cannot download other videos (no SELECT policy)

But you might want to add a SELECT policy later to let users download/view videos.

---

## Next Step

After saving this policy, go test video upload in the app!

See: [VIDEO_UPLOAD_TEST_GUIDE.md](VIDEO_UPLOAD_TEST_GUIDE.md)

---

## Still Stuck?

**Error message says "403 Forbidden" after adding policy?**
→ The policy is there, but you might have:
1. Uploaded a non-MP4 video
2. Selected a video with wrong codec
3. Policy isn't fully enabled

Try: Refresh page, verify policy is "Enabled", test with H.264 MP4 video

**Found a typo in the code?**
→ Copy-paste the code again exactly as shown above

---

## Done! 🎉

You've successfully configured video uploads!

Next: Test with an H.264 MP4 video file.
