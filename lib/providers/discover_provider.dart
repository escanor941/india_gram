import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/post_model.dart';
import '../models/user_model.dart';

enum DiscoverRankingMode { smart, trending }

class DiscoverState {
  final List<PostModel> posts;
  final bool isLoading;
  final bool isLoadingMore;
  final bool hasMore;
  final String? error;
  final DiscoverRankingMode rankingMode;
  final String? selectedHashtag;
  final List<String> availableHashtags;

  const DiscoverState({
    this.posts = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.hasMore = true,
    this.error,
    this.rankingMode = DiscoverRankingMode.smart,
    this.selectedHashtag,
    this.availableHashtags = const [],
  });

  DiscoverState copyWith({
    List<PostModel>? posts,
    bool? isLoading,
    bool? isLoadingMore,
    bool? hasMore,
    String? error,
    bool clearError = false,
    DiscoverRankingMode? rankingMode,
    String? selectedHashtag,
    bool clearSelectedHashtag = false,
    List<String>? availableHashtags,
  }) {
    return DiscoverState(
      posts: posts ?? this.posts,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasMore: hasMore ?? this.hasMore,
      error: clearError ? null : (error ?? this.error),
      rankingMode: rankingMode ?? this.rankingMode,
      selectedHashtag: clearSelectedHashtag
          ? null
          : (selectedHashtag ?? this.selectedHashtag),
      availableHashtags: availableHashtags ?? this.availableHashtags,
    );
  }
}

final discoverProvider = StateNotifierProvider<DiscoverNotifier, DiscoverState>(
  (ref) => DiscoverNotifier()..loadInitial(),
);

class DiscoverNotifier extends StateNotifier<DiscoverState> {
  DiscoverNotifier() : super(const DiscoverState());

  static const int _pageSize = 24;
  final SupabaseClient _supabase = Supabase.instance.client;

  Future<void> loadInitial() async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      posts: [],
      hasMore: true,
    );

    try {
      final posts = await _fetchPosts(offset: 0, limit: _pageSize);
      state = state.copyWith(
        posts: _sortPosts(posts),
        availableHashtags: _extractTopHashtags(posts),
        isLoading: false,
        hasMore: posts.length == _pageSize,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load discover feed: $e',
      );
    }
  }

  Future<void> refresh() => loadInitial();

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;

    state = state.copyWith(isLoadingMore: true, clearError: true);

    try {
      final nextPosts = await _fetchPosts(
        offset: state.posts.length,
        limit: _pageSize,
      );

      final mergedById = {
        for (final post in state.posts) post.id: post,
      };
      for (final post in nextPosts) {
        mergedById[post.id] = post;
      }
      final mergedPosts = mergedById.values.toList();

      state = state.copyWith(
        posts: _sortPosts(mergedPosts),
        availableHashtags: _extractTopHashtags(mergedPosts),
        isLoadingMore: false,
        hasMore: nextPosts.length == _pageSize,
      );
    } catch (e) {
      state = state.copyWith(
        isLoadingMore: false,
        error: 'Failed to load more content: $e',
      );
    }
  }

  Future<void> selectHashtag(String? hashtag) async {
    final normalized = hashtag == null || hashtag.isEmpty ? null : hashtag;
    if (state.selectedHashtag == normalized) return;

    state = state.copyWith(selectedHashtag: normalized);
    await loadInitial();
  }

  Future<void> incrementViewCount(String postId) async {
    state = state.copyWith(
      posts: [
        for (final post in state.posts)
          if (post.id == postId)
            post.copyWith(viewsCount: post.viewsCount + 1)
          else
            post,
      ],
    );

    try {
      await _supabase.rpc(
        'record_post_view_once_per_day',
        params: {'p_post_id': postId},
      );
    } catch (e) {
      debugPrint('⚠️ Discover view RPC fallback: $e');
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        return;
      }

      try {
        await _supabase.rpc(
          'record_post_view',
          params: {
            'p_user_id': userId,
            'p_post_id': postId,
          },
        );
      } catch (inner) {
        debugPrint('⚠️ Discover view increment failed: $inner');
      }
    }
  }

  Future<void> setRankingMode(DiscoverRankingMode mode) async {
    if (state.rankingMode == mode) return;
    state = state.copyWith(rankingMode: mode);
    await loadInitial();
  }

  Future<List<PostModel>> _fetchPosts({
    required int offset,
    required int limit,
  }) async {
    try {
      final rpcResponse = await _supabase.rpc(
        'get_public_discover_feed',
        params: {
          'p_limit': limit,
          'p_offset': offset,
          'p_mode': state.rankingMode == DiscoverRankingMode.trending
              ? 'trending'
              : 'smart',
          'p_hashtag': state.selectedHashtag,
        },
      );

      final rpcRows =
          List<Map<String, dynamic>>.from((rpcResponse as List?) ?? const []);
      return rpcRows.map(_mapRpcRowToPost).toList();
    } catch (e) {
      debugPrint(
          '⚠️ Discover RPC unavailable, falling back to direct query: $e');
    }

    final to = offset + limit - 1;

    var query = _supabase
        .from('posts')
        .select(
          'id, user_id, media_url, thumbnail_url, caption, post_type, likes_count, comments_count, views_count, created_at, author:profiles!posts_user_id_fkey(username, profile_photo_url, is_private)',
        )
        .eq('author.is_private', false)
        .inFilter('post_type', ['image', 'video']).range(offset, to);

    query = query.order('created_at', ascending: false);

    final response = await query;
    final rows = List<Map<String, dynamic>>.from(response as List);
    var posts = rows.map(_mapRowToPost).toList();

    final selectedTag = state.selectedHashtag;
    if (selectedTag != null && selectedTag.isNotEmpty) {
      final normalized = '#${selectedTag.toLowerCase()}';
      posts = posts
          .where((post) => post.caption.toLowerCase().contains(normalized))
          .toList();
    }

    return posts;
  }

  PostModel _mapRpcRowToPost(Map<String, dynamic> row) {
    return PostModel(
      id: row['id'].toString(),
      user: UserModel(
        id: row['user_id'].toString(),
        username: (row['username'] ?? 'unknown').toString(),
        displayName: '',
        profileImageUrl: (row['profile_photo_url'] ?? '').toString(),
      ),
      type: (row['post_type']?.toString() == 'video')
          ? PostType.video
          : PostType.image,
      mediaUrl: (row['media_url'] ?? '').toString(),
      thumbnailUrl: (row['thumbnail_url'] ?? '').toString(),
      caption: (row['caption'] ?? '').toString(),
      likesCount: row['likes_count'] as int? ?? 0,
      commentsCount: row['comments_count'] as int? ?? 0,
      viewsCount: row['views_count'] as int? ?? 0,
      isLiked: false,
      createdAt: DateTime.tryParse((row['created_at'] ?? '').toString()) ??
          DateTime.now(),
      aspectRatio: 1,
    );
  }

  List<PostModel> _sortPosts(List<PostModel> posts) {
    final sorted = List<PostModel>.from(posts);

    if (state.rankingMode == DiscoverRankingMode.trending) {
      sorted.sort((a, b) => _trendingScore(b).compareTo(_trendingScore(a)));
      return sorted;
    }

    sorted.sort((a, b) => _smartScore(b).compareTo(_smartScore(a)));
    return sorted;
  }

  double _smartScore(PostModel post) {
    final now = DateTime.now();
    final ageHours = now.difference(post.createdAt).inHours.clamp(0, 720) + 1;
    final recencyBoost = 120 / ageHours;
    final engagement = (post.likesCount * 3.0) +
        (post.commentsCount * 4.5) +
        (post.viewsCount * 0.25);
    final videoBoost = post.type == PostType.video ? 6.0 : 2.0;
    return engagement + recencyBoost + videoBoost;
  }

  double _trendingScore(PostModel post) {
    final now = DateTime.now();
    final ageHours = now.difference(post.createdAt).inHours.clamp(0, 720) + 1;
    final decay = 1 / (ageHours / 12 + 1);
    final engagement = (post.likesCount * 2.5) +
        (post.commentsCount * 3.5) +
        (post.viewsCount * 0.4);
    return engagement * decay;
  }

  List<String> _extractTopHashtags(List<PostModel> posts) {
    final tagFreq = <String, int>{};
    final regex = RegExp(r'#([A-Za-z0-9_]+)');

    for (final post in posts) {
      for (final match in regex.allMatches(post.caption)) {
        final tag = (match.group(1) ?? '').toLowerCase();
        if (tag.isEmpty) continue;
        tagFreq[tag] = (tagFreq[tag] ?? 0) + 1;
      }
    }

    final sorted = tagFreq.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return sorted.take(12).map((e) => e.key).toList();
  }

  PostModel _mapRowToPost(Map<String, dynamic> row) {
    final author =
        row['author'] as Map<String, dynamic>? ?? <String, dynamic>{};

    return PostModel(
      id: row['id'].toString(),
      user: UserModel(
        id: row['user_id'].toString(),
        username: (author['username'] ?? 'unknown').toString(),
        displayName: '',
        profileImageUrl: (author['profile_photo_url'] ?? '').toString(),
      ),
      type: (row['post_type']?.toString() == 'video')
          ? PostType.video
          : PostType.image,
      mediaUrl: (row['media_url'] ?? '').toString(),
      thumbnailUrl: (row['thumbnail_url'] ?? '').toString(),
      caption: (row['caption'] ?? '').toString(),
      likesCount: row['likes_count'] as int? ?? 0,
      commentsCount: row['comments_count'] as int? ?? 0,
      viewsCount: row['views_count'] as int? ?? 0,
      isLiked: false,
      createdAt: DateTime.tryParse((row['created_at'] ?? '').toString()) ??
          DateTime.now(),
      aspectRatio: 1,
    );
  }
}
