# 🔧 Real-Time Features Troubleshooting Guide

## Symptom: Like Count Not Updating

### Cause 1: Realtime Not Enabled
**Symptoms:**
- Count loads correctly initially
- Liking works (optimistic UI shows update)
- But other users don't see the count increase

**Check:**
```dart
// In browser DevTools → Network → WS (WebSocket tab)
// Look for: wss://... subscription
```

**Fix:**
1. Go to [Supabase Dashboard](https://supabase.com/dashboard)
2. Project → Settings → Realtime
3. Enable Realtime for `likes` table
4. Wait 30 seconds for changes to propagate
5. Refresh app

### Cause 2: Missing RLS Policy
**Symptoms:**
- WebSocket connects but no data updates
- Console shows: "row level security violated"

**Check:**
```sql
-- Run in Supabase SQL editor
SELECT * FROM likes LIMIT 1;  -- Should return rows
```

**Fix:**
```sql
-- Add RLS policy if missing
CREATE POLICY "Allow select on likes"
  ON public.likes
  FOR SELECT
  USING (true);
```

### Cause 3: Subscription Filter Wrong
**Symptoms:**
- Realtime updates for other posts
- But not for current post

**Check:**
```dart
// In LikeCountListener._subscribe()
filter: 'post_id=eq.${widget.postId}'
// Should be: post_id=eq.ABC123 (actual ID)
```

**Fix:**
```dart
print('🔍 Subscribing to post_id: ${widget.postId}');
// Verify postId is correct
```

---

## Symptom: Comments Not Appearing

### Cause 1: Channel Not Subscribed
**Symptoms:**
- Comments modal shows loading forever
- No comments ever appear

**Check:**
```dart
// In CommentsRealtimeList._subscribe()
_channel = supabase.channel(...).subscribe();
// Verify .subscribe() is called
```

**Fix:**
```dart
void _subscribe() {
  _channel = supabase
      .channel('comments:${widget.postId}')
      .onPostgresChanges(...)
      .subscribe();  // ← Must call subscribe()
}
```

### Cause 2: Profile Fetch Failing
**Symptoms:**
- Comments appear but no avatar/username
- Console shows: "Failed to load profile"

**Check:**
```sql
-- Run in Supabase SQL editor
SELECT * FROM profiles LIMIT 1;
-- Should return rows with username, avatar_url
```

**Fix:**
```dart
// In CommentsRealtimeList._subscribe()
final profile = await supabase
    .from('profiles')
    .select()  // ← Need all columns
    .eq('id', newComment['user_id'] as String)
    .single();
```

### Cause 3: RLS Policy Blocking Comments
**Symptoms:**
- Error: "row level security violated"
- Comments don't load initially

**Check:**
```dart
// Verify RLS allows SELECT
```

**Fix:**
```sql
CREATE POLICY "Allow select on post_comments"
  ON public.post_comments
  FOR SELECT
  USING (true);
```

---

## Symptom: Memory Leak (Growing Memory)

### Cause 1: Not Removing Channel
**Symptoms:**
- Open reels with realtime
- Memory grows 50MB+
- Doesn't decrease when closing reels

**Check:**
```dart
@override
void dispose() {
  // Look for this line
  supabase.removeChannel(_channel);
}
```

**Fix:**
```dart
@override
void dispose() {
  supabase.removeChannel(_channel);  // ← ADD THIS
  super.dispose();
}
```

### Cause 2: Subscription in build()
**Symptoms:**
- Creating new subscriptions on every frame
- Memory grows rapidly
- High CPU usage

**Check:**
```dart
@override
Widget build(BuildContext context) {
  _subscribe();  // ❌ WRONG - called every frame
}
```

**Fix:**
```dart
@override
void initState() {
  _subscribe();  // ✅ CORRECT - called once
}
```

### Cause 3: Multiple Subscriptions to Same Channel
**Symptoms:**
- Each like shows +2, +3, etc.
- Memory keeps growing

**Check:**
```dart
// Are you calling _subscribe() multiple times?
initState() {
  _subscribe();
  _subscribe();  // ❌ Duplicate
}
```

**Fix:**
```dart
initState() {
  _subscribe();  // ← Call only once
}
```

---

## Symptom: Slow Updates (500ms+ latency)

### Cause 1: Network Speed
**Symptoms:**
- Updates work but slow
- Latency 500-2000ms
- Worse on mobile 4G

**Check:**
- [ ] Network latency > 200ms
- [ ] WebSocket connection shows "pending"

**Fix:**
- [ ] Check network connection
- [ ] Use WiFi instead of 4G
- [ ] Test from location closer to Supabase region

### Cause 2: Heavy Processing in Callback
**Symptoms:**
- Update arrives but takes 300ms to process
- Freezes UI while processing

**Check:**
```dart
callback: (payload) {
  // This runs on main thread
  heavyComputation();  // ❌ Blocks UI
}
```

**Fix:**
```dart
callback: (payload) async {
  // Move heavy work to background
  await compute(heavyComputation, payload);
}
```

### Cause 3: Fetching Profile Per Comment
**Symptoms:**
- Comments appear slowly
- Each comment takes 300ms to show

**Check:**
```dart
callback: (payload) {
  // This is slow
  final profile = await fetchProfile(...);
  comments.add(...);
}
```

**Fix:**
```dart
// Include profile in initial load
final data = await supabase
    .from('post_comments')
    .select('*, profiles(*)')  // ← Include profile
    .eq('post_id', postId);

// Then in callback, use newRecord directly
callback: (payload) {
  comments.add(payload.newRecord);  // Fast!
}
```

---

## Symptom: Duplicate Updates (Like Count +2)

### Cause 1: Multiple Channels with Same Name
**Symptoms:**
- Like +1, but you see +2
- Or comments appear twice

**Check:**
```dart
// Are you creating multiple channels?
_channel = supabase.channel('likes:${widget.postId}');
_channel2 = supabase.channel('likes:${widget.postId}');  // ❌ Same name
```

**Fix:**
```dart
// Only one channel per subscription
_channel = supabase.channel('likes:${widget.postId}');
// Use this one channel for all subscriptions
```

### Cause 2: Updating on INSERT and Manual Add
**Symptoms:**
- Like from another user shows +1
- But in database, multiple rows added

**Check:**
```dart
callback: (payload) {
  // Are you also calling toggleLike() here?
  await toggleLike();  // ❌ Double update
}
```

**Fix:**
```dart
callback: (payload) {
  // Only increment count, don't call toggleLike
  setState(() => likeCount++);  // ✅ Correct
}
```

---

## Symptom: WebSocket Connection Error

### Error: "Cannot connect to realtime server"
**Cause:** Network connectivity issue

**Fix:**
```dart
// Add retry logic
onError: (error) {
  print('WS Error: $error');
  // Retry after 5 seconds
  Future.delayed(Duration(seconds: 5), _subscribe);
}
```

### Error: "Realtime service not available"
**Cause:** Supabase project realtime disabled

**Fix:**
1. Go to Supabase dashboard
2. Settings → Realtime
3. Check "Enable Realtime"
4. Wait 30 seconds

### Error: "Invalid API key"
**Cause:** Supabase client not initialized

**Fix:**
```dart
// Verify in main.dart
await Supabase.initialize(
  url: 'https://...supabase.co',
  anonKey: 'eyJh...',  // Check this is correct
);
```

---

## Symptom: Widget Always Shows Loading

### Cause 1: _isLoaded Never Set to true
**Symptoms:**
- Spinner shows forever
- Console no errors

**Check:**
```dart
Future<void> _loadInitial() async {
  final count = await ...;
  setState(() {
    likeCount = count;
    // _isLoaded = true;  // ❌ Forgot this
  });
}
```

**Fix:**
```dart
Future<void> _loadInitial() async {
  try {
    final count = await ...;
    if (mounted) {
      setState(() {
        likeCount = count;
        _isLoaded = true;  // ← Add this
      });
    }
  } catch (e) {
    if (mounted) setState(() => _isLoaded = true);
  }
}
```

### Cause 2: Exception in _loadInitial
**Symptoms:**
- Console shows error
- Widget stays in loading state

**Check:**
```dart
try {
  // Code throws exception
  final count = await supabase...
} catch (e) {
  print('Error: $e');  // Check console
}
```

**Fix:**
```dart
catch (e) {
  print('❌ Error loading likes: $e');
  if (mounted) setState(() => _isLoaded = true);  // Still set loaded
}
```

---

## Symptom: App Crashes When Opening Realtime Widget

### Cause 1: postId is null
**Symptoms:**
- App crashes with "null check failed"
- Crash in LikeCountListener.subscribe()

**Check:**
```dart
print('postId: ${widget.postId}');  // Verify not null
```

**Fix:**
```dart
if (postId == null || postId.isEmpty) {
  return Text('Invalid post');
}
```

### Cause 2: Supabase Not Initialized
**Symptoms:**
- Crash: "Supabase not initialized"
- Happens in Supabase.instance.client

**Check:**
```dart
// main.dart - before using any realtime widgets
await Supabase.initialize(...);
```

**Fix:**
```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(...);  // ← Call before runApp
  runApp(const MyApp());
}
```

---

## Debugging Checklist

When realtime stops working:

- [ ] **Network check**
  ```bash
  ping google.com  # Verify internet works
  ```

- [ ] **Supabase check**
  ```
  Go to Supabase dashboard
  → Check project is active
  → Check Realtime is enabled
  → Check API key is valid
  ```

- [ ] **RLS check**
  ```sql
  SELECT * FROM likes LIMIT 1;  -- Via SQL editor
  ```

- [ ] **WebSocket check**
  ```
  DevTools → Network → WS tab
  Look for: wss://... connection
  Status should be "101" (upgrade successful)
  ```

- [ ] **Subscription check**
  ```dart
  _channel.subscribe(
    onStatus: (status) => print('🔵 Status: $status'),
  );
  ```

- [ ] **Callback check**
  ```dart
  onPostgresChanges(
    callback: (payload) => print('✅ Received: ${payload.eventType}'),
  );
  ```

---

## Common Error Messages

| Error | Cause | Fix |
|-------|-------|-----|
| "Row level security violated" | RLS policy missing | Add SELECT policy |
| "Cannot connect to realtime" | Network down | Check internet |
| "Invalid API key" | Wrong credentials | Check Supabase key |
| "Channel not subscribed" | subscribe() not called | Call .subscribe() |
| "Memory leak" | removeChannel() missing | Add in dispose() |
| "Duplicate updates" | Multiple subscriptions | One channel only |
| "Widget null" | postId is null | Check postId passed |

---

## Performance Diagnostics

### Check Memory Usage
```dart
// Add to your code
import 'dart:developer' as developer;

void printMemory() {
  developer.TimelineTask task = developer.TimelineTask()..start('memory');
  // Memory usage is printed to console
  task.finish();
}
```

### Check WebSocket Traffic
```
Chrome DevTools → Network → WS
Click on websocket connection
→ Messages tab shows real-time data
```

### Check Database Load
```
Supabase dashboard → Database → Inspect
Monitor query performance
```

---

## Still Not Working?

1. **Check the logs**
   ```
   Supabase → Logs → Realtime
   Look for error messages
   ```

2. **Try with static data first**
   ```dart
   // Verify static counts work
   ReelOverlay(useRealtimeLikes: false)
   ```

3. **Test with SQL directly**
   ```sql
   -- In Supabase SQL editor
   INSERT INTO likes (post_id, user_id) VALUES ('123', '456');
   -- Check if realtime updates
   ```

4. **File a bug report**
   ```
   Include:
   - Error message
   - Stack trace
   - Steps to reproduce
   - Supabase region
   - Flutter version
   ```

---

**Last Updated:** [Date]  
**Status:** 🆘 Troubleshooting Guide  
**Difficulty:** Advanced  
**Time to Fix:** Varies
