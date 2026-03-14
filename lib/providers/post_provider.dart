import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/post_model.dart';
import '../services/like_service.dart';

/// 🎯 POSTS PROVIDER - Global Sync Hub
/// Single source of truth for all posts.
/// 
/// ✅ Design Principles:
/// - Load once from RPC
/// - Listen to posts table realtime
/// - Apply DB updates immediately
/// - Only update isLiked locally (UI feedback)
/// - Never manually change counts
/// - One listener, no per-user channels
final postsProvider = StateNotifierProvider<PostsNotifier, List<PostModel>>(
  (ref) => PostsNotifier(),
);

class PostsNotifier extends StateNotifier<List<PostModel>> {
  final supabase = Supabase.instance.client;
  final _likeService = LikeService();
  RealtimeChannel? _countsChannel;
  static const int _pageSize = 20;
  bool _supportsCursorHomeFeed = true;

  DateTime? _nextCursor;
  bool _hasMore = true;
  bool _isLoadingMore = false;

  PostsNotifier() : super([]) {
    _load();
    _listen();
  }

  bool get hasMore => _hasMore;
  bool get isLoadingMore => _isLoadingMore;

  /// 📥 Load feed once from RPC
  Future<void> _load() async {
    try {
      _nextCursor = null;
      _hasMore = true;
      final page = await _fetchFeedPage(cursor: null);
      state = page;
      if (page.isNotEmpty) {
        _nextCursor = page.last.createdAt;
      }
      _hasMore = page.length >= _pageSize;

      await _rehydrateCountsFromSourceTables();

      debugPrint('✅ Loaded ${state.length} posts');
    } catch (e) {
      debugPrint('❌ Load error: $e');
      state = [];
    }
  }

  Future<void> refresh() async {
    await _load();
  }

  Future<bool> loadMore() async {
    if (_isLoadingMore || !_hasMore) return false;

    _isLoadingMore = true;
    try {
      final page = await _fetchFeedPage(cursor: _nextCursor);
      if (page.isEmpty) {
        _hasMore = false;
        return false;
      }

      final existingIds = state.map((post) => post.id).toSet();
      final newPosts = [
        for (final post in page)
          if (!existingIds.contains(post.id)) post,
      ];

      if (newPosts.isEmpty) {
        _hasMore = false;
        return false;
      }

      state = [...state, ...newPosts];
      _nextCursor = page.last.createdAt;
      _hasMore = page.length >= _pageSize;

      await _rehydrateCountsForPostIds(newPosts.map((post) => post.id).toList());
      return true;
    } catch (e) {
      debugPrint('❌ Load more error: $e');
      return false;
    } finally {
      _isLoadingMore = false;
    }
  }

  Future<List<PostModel>> _fetchFeedPage({DateTime? cursor}) async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) {
      return [];
    }

    final stopwatch = Stopwatch()..start();

    List<PostModel> posts;
    try {
      posts = await _callHomeFeedRpcWithFallback(uid: uid, cursor: cursor);
    } catch (e) {
      rethrow;
    }

    stopwatch.stop();

    debugPrint(
      '⏱️ [FeedPage] fetched=${posts.length} cursor=${cursor?.toIso8601String() ?? 'null'} durationMs=${stopwatch.elapsedMilliseconds}',
    );

    return posts;
  }

  bool _isMissingCursorHomeFeedSignature(Object error) {
    final message = error.toString();
    return message.contains('PGRST202') && message.contains('get_home_feed');
  }

  Future<List<PostModel>> _callHomeFeedRpcWithFallback({
    required String uid,
    required DateTime? cursor,
  }) async {
    if (_supportsCursorHomeFeed) {
      try {
        final res = await supabase.rpc(
          'get_home_feed',
          params: {
            'uid': uid,
            'p_limit': _pageSize,
            'p_cursor': cursor?.toIso8601String(),
          },
        );
        return (res as List)
            .map((e) => PostModel.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (e) {
        if (!_isMissingCursorHomeFeedSignature(e)) rethrow;
        _supportsCursorHomeFeed = false;
        debugPrint('⚠️ [FeedPage] Falling back to legacy get_home_feed signature');
      }
    }

    if (cursor != null) {
      return [];
    }

    final attempts = <Future<dynamic> Function()>[
      () => supabase.rpc(
            'get_home_feed',
            params: {'uid': uid, 'p_limit': _pageSize},
          ),
      () => supabase.rpc(
            'get_home_feed',
            params: {'uid': uid},
          ),
      () => supabase.rpc('get_home_feed'),
    ];

    Object? lastError;
    for (final attempt in attempts) {
      try {
        final res = await attempt();
        return (res as List)
            .map((e) => PostModel.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (e) {
        lastError = e;
      }
    }

    if (lastError != null) throw lastError;
    return [];
  }

  /// 🔔 Listen to posts table for ALL updates
  /// One channel, no per-user complexity
  void _listen() {
    _countsChannel = supabase
        .channel('posts-sync')
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'posts',
          callback: (p) => _apply(p.newRecord),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'likes',
          callback: (p) {
            final postId = _extractPostId(p.newRecord);
            if (postId != null) {
              _syncCountsFromSourceTables(postId);
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.delete,
          schema: 'public',
          table: 'likes',
          callback: (p) {
            final postId = _extractPostId(p.oldRecord);
            if (postId != null) {
              _syncCountsFromSourceTables(postId);
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'comments',
          callback: (p) {
            final postId = _extractPostId(p.newRecord);
            if (postId != null) {
              _syncCountsFromSourceTables(postId);
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.delete,
          schema: 'public',
          table: 'comments',
          callback: (p) {
            final postId = _extractPostId(p.oldRecord);
            if (postId != null) {
              _syncCountsFromSourceTables(postId);
            }
          },
        )
        .subscribe();
  }

  String? _extractPostId(Map<String, dynamic> record) {
    final raw = record['post_id'];
    return raw?.toString();
  }

  Future<void> _syncCountsFromSourceTables(String postId) async {
    try {
      final likesRows = await supabase
          .from('likes')
          .select('post_id')
          .eq('post_id', postId);

      final commentsRows = await supabase
          .from('comments')
          .select('post_id')
          .eq('post_id', postId);

      _apply({
        'id': postId,
        'likes_count': (likesRows as List).length,
        'comments_count': (commentsRows as List).length,
      });
    } catch (e) {
      debugPrint('⚠️ Count refresh failed for $postId: $e');
    }
  }

  Future<void> _rehydrateCountsFromSourceTables() async {
    final postIds = state.map((post) => post.id).toList();
    if (postIds.isEmpty) return;

    await _rehydrateCountsForPostIds(postIds);
  }

  Future<void> _rehydrateCountsForPostIds(List<String> postIds) async {
    if (postIds.isEmpty) return;

    try {
      // Use source-of-truth tables to avoid stale counter drift on refresh.
      final likesRows = await supabase
          .from('likes')
          .select('post_id')
          .inFilter('post_id', postIds);

      final commentsRows = await supabase
          .from('comments')
          .select('post_id')
          .inFilter('post_id', postIds);

      final likesByPost = <String, int>{};
      for (final row in (likesRows as List)) {
        final data = row as Map<String, dynamic>;
        final postId = data['post_id']?.toString();
        if (postId == null) continue;
        likesByPost[postId] = (likesByPost[postId] ?? 0) + 1;
      }

      final commentsByPost = <String, int>{};
      for (final row in (commentsRows as List)) {
        final data = row as Map<String, dynamic>;
        final postId = data['post_id']?.toString();
        if (postId == null) continue;
        commentsByPost[postId] = (commentsByPost[postId] ?? 0) + 1;
      }

      state = [
        for (final post in state)
          post.copyWith(
            likesCount: likesByPost[post.id] ?? 0,
            commentsCount: commentsByPost[post.id] ?? 0,
          ),
      ];
    } catch (e) {
      debugPrint('⚠️ Startup count hydration failed: $e');
    }
  }

  /// 🔄 Apply database updates to state
  /// This runs when DB triggers update posts table
  void _apply(Map<String, dynamic> j) {
    final id = j['id'] as String?;
    if (id == null) return;

    state = [
      for (final p in state)
        if (p.id == id)
          p.copyWith(
            likesCount: j['likes_count'] as int? ?? p.likesCount,
            commentsCount: j['comments_count'] as int? ?? p.commentsCount,
          )
        else
          p
    ];

    debugPrint('✅ Updated: $id (likes=${j['likes_count']}, comments=${j['comments_count']})');
  }

  /// 👍 Set isLiked for UI feedback ONLY
  /// Counts update automatically from _apply()
  void setLiked(String id, bool v) {
    state = [
      for (final p in state)
        if (p.id == id) p.copyWith(isLiked: v) else p
    ];
  }

  /// 💬 Bump commentsCount locally for immediate UI feedback.
  /// DB triggers/realtime can still overwrite the exact value via _apply().
  void bumpCommentsCount(String postId, int delta) {
    if (delta == 0) return;
    state = [
      for (final p in state)
        if (p.id == postId)
          p.copyWith(
            commentsCount: (p.commentsCount + delta) < 0 ? 0 : (p.commentsCount + delta),
          )
        else
          p,
    ];
  }

  /// 🗑️ Delete post from feed
  void deletePost(String postId) {
    state = [
      for (final p in state)
        if (p.id != postId) p,
    ];

    debugPrint('✅ Deleted: $postId');
  }

  /// 📍 Get single post
  PostModel? getPost(String postId) {
    try {
      return state.firstWhere((p) => p.id == postId);
    } catch (e) {
      return null;
    }
  }

  /// 🔄 Upsert posts into central store (used by reels/profile/discover flows)
  void upsertPosts(List<PostModel> incomingPosts) {
    if (incomingPosts.isEmpty) return;

    final byId = {
      for (final post in state) post.id: post,
    };

    for (final post in incomingPosts) {
      final existing = byId[post.id];
      byId[post.id] = existing?.copyWith(
            user: post.user,
            type: post.type,
            mediaUrl: post.mediaUrl,
            thumbnailUrl: post.thumbnailUrl,
            caption: post.caption,
            hashtags: post.hashtags,
            audioName: post.audioName,
        likesCount: post.likesCount > existing.likesCount
          ? post.likesCount
          : existing.likesCount,
        commentsCount: post.commentsCount > existing.commentsCount
          ? post.commentsCount
          : existing.commentsCount,
        sharesCount: post.sharesCount > existing.sharesCount
          ? post.sharesCount
          : existing.sharesCount,
        viewsCount: post.viewsCount > existing.viewsCount
          ? post.viewsCount
          : existing.viewsCount,
            createdAt: post.createdAt,
            aspectRatio: post.aspectRatio,
          ) ??
          post;
    }

    state = byId.values.toList();
  }

  /// 👍 Like post
  Future<void> like(String postId) async {
    final current = getPost(postId);
    final wasLiked = current?.isLiked ?? false;

    if (!wasLiked) {
      state = [
        for (final p in state)
          if (p.id == postId)
            p.copyWith(
              isLiked: true,
              likesCount: p.likesCount + 1,
            )
          else
            p,
      ];
    }

    try {
      // Call backend
      await _likeService.like(postId);

      // Ensure exact DB-authoritative count
      await _syncCountsFromSourceTables(postId);
      
      debugPrint('✅ Liked post: $postId');
    } catch (e) {
      final isDuplicateLike = e.toString().contains('23505');
      if (isDuplicateLike) {
        await _syncCountsFromSourceTables(postId);
        debugPrint('ℹ️ Like already exists for post: $postId');
        return;
      }

      debugPrint('❌ Like error: $e');
      // Revert on error
      setLiked(postId, wasLiked);
      state = [
        for (final p in state)
          if (p.id == postId)
            p.copyWith(
              likesCount: wasLiked ? p.likesCount : (p.likesCount > 0 ? p.likesCount - 1 : 0),
            )
          else
            p,
      ];
    }
  }

  /// 👎 Unlike post
  Future<void> unlike(String postId) async {
    final current = getPost(postId);
    final wasLiked = current?.isLiked ?? false;

    if (wasLiked) {
      state = [
        for (final p in state)
          if (p.id == postId)
            p.copyWith(
              isLiked: false,
              likesCount: p.likesCount > 0 ? p.likesCount - 1 : 0,
            )
          else
            p,
      ];
    }

    try {
      // Call backend
      await _likeService.unlike(postId);

      // Ensure exact DB-authoritative count
      await _syncCountsFromSourceTables(postId);
      
      debugPrint('✅ Unliked post: $postId');
    } catch (e) {
      debugPrint('❌ Unlike error: $e');
      // Revert on error
      setLiked(postId, wasLiked);
      state = [
        for (final p in state)
          if (p.id == postId)
            p.copyWith(
              likesCount: wasLiked ? p.likesCount + 1 : p.likesCount,
            )
          else
            p,
      ];
    }
  }

  @override
  void dispose() {
    final channel = _countsChannel;
    if (channel != null) {
      supabase.removeChannel(channel);
      _countsChannel = null;
    }
    super.dispose();
  }
}
