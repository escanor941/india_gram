# 🎬 Real-Time Features - Visual Implementation Guide

## One-Line Integration

### Before You Enable Real-Time
```dart
ReelOverlay(
  post: post,
  likeCount: likeCount,  // Static value
  commentCount: commentCount,
  // ... other params
)
```

### After You Enable Real-Time
```dart
ReelOverlay(
  post: post,
  likeCount: 0,  // Will be overridden by widget
  commentCount: commentCount,
  useRealtimeLikes: true,  // ← ONE LINE!
  // ... other params
)
```

---

## Visual Flow

### Like Count Flow
```
┌─────────────────────────────────────────────────────┐
│ User A Taps Like Button                             │
└──────────────────────┬──────────────────────────────┘
                       │
                       ▼
            ┌──────────────────────┐
            │ LikeService.toggleLike()
            │ (Optimistic UI)      │
            └──────────┬───────────┘
                       │
                       ▼
        ┌──────────────────────────────┐
        │ Insert into likes table      │
        │ (Database Transaction)       │
        └──────────────┬───────────────┘
                       │
                       ▼
         ┌─────────────────────────────────┐
         │ PostgreSQL broadcasts event     │
         │ (Built-in Supabase trigger)    │
         └──────────────┬──────────────────┘
                        │
         ┌──────────────┴───────────────┐
         │                              │
         ▼                              ▼
   ┌─────────────┐            ┌─────────────────┐
   │ Browser 1   │            │ Browser 2       │
   │ (User A)    │            │ (User B)        │
   │             │            │                 │
   │ Already     │            │ LikeCountListener
   │ optimistic  │            │ receives event  │
   │ updated     │            │ count++         │
   │             │            │ setState()      │
   │ ✅ Sees +1  │            │ ✅ Sees +1     │
   └─────────────┘            └─────────────────┘

Timeline:
0ms   ├─ User clicks like
10ms  ├─ Database INSERT
30ms  ├─ PostgreSQL broadcasts
50ms  ├─ WebSocket message
80ms  ├─ LikeCountListener updates
100ms └─ User B sees new count
```

---

### Comment Stream Flow
```
┌──────────────────────────────────────────┐
│ User A Types Comment & Taps Send         │
└─────────────────────┬────────────────────┘
                      │
                      ▼
         ┌────────────────────────┐
         │ CommentService.addComment()
         │ (Returns immediately)  │
         └────────────┬───────────┘
                      │
                      ▼
     ┌────────────────────────────────┐
     │ Insert into post_comments table│
     │ (Database Transaction)         │
     └──────────────┬─────────────────┘
                    │
                    ▼
      ┌──────────────────────────────┐
      │ PostgreSQL broadcasts event  │
      │ (Built-in Supabase trigger)  │
      └──────────────┬───────────────┘
                     │
      ┌──────────────┴──────────────┐
      │                             │
      ▼                             ▼
  ┌─────────────┐          ┌────────────────┐
  │ Browser 1   │          │ Browser 2      │
  │ (User A)    │          │ (User B)       │
  │             │          │                │
  │ Comment     │          │ CommentsRealtime
  │ already     │          │ List receives   │
  │ in list     │          │ event          │
  │             │          │ append comment │
  │ ✅ Sees own │          │ setState()     │
  │ comment     │          │ ✅ Sees new   │
  │             │          │ comment        │
  └─────────────┘          └────────────────┘

Timeline:
0ms   ├─ User types and submits
10ms  ├─ Database INSERT
30ms  ├─ PostgreSQL broadcasts
50ms  ├─ WebSocket message
80ms  ├─ CommentsRealtimeList appends
120ms ├─ Profile auto-loaded
150ms └─ User B sees new comment
```

---

## Code Structure

### File Organization
```
lib/
├── widgets/
│   ├── like_count_listener.dart        ✅ NEW
│   ├── comments_realtime_list.dart     ✅ NEW
│   ├── like_button.dart                ✓ Existing
│   ├── comment_bottom_sheet.dart       ✓ Existing
│   ├── reel/
│   │   ├── reel_overlay.dart           ✏️ UPDATED
│   │   ├── reel_item.dart              ✓ Existing
│   │   └── ...
│   └── ...
├── services/
│   ├── like_service_v2.dart            ✓ Existing (unchanged)
│   ├── comment_service_v2.dart         ✓ Existing (unchanged)
│   ├── reel_service.dart               ✓ Existing (unchanged)
│   └── ...
└── ...
```

### Widget Dependencies
```
ReelOverlay
├── LikeCountListener (conditional)
│   └── Supabase Realtime Listener
└── Static like count (if not realtime)

CommentsRealtimeList
├── Supabase Realtime Listener
└── Profile data loader
```

---

## Integration Points

### Point 1: ReelOverlay Constructor
```dart
class ReelOverlay extends StatelessWidget {
  final String postId;
  final int likeCount;
  final bool useRealtimeLikes;  // ← NEW
  
  const ReelOverlay({
    required this.postId,
    required this.likeCount,
    this.useRealtimeLikes = false,  // ← DEFAULT OFF
  });
  
  // Build method conditionally renders:
  // - if useRealtimeLikes: LikeCountListener widget
  // - else: Text with static count
}
```

### Point 2: ReelItem Usage
```dart
class ReelItem extends StatefulWidget {
  @override
  build(context) {
    return ReelOverlay(
      post: post,
      useRealtimeLikes: true,  // ← ENABLE HERE
      // ... other params
    );
  }
}
```

### Point 3: CommentModal Usage
```dart
class CommentModal extends StatelessWidget {
  @override
  build(context) {
    return CommentsRealtimeList(
      postId: post.id,  // ← SIMPLE!
    );
  }
}
```

---

## Data Flow Diagram

### Request-Response Cycle

```
Client                    Supabase WebSocket         Database
  │                             │                        │
  ├──── Open WebSocket ─────────>                        │
  │                             │                        │
  │        <──── ACK ────────────│                        │
  │                             │                        │
  ├─ Subscribe to likes ──────────────────────────────────>
  │  (filter: post_id=123)      │                        │
  │                             │                        │
  │       <──── Initial Count ───│<────── SELECT COUNT ───│
  │       (from_likes: 42)       │                        │
  │                             │                        │
  │       <──── Subscription OK ─│                        │
  │                             │                        │
  [Waiting for changes...]       │                        │
  │                             │                        │
  User A: toggleLike(post)       │                        │
  │                             │                        │
  └─ Insert into likes ─────────────────────────────────>│
  │                             │<─ INSERT EVENT ────────│
  │                             │                        │
  │  <─ Realtime BROADCAST ──────│                        │
  │     (event: insert)          │                        │
  │     (new_record: {...})      │                        │
  │                             │                        │
  │ setState(() {count++})       │                        │
  │ Update UI with count: 43     │                        │
  │                             │                        │
  ✅ Rendered!                   │                        │
```

---

## State Management

### LikeCountListener State
```dart
class _LikeCountListenerState extends State<LikeCountListener> {
  int likeCount = 0;              // ← Current count
  bool _isLoaded = false;         // ← Loading state
  late RealtimeChannel _channel;  // ← Subscription channel
  
  @override
  void initState() {
    _loadInitial();     // Fetch current count from DB
    _subscribe();       // Start listening for changes
  }
  
  @override
  void dispose() {
    supabase.removeChannel(_channel);  // Clean up
    super.dispose();
  }
  
  // When update received: setState(() => likeCount++)
}
```

### CommentsRealtimeList State
```dart
class _CommentsRealtimeListState extends State<CommentsRealtimeList> {
  List<Map<String, dynamic>> comments = [];  // ← Comments list
  bool _isLoading = true;                    // ← Loading state
  late RealtimeChannel _channel;             // ← Subscription
  
  @override
  void initState() {
    _loadInitial();     // Load all existing comments
    _subscribe();       // Start listening for new ones
  }
  
  @override
  void dispose() {
    supabase.removeChannel(_channel);  // Clean up
    super.dispose();
  }
  
  // When new comment: fetch profile, append to list
}
```

---

## Event Types

### PostgreSQL Change Events

#### Insert Event (New Like)
```json
{
  "type": "postgres_changes",
  "event": "INSERT",
  "schema": "public",
  "table": "likes",
  "commit_timestamp": "2024-01-15T10:30:45Z",
  "new_record": {
    "id": "like-uuid",
    "post_id": "post-123",
    "user_id": "user-456",
    "created_at": "2024-01-15T10:30:45Z"
  }
}
```

**Action:** `likeCount++`

#### Delete Event (Unlike)
```json
{
  "type": "postgres_changes",
  "event": "DELETE",
  "schema": "public",
  "table": "likes",
  "commit_timestamp": "2024-01-15T10:31:00Z",
  "old_record": {
    "id": "like-uuid",
    "post_id": "post-123",
    "user_id": "user-456",
    "created_at": "2024-01-15T10:30:45Z"
  }
}
```

**Action:** `likeCount--`

#### Insert Event (New Comment)
```json
{
  "type": "postgres_changes",
  "event": "INSERT",
  "schema": "public",
  "table": "post_comments",
  "commit_timestamp": "2024-01-15T10:32:15Z",
  "new_record": {
    "id": "comment-uuid",
    "post_id": "post-123",
    "user_id": "user-456",
    "content": "Great post!",
    "created_at": "2024-01-15T10:32:15Z"
  }
}
```

**Action:** Fetch profile, append to list

---

## Rendering Timeline

### Initial Load → Real-Time Update Cycle

```
Time    State                           UI
────────────────────────────────────────────────────────
0ms     Widget: initializing           [Loading spinner...]
10ms    _loadInitial() called           [Loading spinner...]
20ms    Fetch initial count             [Loading spinner...]
50ms    Got count: 42                   [Loading spinner...]
60ms    _subscribe() called             [Loading spinner...]
70ms    Subscription active             [42 ❤️]
        
        (Waiting for changes...)
        
100ms   User A likes post
110ms   INSERT in database
130ms   PostgreSQL broadcasts
150ms   WebSocket message received
160ms   LikeCountListener callback      [43 ❤️] ← UPDATE!
170ms   setState(() => count++)
180ms   rebuild() called
190ms   Render new count                [43 ❤️]
```

---

## Memory Model

### Without Cleanup (❌ BAD)
```
initState()  subscribe()         dispose()  (never called removeChannel)
    │             │                   │
    ├────────────►│◄──────────────────┤
    │    Channel  │  Still active!    │
    │   running   │                   │
    │             │  Memory grows...  │
    │             │  200KB            │
    │             │  300KB            │
    │             │  400KB 💥 LEAK
```

### With Cleanup (✅ GOOD)
```
initState()  subscribe()       dispose()  removeChannel()
    │             │                │            │
    ├────────────►│◄──────────────┤            │
    │    Channel  │  Channel is   └───────────►│
    │   running   │  cleaned up      Memory freed!
    │             │  100KB (free)
```

---

## Latency Comparison

### Static Load (Polling Every 5 Seconds)
```
User A likes
    ↓ (instant)
User A sees +1
    ↓ (5 seconds max wait)
User B sees +1 ← 5000ms latency ⚠️

In worst case: 5000ms wait
```

### Real-Time Update (WebSocket)
```
User A likes
    ↓ (instant)
User A sees +1
    ↓ (broadcast: 30ms)
User B sees +1 ← 80ms latency ✅

In worst case: 100ms wait
```

**Speed Improvement:** 50x faster ⚡

---

## Configuration Modes

### Mode 1: Static Likes (Default)
```dart
ReelOverlay(
  likeCount: 42,
  useRealtimeLikes: false,  // Default
)
```
- ✓ Simple
- ✓ Fast initial load
- ✓ No subscription overhead
- ✗ Users don't see live updates

**Use case:** Feed scroll (many posts)

### Mode 2: Real-Time Likes (New)
```dart
ReelOverlay(
  useRealtimeLikes: true,
)
```
- ✓ Live updates
- ✓ Engaging UI
- ✓ Professional feel
- ✗ Subscription overhead (minimal)

**Use case:** Detail screens, single post

### Mode 3: Hybrid
```dart
// Feed: static
for (post in feed) {
  ReelOverlay(likeCount: post.likes)  // No realtime
}

// Detail: realtime
ReelOverlay(useRealtimeLikes: true)   // With realtime
```
- ✓ Best performance
- ✓ Best UX
- ✓ Best of both worlds

**Use case:** Production apps

---

## Troubleshooting Decision Tree

```
Real-time not working?
│
├─ Check: Is WebSocket connected?
│  ├─ No: Check network
│  └─ Yes: Continue...
│
├─ Check: Is Realtime enabled?
│  ├─ No: Enable in Supabase dashboard
│  └─ Yes: Continue...
│
├─ Check: Are RLS policies correct?
│  ├─ No: Add SELECT policy
│  └─ Yes: Continue...
│
├─ Check: Is removeChannel() called?
│  ├─ No: Add to dispose()
│  └─ Yes: Continue...
│
├─ Check: Is subscribe in initState?
│  ├─ No: Move from build()
│  └─ Yes: Continue...
│
└─ See REALTIME_TROUBLESHOOTING.md
```

---

## Success Indicators

### ✅ You'll Know It's Working When:
1. Like count updates instantly (no refresh)
2. Comments appear as people post them
3. Multiple browsers see same updates
4. No errors in console
5. Memory stays stable
6. WebSocket shows in DevTools

### ❌ Warning Signs:
1. Count doesn't update
2. Memory keeps growing
3. WebSocket shows "closed"
4. Errors in console
5. Need to refresh to see changes
6. Realtime only works 50% of time

---

**Visual Guide Complete! 🎨**

Now proceed to [REALTIME_QUICK_START.md](REALTIME_QUICK_START.md) for implementation! 🚀
