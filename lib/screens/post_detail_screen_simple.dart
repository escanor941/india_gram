import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/theme/indiagram_theme.dart';
import '../widgets/feed_post_item.dart';

/// 📱 POST DETAIL SCREEN (SIMPLIFIED) - Full-screen post view
class PostDetailScreenSimple extends StatefulWidget {
  final String postId;

  const PostDetailScreenSimple({
    super.key,
    required this.postId,
  });

  @override
  State<PostDetailScreenSimple> createState() => _PostDetailScreenSimpleState();
}

class _PostDetailScreenSimpleState extends State<PostDetailScreenSimple> {
  late Future<Map<String, dynamic>> _postFuture;

  @override
  void initState() {
    super.initState();
    _postFuture = _fetchPost(widget.postId);
  }

  /// ✅ FETCH POST WITH ALL DETAILS
  Future<Map<String, dynamic>> _fetchPost(String postId) async {
    try {
      final response = await Supabase.instance.client
          .from('posts')
          .select(
            '''
            id,
            user_id,
            media_url,
            caption,
            created_at,
            profiles!posts_user_id_fkey (
              id,
              username,
              profile_photo_url
            )
            '''
          )
          .eq('id', postId)
          .single();

      return response;
    } catch (e) {
      debugPrint('❌ Post fetch error: $e');
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: IndiagramTheme.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: IndiagramTheme.textMain),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _postFuture,
        builder: (context, snapshot) {
          // ⏳ LOADING STATE
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // ❌ ERROR STATE
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          // ✅ SUCCESS STATE
          if (!snapshot.hasData) {
            return const Center(child: Text('Post not found'));
          }

          final post = snapshot.data!;
          final currentUserId = Supabase.instance.client.auth.currentUser?.id ?? '';

          return SingleChildScrollView(
            child: FeedPostItem(
              post: post,
              myProfileId: currentUserId,
            ),
          );
        },
      ),
    );
  }
}
