# Home Feed - Visual Implementation Guide

## 🏗️ Architecture Diagram

```
┌─────────────────────────────────────────────────────────────┐
│                     Flutter App UI Layer                      │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  HomeFeedScreenRPC Widget                                   │
│  ├─ AppBar ("IndiaGram" title)                             │
│  ├─ RefreshIndicator (pull down to refresh)               │
│  └─ ListVie w.builder                                       │
│     ├─ Post 1 (User A's own post)                         │
│     ├─ Post 2 (User B's post - A follows B)              │
│     ├─ Post 3 (User A's post)                            │
│     └─ Post N (...)                                       │
│                                                              │
└──────┬──────────────────────────────────────────────────────┘
       │
       │ RPC Call                    Realtime Subscription
       │ (load feed)                 (listen for new posts)
       ▼                             ▼
┌─────────────────────────────────────────────────────────────┐
│              Service Layer (Dart Services)                   │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  FeedServiceRPC                FeedRealtimeListener         │
│  │                             │                            │
│  └─ loadHomeFeed()             └─ startListening()         │
│  └─ loadHomeFeedPaginated()    └─ stopListening()         │
│                                └─ isListening              │
│                                                              │
└──────┬──────────────────────────────────────────────────────┘
       │
       │ supabase.rpc()              Channel subscription
       │                             RealtimeChannel
       ▼                             ▼
┌─────────────────────────────────────────────────────────────┐
│            Supabase Realtime & Backend Services             │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  RPC Function: get_home_feed()                             │
│  │                                                          │
│  └─ SELECT posts.* + profiles.* FILTERED BY:              │
│     ├─ user_id = current_user (own posts)                 │
│     └─ user_id IN followed users (approved only)          │
│                                                              │
│  Realtime: PostgreSQL changes                             │
│  │                                                          │
│  └─ LISTEN on posts.INSERT events                         │
│     └─ NOTIFY subscribers when new post inserted          │
│                                                              │
└──────┬──────────────────────────────────────────────────────┘
       │
       │ SELECT + JOIN           INSERT event
       │                         notification
       ▼                         ▼
┌─────────────────────────────────────────────────────────────┐
│                 PostgreSQL Database Layer                    │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  posts table                  followers table              │
│  ├─ id (PK)                  ├─ follower_id              │
│  ├─ user_id (FK)             ├─ following_id             │
│  ├─ media_url                ├─ status ('approved')      │
│  ├─ caption                  └─ created_at               │
│  └─ created_at                                            │
│                                                              │
│  profiles table                                            │
│  ├─ id (PK)                                              │
│  ├─ username                                             │
│  ├─ avatar_url                                           │
│  └─ ...                                                   │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

---

## 📱 UI Flow Diagram

```
┌─────────────────────────────────────┐
│  User Opens Home Screen              │
└────────┬──────────────────────────────┘
         │
         ▼
┌─────────────────────────────────────┐
│  Show Loading Spinner                │
│  (while fetching from RPC)           │
└────────┬──────────────────────────────┘
         │
         ├─── [If Error] ────────────────────────┐
         │                                        ▼
         │                          ┌──────────────────────────┐
         │                          │ Show Error Message       │
         │                          │ + Retry Button           │
         │                          │                          │
         │                          │ User clicks Retry ──────┐
         │                          └──────────────────────────┘
         │                                         │
         │                                         └─ Loop back up
         │
         ├─── [If Empty] ─────────────────────────┐
         │                                         ▼
         │                         ┌──────────────────────────┐
         │                         │ Show Empty State:        │
         │                         │ "No posts yet"           │
         │                         │ "Follow people..."       │
         │                         │ [Discover Button]        │
         │                         └──────────────────────────┘
         │
         └─── [If Success] ────────────────────────┐
                                                   ▼
                        ┌──────────────────────────────────────┐
                        │  Show Feed (ListView)                │
                        │                                      │
                        │  ┌────────────────────────────────┐  │
                        │  │ Post #1                        │  │
                        │  │ ├─ Avatar + Username           │  │
                        │  │ ├─ Image                       │  │
                        │  │ ├─ [Like][Comment][Share][Save]│  │
                        │  │ └─ Caption                     │  │
                        │  └────────────────────────────────┘  │
                        │                                      │
                        │  ┌────────────────────────────────┐  │
                        │  │ Post #2                        │  │
                        │  │ ...                            │  │
                        │  └────────────────────────────────┘  │
                        │                                      │
                        │  [Scroll down to load more]         │
                        │  [Pull down to refresh]             │
                        │                                      │
                        └────────────────────┬─────────────────┘
                                             │
                                             ▼
                        ┌──────────────────────────────────────┐
                        │ Realtime Listener Active             │
                        │ (Green dot in AppBar = connected)    │
                        │                                      │
                        │ [New post created]                  │
                        │     │                                │
                        │     ▼                                │
                        │ [Notification fires]                │
                        │     │                                │
                        │     ▼                                │
                        │ [Feed refreshes]                    │
                        │     │                                │
                        │     ▼                                │
                        │ [New post appears at top]           │
                        │                                      │
                        └──────────────────────────────────────┘
```

---

## 🔄 Data Flow Diagram

### Initial Load Sequence

```
User                AppBar               FeedService          RPC Func        Database
 │                   │                      │                  │              │
 │ Open App          │                      │                  │              │
 ├────────────────────────────────────────►│                  │              │
 │                   │                      │ loadHomeFeed()   │              │
 │                   │                      ├─────────────────►│              │
 │                   │                      │                  │ SELECT...    │
 │                   │                      │                  ├─────────────►│
 │   [Loading]       │                      │                  │ posts +      │
 │                   │ (Spinner shows)      │                  │ profiles     │
 │                   │                      │                  │              │
 │                   │                      │                  │◄─────────────┤
 │                   │                      │◄─────────────────┤              │
 │                   │                      │ List<Map> result│              │
 │   [Loaded]        │                      │                  │              │
 │◄────────────────────────────────────────┤                  │              │
 │                   │ (Posts displayed)    │                  │              │
 │                   │                      │                  │              │
 └────────────────────────────────────────────────────────────────────────────┘
         Time: ~200ms
```

### Realtime Update Sequence  

```
User B              PostCreation        Realtime Channel    Database         User A App
 │                      │                    │                 │               │
 │ Creates Post         │                    │                 │               │
 ├─────────────────────►│                    │                 │               │
 │                      │ INSERT post        │                 │               │
 │                      ├────────────────────────────────────►│               │
 │                      │                    │ NOTIFY          │               │
 │                      │                    ├────────────────►│  [Listening] │
 │                      │                    │ subscription    │               │
 │                      │                    │◄────────────────┤               │
 │  [Post created ✓]    │                    │ INSERT event    │               │
 │                      │                    │ received        │               │
 │                      │                    │                 │  [Callback]   │
 │                      │                    │                 │  fired        │
 │                      │                    │                 │  refresh!     │
 │                      │                    │                 │  ├──────────►│
 │                      │                    │                 │  │ RPC call │
 │                      │                    │                 │  ├─────────►│
 │                      │                    │                 │  │ SELECT  │
 │                      │                    │                 │  │◄────────┤
 │                      │                    │                 │  │ [New post
 │                      │                    │                 │  │  in list]
 │                      │                    │                 │  │
 │                      │                    │                 │◄──── UI
 │                      │                    │                 │   updates
 │                      │                    │    [Post        │
 │                      │                    │     appears]    │
 │  App updated         │                    │                 │
 │  in real-time ✓      │                    │                 │
 │                      │                    │                 │               │
 └────────────────────────────────────────────────────────────────────────────┘
      Time: ~300-500ms (end-to-end)
```

---

## 🎯 State Machine Diagram

```
                    START
                     │
                     ▼
            ┌────────────────┐
            │  INITIALIZING  │
            │ - Create service
            │ - Start realtime listener
            └────────┬───────┘
                     │
                     ▼
            ┌────────────────┐
            │    LOADING     │
            │ - Call RPC
            │ - Show spinner
            └────┬───────┬──┘
                 │       │
        [SUCCESS]│       │[ERROR]
                 │       │
                 ▼       ▼
         ┌──────────┐  ┌─────────────┐
         │   DATA   │  │    ERROR    │
         │ - Show   │  │ - Show error│
         │ ListView │  │ - Retry btn │
         │ - Check  │  └──────┬──────┘
         │ realtime │         │
         │ status   │   [Retry]
         └──┬───┬──┘         │
            │   │            │
       [Pull│   │[Realtime   │
       Ref] │   │ event]     │
            │   │            │
            ▼   ▼            │
         REFRESH ────────────┘
            │
            │ → Back to LOADING
            │
        REPEAT
```

---

## 🔍 Post Data Structure

### What RPC Returns

```javascript
[
  {
    // From posts table:
    "id": "550e8400-e29b-41d4-a716-446655440000",
    "user_id": "660e8400-e29b-41d4-a716-446655440000",
    "media_url": "https://...",
    "caption": "My amazing post!",
    "created_at": "2024-02-09T10:30:00Z",
    
    // From profiles table (via JOIN):
    "username": "john_doe",
    "avatar_url": "https://..."
  },
  
  // ... more posts
]
```

### How It Goes to Widget

```
RPC Response (Map<String, dynamic>)
    │
    ├─ feed.printSummary()  (Debug)
    │
    ├─ ListView.builder()
    │    │
    │    └─ itemBuilder(context, index)
    │         │
    │         ├─ post = feed[index]
    │         │
    │         └─ PostCard(
    │              username: post['username'],
    │              avatar: post['avatar_url'],
    │              image: post['media_url'],
    │              caption: post['caption'],
    │              createdAt: post['created_at'],
    │            )
    │
    └─ Rendered on Screen ✅
```

---

## 🌍 Realtime Subscription Diagram

```
┌──────────────────────────────────────────────────────────┐
│  Supabase Realtime Connection (WebSocket)                │
├──────────────────────────────────────────────────────────┤
│                                                          │
│  Client (Flutter App)           Server (Supabase)        │
│       │                               │                  │
│       │ SUBSCRIBE                    │                  │
│       │ (channel: 'public:posts')    │                  │
│       ├─────────────────────────────►│                  │
│       │                               │                  │
│       │ ◄─ CONFIRM                   │                  │
│       │◄──────────────────────────────┤                  │
│       │                               │                  │
│       │ [Waiting for events]          │                  │
│       │ 🟢 Connected                  │                  │
│       │                               │                  │
│       │                   [INSERT post]                  │
│       │                        │                          │
│       │                   [NOTIFY]                       │
│       │ ◄─ INSERT event ◄─────┤                          │
│       │ {                       │                         │
│       │  new_record: {...},     │                         │
│       │  operation: "INSERT"    │                         │
│       │ }                       │                         │
│       │                               │                  │
│       │ [Callback triggered]         │                  │
│       │ _onNewPost?.call()           │                  │
│       │       │                       │                  │
│       │       └─ refreshFeed()        │                  │
│       │                               │                  │
│       └─ New feed loaded ──────────────────────────────►│
│       │ UI updates                                        │
│       │ 🟢 Post appears in feed                          │
│       │                               │                  │
│       │ Listens for more events...    │                  │
│       │                               │                  │
└──────────────────────────────────────────────────────────┘
```

---

## 🧵 Threading & Async Flow

```
Main Thread (UI)          Background Thread (IO)
      │                           │
      │                           │
      ├─ LoadHomeFeed()          │
      │      │                    │
      │      └─ async/await ─────►│ Network call to
      │                           │ Supabase RPC
      │   [UI Frozen? No!]        │
      │   [Spinner shows]         │
      │                           │
      │                     [Data fetched
      │                      from database]
      │                           │
      │                     JSON parsed
      │◄─────────────────────────┤
      │
      ├─ setState(feed = data)
      │
      ├─ build()
      │
      ├─ ListView renders posts
      │
      └─ UI shows feed ✓
```

---

## 📊 Performance Timeline

```
Timeline for Feed Load:

  0ms ────────────────────────────────────────────
      │ User taps Home
      │
   10ms ─────────────────────────────────────────
      │ FeedServiceRPC.loadHomeFeed() called
      │ RPC params prepared
      │
   50ms ─────────────────────────────────────────
      │ HTTP request sent to Supabase
      │ Network latency
      │
  150ms ─────────────────────────────────────────
      │ Database query executed
      │ 20 posts fetched
      │
  200ms ─────────────────────────────────────────
      │ RPC response received
      │ JSON parsed to List<Map>
      │
  250ms ─────────────────────────────────────────
      │ setState() called
      │ build() triggered
      │
  300ms ─────────────────────────────────────────
      │ ListView renders 20 items
      │ Images start loading
      │
  500ms ─────────────────────────────────────────
      │ Images cached
      │ Feed fully visible ✓
      │
Total: ~500ms (perceived time)
```

---

## 🔐 Security & RLS Flow

```
User A wants feed:

    GET home_feed(user_a_id)
           │
           ▼
    PostgreSQL Function
           │
           ├─ SELECT posts WHERE
           │  ├─ user_id = user_a_id ─── (own posts)
           │  └─ user_id IN (
           │     SELECT following_id
           │     FROM followers
           │     WHERE follower_id = user_a_id
           │     AND status = 'approved'
           │  )  ─── (followed users' posts only)
           │
           ├─ JOIN profiles
           │
           └─ Return results
                   │
                   ▼
    RLS Policies Apply:
    ├─ Current user = user_a? ✓
    ├─ Reading posts table ✓
    ├─ User's own records only ✓
    └─ No access to private data ✓
```

---

## ✨ Feature Interaction Map

```
┌─────────────────────────────────────────┐
│  HomeFeedScreenRPC (Main Widget)         │
├─────────────────────────────────────────┤
│                                         │
│  ┌─────────────────────────────────┐   │
│  │ FeedServiceRPC ◄─────────┐      │   │
│  │ └─ loadHomeFeed()         │      │   │
│  │ └─ loadHomeFeedPaginated()│      │   │
│  └──────────────┬───────────┘      │   │
│                 │                   │   │
│                 ├─ On init()        │   │
│                 ├─ On refresh()     │   │
│                 └─ Pagination       │   │
│                                     │   │
│  ┌─────────────────────────────────┐   │
│  │ FeedRealtimeListener ◄───────┐  │   │
│  │ └─ startListening()           │  │   │
│  │ └─ stopListening()            │  │   │
│  │ └─ isListening                │  │   │
│  └──────────────┬────────────────┘  │   │
│                 │                   │   │
│                 ├─ On init()        │   │
│                 ├─ New post trigger │   │
│                 └─ On dispose()     │   │
│                                     │   │
│  UI Components:                     │   │
│  ├─ AppBar (+ realtime indicator)  │   │
│  ├─ RefreshIndicator               │   │
│  ├─ ListView.builder               │   │
│  ├─ PostCard widgets               │   │
│  ├─ Error state                    │   │
│  └─ Empty state                    │   │
│                                     │   │
└────┬────────────────────────────────┘   │
     │                                    │
     └─ Database (Supabase)              │
        ├─ RPC: get_home_feed()         │
        ├─ Realtime: posts.INSERT       │
        └─ Tables: posts, profiles,     │
           followers                     │
                                         │
└─────────────────────────────────────────┘
```

---

This visual guide helps understand the architecture without reading code. Reference these diagrams when:
- 🏗️ Architecting - use Architecture diagram
- 📱 Designing UI - use UI Flow diagram
- 🔄 Debugging data - use Data Flow diagram
- 💾 Checking structure - use Post Data Structure
- ⏱️ Optimizing - use Performance Timeline

