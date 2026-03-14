import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../models/post_model.dart';

/// Post service for managing posts
/// 
/// Handles:
/// - Creating posts
/// - Updating posts
/// - Deleting posts
/// - Liking/unliking posts
class PostService {
  final SupabaseClient _supabase = SupabaseConfig.client;

  /// Create a new post
  /// 
  /// Uploads media to storage and creates post record
  Future<PostModel> createPost({
    required String caption,
    required PostType type,
    File? mediaFile,
    File? thumbnailFile,
    List<String> hashtags = const [],
    String audioName = 'Original Audio',
    double aspectRatio = 9 / 16,
  }) async {
    try {
      final userId = SupabaseConfig.currentUserId;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      String? mediaUrl;
      String? thumbnailUrl;

      // Upload media file if provided
      if (mediaFile != null) {
        final bucket = type == PostType.video ? 'post-videos' : 'post-images';
        final fileName = '$userId/${DateTime.now().millisecondsSinceEpoch}_${mediaFile.path.split('/').last}';
        
        await _supabase.storage.from(bucket).upload(
          fileName,
          mediaFile,
          fileOptions: const FileOptions(upsert: true),
        );

        mediaUrl = _supabase.storage.from(bucket).getPublicUrl(fileName);
      }

      // Upload thumbnail if provided
      if (thumbnailFile != null) {
        final fileName = '$userId/${DateTime.now().millisecondsSinceEpoch}_thumb_${thumbnailFile.path.split('/').last}';
        
        await _supabase.storage.from('thumbnails').upload(
          fileName,
          thumbnailFile,
          fileOptions: const FileOptions(upsert: true),
        );

        thumbnailUrl = _supabase.storage.from('thumbnails').getPublicUrl(fileName);
      }

      // Create post record
      final response = await _supabase.from('posts').insert({
        'user_id': userId,
        'post_type': type.name,
        'caption': caption,
        'media_url': mediaUrl,
        'thumbnail_url': thumbnailUrl,
        'hashtags': hashtags,
        'audio_name': audioName,
        'aspect_ratio': aspectRatio,
      }).select().single();

      // Fetch user profile
      final userResponse = await _supabase
          .from('profiles')
          .select()
          .eq('id', userId)
          .single();

      // Combine post and user data
      final postData = {
        ...response,
        'post_id': response['id'],
        'user_id': userResponse['id'],
        'username': userResponse['username'],
        'full_name': userResponse['full_name'],
        'profile_photo_url': userResponse['profile_photo_url'],
        'is_verified': userResponse['is_verified'],
        'is_following': false,
        'is_liked': false,
        'post_created_at': response['created_at'],
      };

      return PostModel.fromJson(postData);
    } catch (e) {
      throw Exception('Failed to create post: $e');
    }
  }

  /// Delete a post
  /// 
  /// Removes post and associated media from storage
  Future<void> deletePost(String postId) async {
    try {
      final userId = SupabaseConfig.currentUserId;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Get post to check ownership and get media URLs
      final post = await _supabase
          .from('posts')
          .select()
          .eq('id', postId)
          .eq('user_id', userId)
          .single();

      // Delete media from storage
      if (post['media_url'] != null) {
        final mediaUrl = post['media_url'] as String;
        final bucket = post['post_type'] == 'video' ? 'post-videos' : 'post-images';
        final fileName = mediaUrl.split('/').last;
        
        try {
          await _supabase.storage.from(bucket).remove(['$userId/$fileName']);
        } catch (e) {
          print('Failed to delete media: $e');
        }
      }

      // Delete thumbnail from storage
      if (post['thumbnail_url'] != null) {
        final thumbnailUrl = post['thumbnail_url'] as String;
        final fileName = thumbnailUrl.split('/').last;
        
        try {
          await _supabase.storage.from('thumbnails').remove(['$userId/$fileName']);
        } catch (e) {
          print('Failed to delete thumbnail: $e');
        }
      }

      // Delete post record
      await _supabase.from('posts').delete().eq('id', postId);
    } catch (e) {
      throw Exception('Failed to delete post: $e');
    }
  }

  /// Like a post
  /// 
  /// Toggle like on a post (RPC-based, atomic)
  /// 
  /// Calls toggle_like RPC which safely handles like/unlike
  Future<void> toggleLike(String postId) async {
    try {
      await _supabase.rpc('toggle_like', params: {
        'p_post_id': postId,
      });
    } catch (e) {
      throw Exception('Failed to toggle like: $e');
    }
  }

  /// Update post caption
  /// 
  /// Updates the caption and hashtags of a post
  Future<void> updatePost({
    required String postId,
    String? caption,
    List<String>? hashtags,
  }) async {
    try {
      final userId = SupabaseConfig.currentUserId;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final updates = <String, dynamic>{};
      if (caption != null) updates['caption'] = caption;
      if (hashtags != null) updates['hashtags'] = hashtags;

      await _supabase
          .from('posts')
          .update(updates)
          .eq('id', postId)
          .eq('user_id', userId);
    } catch (e) {
      throw Exception('Failed to update post: $e');
    }
  }
}
