import 'package:flutter/foundation.dart';
import '../models/post.dart';

/// 🏪 CENTRAL POST STORE - Single source of truth for all posts
class PostStore extends ChangeNotifier {
  final List<Post> feed = [];
  final List<Post> myPosts = [];
  bool uploading = false;

  /// ✅ Initialize feed with posts from database
  void setInitialFeed(List<Post> posts) {
    feed
      ..clear()
      ..addAll(posts);
    notifyListeners();
    debugPrint('✅ Feed initialized with ${posts.length} posts');
  }

  /// ✅ Initialize my posts from database
  void setMyPosts(List<Post> posts) {
    myPosts
      ..clear()
      ..addAll(posts);
    notifyListeners();
    debugPrint('✅ My posts initialized with ${posts.length} posts');
  }

  /// ✅ ADD POST OPTIMISTICALLY (after upload)
  void addPost(Post post) {
    // Prevent duplicates
    if (feed.any((p) => p.id == post.id)) {
      debugPrint('⚠️ Post ${post.id} already exists, skipping');
      return;
    }

    feed.insert(0, post);
    myPosts.insert(0, post);
    notifyListeners();
    debugPrint('✨ Post added optimistically: ${post.id}');
  }

  /// ✅ MARK AS UPLOADING (prevent double uploads)
  void startUploading() {
    uploading = true;
    notifyListeners();
  }

  /// ✅ MARK AS FINISHED UPLOADING
  void finishUploading() {
    uploading = false;
    notifyListeners();
  }

  /// ✅ CLEAR ALL (on logout)
  void clear() {
    feed.clear();
    myPosts.clear();
    uploading = false;
    notifyListeners();
    debugPrint('🗑️ Store cleared');
  }

  /// ✅ REFRESH FEED FROM DATABASE
  void refreshFeed(List<Post> posts) {
    feed
      ..clear()
      ..addAll(posts);
    notifyListeners();
    debugPrint('🔄 Feed refreshed with ${posts.length} posts');
  }

  /// ✅ REFRESH MY POSTS FROM DATABASE
  void refreshMyPosts(List<Post> posts) {
    myPosts
      ..clear()
      ..addAll(posts);
    notifyListeners();
    debugPrint('🔄 My posts refreshed with ${posts.length} posts');
  }
}
