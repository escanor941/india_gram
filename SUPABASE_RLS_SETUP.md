# Supabase RLS Policy Setup for Stories

The story upload is failing due to Row-Level Security (RLS) policies. Follow these steps to fix it:

## 1. Go to Supabase Console

https://app.supabase.com → Your Project → Storage → Buckets

## 2. Create Storage RLS Policies

### Policy 1: Allow Authenticated Users to Upload Stories

Go to **Storage** → **Policies** → Click **stories** bucket → **New Policy** → **For INSERT**

```sql
CREATE POLICY "Allow authenticated users to upload stories"
ON storage.objects
FOR INSERT
TO authenticated
WITH CHECK (
  bucket_id = 'stories'
);
```

### Policy 2: Allow All Users to Read Stories

**For SELECT:**

```sql
CREATE POLICY "Allow public read access to stories"
ON storage.objects
FOR SELECT
USING (bucket_id = 'stories');
```

### Policy 3: Allow Users to Delete Their Own Stories

**For DELETE:**

```sql
CREATE POLICY "Allow users to delete own stories"
ON storage.objects
FOR DELETE
TO authenticated
USING (
  bucket_id = 'stories'
  AND (auth.uid()::text = (storage.foldername(name))[1])
);
```

## 3. Verify in Database

Go to **SQL Editor** and create these policies for the `stories` table:

### Insert Policy (for database records)

```sql
CREATE POLICY "Enable insert for authenticated users"
ON public.stories
FOR INSERT
TO authenticated
WITH CHECK (auth.uid() = user_id);
```

### Select Policy

```sql
CREATE POLICY "Enable read access for all users"
ON public.stories
FOR SELECT
USING (true);
```

### Delete Policy

```sql
CREATE POLICY "Enable delete for own stories"
ON public.stories
FOR DELETE
TO authenticated
USING (auth.uid() = user_id);
```

## 4. Test the Upload

After setting these policies, restart the Flutter app and try uploading a story. It should now:
1. Upload to storage ✅
2. Insert database record ✅
3. Show in home feed stories bar ✅
4. Show in profile ✅

## Troubleshooting

If you still get "Row violates RLS policy":
- Check that RLS is **enabled** for the bucket
- Ensure the auth user is properly authenticated
- Verify the storage path format matches the policy
- Check browser console (DevTools) for detailed RLS error messages

