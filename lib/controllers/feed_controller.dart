import 'package:flutter/material.dart';
import '../models/post_model.dart';

class FeedController extends ChangeNotifier {
  final List<PostModel> _posts = [];
  bool _isLoading = false;

  List<PostModel> get posts => _posts;
  bool get isLoading => _isLoading;

  void setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void setInitialPosts(List<PostModel> posts) {
    print('📥 FeedController: Setting ${posts.length} initial posts');
    _posts.clear();
    _posts.addAll(posts);
    notifyListeners();
  }

  void addPost(PostModel post) {
    // Prevent duplicates
    if (_posts.any((p) => p.id == post.id)) {
      print('⚠️ Post ${post.id} already exists, skipping');
      return;
    }
    
    print('✨ FeedController: Adding new post ${post.id}');
    _posts.insert(0, post);
    notifyListeners();
  }

  void removePost(String postId) {
    _posts.removeWhere((p) => p.id == postId);
    notifyListeners();
  }

  // ==================== REALTIME LIKES ====================
  /// 💗 Update like state for a specific post
  /// ✅ DB TRIGGER UPDATES COUNT - DO NOT MODIFY
  /// This method is DEPRECATED - use postsProvider instead
  void updateLike({
    required String postId,
    required bool isLiked,
  }) {
    final index = _posts.indexWhere((p) => p.id == postId);
    if (index == -1) {
      print('⚠️ Post $postId not found in feed');
      return;
    }

    final post = _posts[index];
    // ✅ Only update isLiked - likesCount comes from DB trigger via realtime
    print('💗 FeedController: DEPRECATED - Like count updates via PostsNotifier realtime');
    
    _posts[index] = post.copyWith(
      isLiked: isLiked,
      // ✅ likesCount will be updated by DB trigger via realtime event
    );

    notifyListeners();
  }

  void clear() {
    _posts.clear();
    notifyListeners();
  }
}
