import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// 🗑️ POST DELETE SERVICE - Handle post deletion
class PostDeleteService {
  final _supabase = Supabase.instance.client;

  /// Delete post from database (including storage files)
  Future<void> deletePost(String postId) async {
    try {
      debugPrint('🗑️ Deleting post: $postId');
      
      // 1. Get post info to delete media files from storage
      final postData = await _supabase
          .from('posts')
          .select('media_url, thumbnail_url')
          .eq('id', postId)
          .maybeSingle();
      
      if (postData != null) {
        // 2. Delete media files from storage
        final mediaUrl = postData['media_url'] as String?;
        final thumbnailUrl = postData['thumbnail_url'] as String?;
        
        if (mediaUrl != null && mediaUrl.isNotEmpty) {
          try {
            // Extract file name from URL
            final fileName = mediaUrl.split('/').last;
            await _supabase.storage.from('posts').remove([fileName]);
            debugPrint('✅ Deleted media file: $fileName');
          } catch (e) {
            debugPrint('⚠️ Failed to delete media file: $e');
          }
        }
        
        if (thumbnailUrl != null && thumbnailUrl.isNotEmpty && thumbnailUrl != mediaUrl) {
          try {
            final fileName = thumbnailUrl.split('/').last;
            await _supabase.storage.from('posts').remove([fileName]);
            debugPrint('✅ Deleted thumbnail file: $fileName');
          } catch (e) {
            debugPrint('⚠️ Failed to delete thumbnail file: $e');
          }
        }
      }
      
      // 3. Delete post from database (cascade will delete likes, comments, etc.)
      await _supabase
          .from('posts')
          .delete()
          .eq('id', postId);
      
      debugPrint('✅ Post deleted successfully: $postId');
    } catch (e) {
      debugPrint('❌ Error deleting post: $e');
      rethrow;
    }
  }

  /// Check if current user owns the post
  Future<bool> canDeletePost(String postId) async {
    try {
      final currentUserId = _supabase.auth.currentUser?.id;
      if (currentUserId == null) return false;
      
      final post = await _supabase
          .from('posts')
          .select('user_id')
          .eq('id', postId)
          .maybeSingle();
      
      if (post == null) return false;
      
      return post['user_id'] == currentUserId;
    } catch (e) {
      debugPrint('❌ Error checking post ownership: $e');
      return false;
    }
  }
}
