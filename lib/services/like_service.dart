import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// ❤️ LIKE SERVICE - No count logic here
/// Flutter ONLY sends like/unlike actions
/// Database is the authority for counts
class LikeService {
  final supabase = Supabase.instance.client;

  /// 👍 ADD LIKE - Simple insert, counts via RT
  Future<void> like(String postId) async {
    final uid = supabase.auth.currentUser!.id;

    await supabase.from('likes').insert({
      'post_id': postId,
      'user_id': uid,
    });
    
    debugPrint('✅ [LikeService] Like inserted: post=$postId, user=$uid');
  }

  /// 👎 REMOVE LIKE - Simple delete, counts via RT
  Future<void> unlike(String postId) async {
    final uid = supabase.auth.currentUser!.id;

    await supabase
        .from('likes')
        .delete()
        .eq('post_id', postId)
        .eq('user_id', uid);
    
    debugPrint('✅ [LikeService] Like removed: post=$postId, user=$uid');
  }
}
