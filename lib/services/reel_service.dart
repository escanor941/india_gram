import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// 🎬 REEL SERVICE - Fetch reels from posts table
/// 
/// Reels are posts where post_type = 'reel'
/// They use the SAME like and comment system as regular posts
/// 
/// No separate tables needed:
/// ✅ post_likes works for reels
/// ✅ post_comments works for reels
/// ✅ toggleLike() works for reels
/// ✅ addComment() works for reels
class ReelService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// 📹 FETCH REELS - Get all reels ordered by newest first
  /// 
  /// Filters posts where post_type = 'reel'
  /// Includes user profile info (username, avatar_url)
  /// Returns list of reels ready to display
  Future<List<Map<String, dynamic>>> fetchReels() async {
    try {
      final res = await _supabase
          .from('posts')
          .select('*, profiles(username, avatar_url, is_verified)')
          .eq('post_type', 'reel')
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(res);
    } catch (e) {
      debugPrint('❌ Fetch reels error: $e');
      rethrow;
    }
  }

  /// 📹 FETCH REELS PAGINATED - For infinite scroll
  /// 
  /// Supports pagination with limit and offset
  Future<List<Map<String, dynamic>>> fetchReelsPaginated({
    int limit = 10,
    int offset = 0,
  }) async {
    try {
      final res = await _supabase
          .from('posts')
          .select('*, profiles(username, avatar_url, is_verified)')
          .eq('post_type', 'reel')
          .order('created_at', ascending: false)
          .range(offset, offset + limit - 1);

      return List<Map<String, dynamic>>.from(res);
    } catch (e) {
      debugPrint('❌ Fetch reels paginated error: $e');
      rethrow;
    }
  }

  /// 👤 FETCH USER REELS - Get reels by specific user
  /// 
  /// Useful for user profile reel tab
  Future<List<Map<String, dynamic>>> fetchUserReels(String userId) async {
    try {
      final res = await _supabase
          .from('posts')
          .select('*, profiles(username, avatar_url, is_verified)')
          .eq('post_type', 'reel')
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      return List<Map<String, dynamic>>.from(res);
    } catch (e) {
      debugPrint('❌ Fetch user reels error: $e');
      rethrow;
    }
  }

  /// ❤️ GET REEL LIKE INFO - Get both like status and count
  /// 
  /// Efficient single query for:
  /// - Whether current user liked the reel
  /// - Total like count
  Future<Map<String, dynamic>> getReelLikeInfo(String reelId) async {
    try {
      final user = _supabase.auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      // Check if current user liked
      final userLike = await _supabase
          .from('likes')
          .select()
          .eq('post_id', reelId)
          .eq('user_id', user.id)
          .maybeSingle();

      // Get total like count
      final likeCountRes = await _supabase
          .from('likes')
          .select('post_id')
          .eq('post_id', reelId)
          .count(CountOption.exact);

      return {
        'isLiked': userLike != null,
        'likeCount': likeCountRes.count,
      };
    } catch (e) {
      debugPrint('❌ Get reel like info error: $e');
      rethrow;
    }
  }

  /// 💬 GET REEL COMMENT COUNT - Get total comments on reel
  /// 
  /// Used for comment count display
  Future<int> getReelCommentCount(String reelId) async {
    try {
      final res = await _supabase
          .from('post_comments')
          .select('id')
          .eq('post_id', reelId)
          .count(CountOption.exact);

        return res.count;
    } catch (e) {
      debugPrint('❌ Get reel comment count error: $e');
      rethrow;
    }
  }
}
