import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/comment_model.dart';
import '../models/user_model.dart';

// Comments provider for a specific post
final commentsProvider = StateNotifierProvider.family<CommentsNotifier, List<CommentModel>, String>((ref, postId) {
  return CommentsNotifier(postId);
});

class CommentsNotifier extends StateNotifier<List<CommentModel>> {
  final String postId;
  final supabase = Supabase.instance.client;

  CommentsNotifier(this.postId) : super([]) {
    _load();
    _listen();
  }

  Future<void> refresh() => _load();

  /// 📥 Load comments from database
  Future<void> _load() async {
    try {
      debugPrint('📥 Loading comments for post: $postId');

      // Use the same table/shape as PostDetailScreen so Profile + Home show identical comments.
      final res = await supabase
          .from('comments')
          .select(
              'id, post_id, user_id, comment_text, created_at, profiles(id, username, full_name, profile_photo_url, is_verified)')
          .eq('post_id', postId)
          .order('created_at', ascending: false);

      debugPrint('✅ DB Response: $res');

      if (res.isEmpty) {
        debugPrint('⚠️ No comments found in DB for post $postId - keeping empty');
        state = [];
        return;
      }

      final rows = res.cast<Map<String, dynamic>>();

      state = rows.map((row) {
        final profiles = row['profiles'] as Map<String, dynamic>?;
        final userId = (profiles?['id'] as String?) ?? (row['user_id'] as String?) ?? '';

        final user = UserModel(
          id: userId,
          username: (profiles?['username'] as String?) ?? '',
          displayName: (profiles?['full_name'] as String?) ?? '',
          profileImageUrl: (profiles?['profile_photo_url'] as String?) ?? '',
          isVerified: (profiles?['is_verified'] as bool?) ?? false,
        );

        return CommentModel.fromTableRow(row, user);
      }).toList();

      debugPrint('✅ Loaded ${state.length} REAL comments for post $postId');
    } catch (e) {
      debugPrint('❌ Error loading comments: $e');
      state = [];
      // DO NOT fallback to mock - show empty state
    }
  }

  /// 🔔 Listen to new comments in realtime
  void _listen() {
    supabase
        .channel('comments-$postId')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'comments',
          callback: (payload) {
            final newJson = payload.newRecord;
            // Only process if this is a comment for our post
            if (newJson['post_id'] == postId) {
              // Realtime payload doesn't include joined profile; keep comment visible with empty username.
              final userId = newJson['user_id'] as String?;
              final user = UserModel(
                id: userId ?? '',
                username: '',
                displayName: '',
                profileImageUrl: '',
                isVerified: false,
              );

              final newComment = CommentModel.fromTableRow(newJson, user);
              state = [newComment, ...state];
              debugPrint('✅ New comment added: ${newComment.id}');
            }
          },
        )
        .subscribe();
  }

  void addComment(CommentModel comment) {
    state = [comment, ...state];
  }

  void toggleLike(String commentId) {
    state = state.map((comment) {
      if (comment.id == commentId) {
        return comment.copyWith(
          isLiked: !comment.isLiked,
        );
      }
      return comment;
    }).toList();
  }

  void deleteComment(String commentId) {
    state = state.where((comment) => comment.id != commentId).toList();
  }
}
