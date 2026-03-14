import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// 💬 COMMENT SERVICE - No count logic here
/// Flutter ONLY sends add/delete comment actions
/// Database is the authority for counts
class CommentService {
  final supabase = Supabase.instance.client;

  /// ➕ ADD COMMENT - Simple insert, counts via RT
  Future<void> addComment(String postId, String text) async {
    final uid = supabase.auth.currentUser!.id;

    await supabase.from('comments').insert({
      'post_id': postId,
      'user_id': uid,
      'text': text,
    });
    
    debugPrint('✅ [CommentService] Comment added: post=$postId, user=$uid, text=$text');
  }

  /// 🗑️ DELETE COMMENT - Simple delete, counts via RT
  Future<void> deleteComment(String id) async {
    await supabase.from('comments').delete().eq('id', id);
    
    debugPrint('✅ [CommentService] Comment deleted: $id');
  }
}
