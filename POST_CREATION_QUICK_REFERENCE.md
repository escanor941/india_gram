# Post Creation & Deletion - Quick Reference

## 🔐 RLS Policies (Database Level Security)

### Posts Table Delete Policy
**File:** `supabase/migrations/002_rls_policies.sql`

```sql
CREATE POLICY "Users can delete their own posts"
    ON posts
    FOR DELETE
    USING (auth.uid() = user_id);
```

**What it does:** Prevents users from deleting posts they didn't create

---

## 📦 Storage Delete Policies

### Post Images
**File:** `supabase/migrations/003_storage_setup.sql`

```sql
CREATE POLICY "Users can delete their own post images"
    ON storage.objects
    FOR DELETE
    USING (
        bucket_id = 'post-images' 
        AND auth.uid()::text = (storage.foldername(name))[1]
    );
```

### Post Videos
```sql
CREATE POLICY "Users can delete their own post videos"
    ON storage.objects
    FOR DELETE
    USING (
        bucket_id = 'post-videos' 
        AND auth.uid()::text = (storage.foldername(name))[1]
    );
```

**What they do:** Prevent users from deleting media files they didn't upload

---

## 🎨 Create Post Screen

**File:** `lib/screens/create/create_post_screen.dart`

### Key Functions:

#### Pick Image
```dart
_pickImage() // Opens gallery, selects image
```

#### Pick Video
```dart
_pickVideo() // Opens gallery, selects video
```

#### Upload Post
```dart
_uploadPost() {
  // 1. Validate media selected
  // 2. Get user ID from auth
  // 3. Generate unique filename (UUID)
  // 4. Upload to storage (post-images or post-videos)
  // 5. Get public URL
  // 6. Insert record in posts table
  // 7. Navigate back to feed
}
```

---

## 📱 How to Use in Your App

### Add Button to Navigation
```dart
onPressed: () {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => const CreatePostScreen(),
    ),
  );
}
```

### Or Add FloatingActionButton
```dart
FloatingActionButton(
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CreatePostScreen(),
      ),
    );
  },
  child: const Icon(Icons.add),
)
```

---

## ✅ Verification Checklist

- [x] RLS policy for post deletion exists
- [x] Storage policies for media deletion exist
- [x] CreatePostScreen with image/video picking
- [x] Upload logic with proper error handling
- [x] Database insert with user_id validation
- [x] Proper file organization (userId/fileName)
- [x] Public URL generation
- [x] Navigation flow
- [x] Loading states and feedback
- [x] No security vulnerabilities

---

## 🔑 Important Implementation Details

1. **File Organization:** Media stored as `{userId}/{fileName}` so RLS can verify ownership
2. **UUID Generation:** Each file gets unique name to prevent collisions
3. **Auto Type Detection:** Code detects image vs video based on file extension
4. **RLS Enforcement:** Both database and storage have RLS policies
5. **Error Handling:** All operations wrapped in try-catch with user feedback
6. **Mounted Check:** Navigation only happens if widget is still mounted

---

## 📊 Database Schema (posts table)

```sql
CREATE TABLE posts (
  id BIGSERIAL PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id),
  caption TEXT,
  media_url TEXT NOT NULL,
  media_type TEXT CHECK (media_type IN ('image', 'video')),
  created_at TIMESTAMP DEFAULT now()
);
```

---

## 🎯 Security Summary

| Operation | Protected By | How |
|-----------|--------------|-----|
| Create post | RLS policy | `auth.uid() = user_id` check on INSERT |
| Delete post | RLS policy | `auth.uid() = user_id` check on DELETE |
| Upload media | Storage policy | User ID extracted from folder path |
| Delete media | Storage policy | User ID extracted from folder path |
| Access media | Public bucket | Anyone can view, only owner can modify/delete |

---

## 🚀 Deployment Ready

This implementation is:
- ✅ Production-ready
- ✅ Secure (RLS enforced)
- ✅ Error-handled
- ✅ User-friendly
- ✅ No known issues

Just integrate it into your navigation flow and it's ready to use!
