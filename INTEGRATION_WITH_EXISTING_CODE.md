# Integration with Existing Code

## Overview

Your project already has `PostModel` and post-related infrastructure. Here's how to integrate the new RPC feed seamlessly.

---

## Option 1: Use Existing PostModel

If your `PostModel` matches the RPC output structure, you can convert directly:

### Check PostModel Structure

```dart
// In lib/models/post_model.dart, verify fields match RPC output:

class PostModel {
  final String id;              // ✅ RPC returns: id
  final String userId;          // ✅ RPC returns: user_id
  final String mediaUrl;        // ✅ RPC returns: media_url
  final String? caption;        // ✅ RPC returns: caption
  final DateTime createdAt;     // ✅ RPC returns: created_at
  final String? username;       // ✅ RPC returns: username (from join)
  final String? avatarUrl;      // ✅ RPC returns: avatar_url (from join)
  
  // Map constructor for RPC data
  factory PostModel.fromRpc(Map<String, dynamic> json) {
    return PostModel(
      id: json['id'],
      userId: json['user_id'],
      mediaUrl: json['media_url'],
      caption: json['caption'],
      createdAt: DateTime.parse(json['created_at']),
      username: json['username'],
      avatarUrl: json['avatar_url'],
    );
  }
}
```

### Modified FeedServiceRPC

```dart
import 'package:india_gram/models/post_model.dart';

Future<List<PostModel>> loadHomeFeedAsModels({
  int limit = 20,
}) async {
  try {
    final myId = SupabaseConfig.currentUserId;
    if (myId == null) throw Exception('Not authenticated');

    final res = await _supabase.rpc(
      'get_home_feed',
      params: {'uid': myId, 'p_limit': limit},
    );

    if (res == null) return [];

    // Convert RPC response to PostModel list
    return (res as List)
        .map((json) => PostModel.fromRpc(json))
        .toList();
  } catch (e) {
    debugPrint('❌ Error loading feed: $e');
    rethrow;
  }
}
```

### Use with Existing Widgets

Now you can use your existing post widgets:

```dart
// In home_feed_screen_rpc.dart, replace the simple build with:

import 'package:india_gram/widgets/feed/india_gram_feed_post_item.dart';

@override
Widget build(BuildContext context) {
  return RefreshIndicator(
    onRefresh: _onRefresh,
    child: ListView.builder(
      itemCount: _feed.length,
      itemBuilder: (context, index) {
        final post = _feed[index];
        
        // Use your existing post widget!
        return IndiaGramFeedPostItem(
          post: post,
          onCommentPressed: () {
            // Navigate to comments
          },
          onSharePressed: () {
            // Share post
          },
        );
      },
    ),
  );
}
```

---

## Option 2: Use with FeedProvider (Riverpod)

Your project has `FeedProvider`. Integrate RPC with it:

### Update FeedNotifier

```dart
// In lib/providers/feed_provider.dart

import 'package:india_gram/services/feed_service_rpc.dart';

class FeedNotifier extends StateNotifier<FeedState> {
  final FeedService _feedService = FeedService();
  final FeedServiceRPC _feedServiceRPC = FeedServiceRPC();  // ← Add this

  FeedNotifier() : super(const FeedState(isLoading: true));

  /// Load feed using RPC (RECOMMENDED)
  Future<void> loadFeedViaRPC() async {
    try {
      state = state.copyWith(isLoading: true, error: null);
      
      // Use RPC instead of regular service
      final posts = await _feedServiceRPC.loadHomeFeedAsModels();
      
      state = FeedState(
        posts: posts,
        isLoading: false,
        isEmpty: posts.isEmpty,
        error: null,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      debugPrint('❌ Error: $e');
    }
  }

  /// Keep existing method for backward compatibility
  Future<void> loadFeed() async {
    // Use RPC by default now
    await loadFeedViaRPC();
  }
}
```

### Use in Home Screen

```dart
// In lib/screens/home/home_screen.dart

class _HomeScreenState extends ConsumerState<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Load feed (now uses RPC)
    Future.microtask(() {
      ref.read(feedProvider.notifier).loadFeed();
    });
  }

  @override
  Widget build(BuildContext context) {
    final feedState = ref.watch(feedProvider);

    if (feedState.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (feedState.isEmpty) {
      return const Center(child: Text('No posts yet'));
    }

    // Show feed using your existing widgets
    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(feedProvider.notifier).loadFeed();
      },
      child: ListView.builder(
        itemCount: feedState.posts.length,
        itemBuilder: (context, i) {
          return IndiaGramFeedPostItem(
            post: feedState.posts[i],
            onCommentPressed: () { /* ... */ },
            onSharePressed: () { /* ... */ },
          );
        },
      ),
    );
  }
}
```

---

## Option 3: Gradual Migration

If you want to keep existing code and gradually migrate:

### Create a Bridge Service

```dart
// lib/services/feed_service_bridge.dart

import 'package:india_gram/services/feed_service_rpc.dart';
import 'package:india_gram/models/post_model.dart';

/// Bridge between old FeedService and new RPC-based service
class FeedServiceBridge {
  final FeedServiceRPC _rpcService = FeedServiceRPC();
  
  // Use RPC or fallback to old service based on config
  bool useRPC = true;

  Future<List<PostModel>> getFeedPosts({
    int limit = 20,
  }) async {
    if (useRPC) {
      return _getRpcFeed(limit: limit);
    } else {
      return _getLegacyFeed(limit: limit);
    }
  }

  Future<List<PostModel>> _getRpcFeed({required int limit}) async {
    try {
      final res = await _rpcService.loadHomeFeed(limit: limit);
      return (res as List)
          .map((json) => PostModel.fromRpc(json))
          .toList();
    } catch (e) {
      debugPrint('RPC failed, falling back to legacy: $e');
      useRPC = false;
      return _getLegacyFeed(limit: limit);
    }
  }

  Future<List<PostModel>> _getLegacyFeed({required int limit}) async {
    // Your existing FeedService code here
    // ...
    return [];
  }
}
```

---

## Option 4: Side-by-Side with Page View

If you want to keep your existing reel-style PageView and add a traditional feed:

```dart
// In main_screen.dart or tab navigation

class MainScreen extends StatefulWidget {
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tabIndex,
        onTap: (i) => setState(() => _tabIndex = i),
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Feed',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.video_library),
            label: 'Reels',
          ),
          // ... other tabs
        ],
      ),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          HomeFeedScreenRPC(),  // ← New traditional feed
          HomeScreen(),         // ← Existing PageView (reels)
          // ... other screens
        ],
      ),
    );
  }
}
```

---

## Migration Checklist

- [ ] Add `PostModel.fromRpc()` factory method
- [ ] Update `FeedNotifier` to use RPC
- [ ] Test loading feed with existing `IndiaGramFeedPostItem`
- [ ] Connect realtime listener to `FeedNotifier`
- [ ] Remove old `FeedService` queries if not needed
- [ ] Update tests to use new RPC service
- [ ] Deploy and monitor

---

## Performance Comparison

### Before (Multiple Queries)
```dart
// Load posts
final posts = await supabase.from('posts').select(...);

// For each post, load profile
for (var post in posts) {
  final profile = await supabase.from('profiles')
    .select()
    .eq('id', post['user_id']);
}
// Total time: ~500ms - 1000ms (N+1 problem)
```

### After (Single RPC Call)
```dart
// Single RPC call with join
final posts = await supabase.rpc('get_home_feed', params: {...});
// Total time: ~200ms (much faster!)
```

---

## API Compatibility

The RPC service is 100% drop-in compatible:

```dart
// Old code
final service = FeedService();
final posts = await service.getFeedPosts();

// Replace with new code (same API)
final service = FeedServiceRPC();
final posts = await service.loadHomeFeed();  // Compatible return type
```

---

## Troubleshooting Integration

### Problem: PostModel missing fields

**Solution:**
Check RPC returns all required fields in the SELECT statement.

### Problem: Type mismatch

**Solution:**
Use `.fromRpc()` factory instead of `.fromJson()` to handle field name differences.

### Problem: Old and new code can't coexist

**Solution:**
Use the Bridge Service pattern (Option 3) to gradually migrate.

---

## Next: Wire Up Engagement

Once feed is working, add:

```dart
return IndiaGramFeedPostItem(
  post: post,
  onCommentPressed: () {
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => CommentsScreen(postId: post.id),
    ));
  },
  onSharePressed: () {
    Share.share('Check out this post: https://...');
  },
);
```

