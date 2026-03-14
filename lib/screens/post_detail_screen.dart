import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io' show Platform;
import '../models/post_model.dart';
import '../screens/profile/profile_screen.dart' show ProfileScreen;
import '../widgets/reel/reel_web_placeholder.dart';
import '../widgets/comments_realtime_list.dart';
import '../providers/post_provider.dart';
import '../widgets/common/tappable_username.dart';
import '../core/theme/indiagram_theme.dart';

/// 📱 POST DETAIL SCREEN (SIMPLIFIED) - Full-screen post view
class PostDetailScreen extends ConsumerStatefulWidget {
  final String postId;

  const PostDetailScreen({
    super.key,
    required this.postId,
  });

  @override
  ConsumerState<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends ConsumerState<PostDetailScreen> {
  late Map<String, dynamic> _post;
  late Future<void> _postLoadFuture;

  @override
  void initState() {
    super.initState();

    // 🛡️ GUARD: Validate postId before proceeding
    if (widget.postId.isEmpty ||
        widget.postId == 'unknown' ||
        widget.postId == 'null') {
      debugPrint('❌ [PostDetail] Invalid postId: "${widget.postId}"');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('❌ Invalid post ID'),
            ),
          );
        }
      });
      _post = {};
      _postLoadFuture = Future.value();
      return;
    }

    _post = {}; // Initialize empty map
    // Try to get post from postsProvider first (from feed)
    _postLoadFuture = _ensurePostLoaded();
  }

  /// ✅ ONLY USE PROVIDER - No direct DB queries
  Future<void> _ensurePostLoaded() async {
    try {
      print('🔍 [PostDetail] START: Loading post ${widget.postId}');

      // 🎯 Get post from central store (postsProvider)
      final posts = ref.read(postsProvider);
      print('🔍 [PostDetail] postsProvider has ${posts.length} posts');

      PostModel? postFromProvider;
      try {
        postFromProvider = posts.firstWhere(
          (p) => p.id == widget.postId,
        );
      } catch (e) {
        postFromProvider = null;
      }

      if (postFromProvider != null) {
        // Convert PostModel to Map for compatibility with existing display logic
        _post = {
          'id': postFromProvider.id,
          'user_id': postFromProvider.user.id,
          'post_type': postFromProvider.type.name,
          'media_url': postFromProvider.mediaUrl,
          'caption': postFromProvider.caption,
          'created_at': postFromProvider.createdAt.toIso8601String(),
          'likes_count': postFromProvider.likesCount,
          'comments_count': postFromProvider.commentsCount,
          'is_liked': postFromProvider.isLiked,
          'profiles': {
            'id': postFromProvider.user.id,
            'username': postFromProvider.user.username,
            'profile_photo_url': postFromProvider.user.profileImageUrl,
            'is_verified': postFromProvider.user.isVerified,
          },
        };
        print('✅ [PostDetail] Loaded from postsProvider: ${widget.postId}');
        print('   - post_type: ${_post['post_type']}');
        return;
      }

      // ❌ NOT FOUND IN PROVIDER - Show error
      // (Post should be in central store; if not, it's not in user's feed)
      throw Exception('Post not found in feed');
    } catch (e, stack) {
      print('❌ [PostDetail] Load error: $e');
      print('❌ [PostDetail] Stack: $stack');
      rethrow;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: IndiagramTheme.background,
      appBar: AppBar(
        backgroundColor: IndiagramTheme.background,
        elevation: 0,
        title: const Text(
          'Post',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: IndiagramTheme.textMain,
          ),
        ),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: IndiagramTheme.textMain),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: FutureBuilder<void>(
        future: _postLoadFuture,
        builder: (context, snapshot) {
          // ⏳ LOADING STATE
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: IndiagramTheme.saffron,
              ),
            );
          }

          // ❌ ERROR STATE
          if (snapshot.hasError) {
            final error = snapshot.error;
            print('❌ [PostDetail] Error loading post: $error');
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline,
                      size: 48, color: IndiagramTheme.textSoft),
                  const SizedBox(height: 12),
                  const Text('Could not load post',
                      style: TextStyle(color: IndiagramTheme.textSoft)),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      '$error',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(color: Colors.red.shade300, fontSize: 12),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      setState(() {
                        _postLoadFuture = _ensurePostLoaded();
                      });
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          // ✅ SUCCESS STATE
          if (!_post.containsKey('post_type')) {
            print('❌ [PostDetail] Post missing post_type: $_post');
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline,
                      size: 48, color: IndiagramTheme.textSoft),
                  const SizedBox(height: 12),
                  const Text('Invalid post (missing post_type)',
                      style: TextStyle(color: IndiagramTheme.textSoft)),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Go Back'),
                  ),
                ],
              ),
            );
          }

          final post = _post;
          final postType = post['post_type'] as String?;

          if (postType == null) {
            return const Center(child: Text('Invalid post'));
          }

          switch (postType) {
            case 'image':
              return _ImagePostView(post: post, postId: widget.postId);
            case 'video':
              return _VideoPostView(post: post, postId: widget.postId);
            default:
              return Center(child: Text('Unsupported post type: $postType'));
          }
        },
      ),
    );
  }
}

/// 🖼️ IMAGE POST VIEW
class _ImagePostView extends ConsumerStatefulWidget {
  final Map<String, dynamic> post;
  final String postId;

  const _ImagePostView({required this.post, required this.postId});

  @override
  ConsumerState<_ImagePostView> createState() => _ImagePostViewState();
}

class _ImagePostViewState extends ConsumerState<_ImagePostView> {
  late final TextEditingController _commentController;
  late final FocusNode commentFocusNode;
  bool _isSubmittingComment = false;
  bool _isTogglingLike = false;
  bool isLiked = false;

  @override
  void initState() {
    super.initState();
    _commentController = TextEditingController();
    commentFocusNode = FocusNode();
    _checkIfLiked();
  }

  @override
  void dispose() {
    _commentController.dispose();
    commentFocusNode.dispose();
    super.dispose();
  }

  Future<void> _submitComment() async {
    if (_commentController.text.trim().isEmpty) return;

    setState(() => _isSubmittingComment = true);

    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      await Supabase.instance.client.from('comments').insert({
        'post_id': widget.postId,
        'user_id': userId,
        'comment_text': _commentController.text.trim(),
      });

      _commentController.clear();
      if (mounted) {
        // ✅ REFRESH COMMENTS LIST IMMEDIATELY
        setState(() {
          _isSubmittingComment = false;
        });
        _showSnackBar('✅ Comment posted!');
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Error submitting comment: $e');
        setState(() => _isSubmittingComment = false);
      }
    }
  }

  void _showSnackBar(
    String message, {
    Duration duration = const Duration(seconds: 2),
  }) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: duration,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    const captionTextColor = IndiagramTheme.textMain;

    PostModel? providerPost;
    try {
      providerPost =
          ref.watch(postsProvider).firstWhere((p) => p.id == widget.postId);
    } catch (_) {
      providerPost = null;
    }

    final effectiveIsLiked = providerPost?.isLiked ?? isLiked;
    final effectiveLikesCount = providerPost?.likesCount ?? 0;

    final profile = widget.post['profiles'] as Map<String, dynamic>?;
    final caption = widget.post['caption'] as String? ?? '';
    final username = profile?['username'] as String? ?? 'Unknown';
    final photoUrl = widget.post['media_url'] as String?;
    final profileId = profile?['id'] as String?;

    return Scaffold(
      backgroundColor: IndiagramTheme.background,
      body: Column(
        children: [
          // ===== SCROLLABLE SECTION =====
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 👤 HEADER
                  ListTile(
                    leading: GestureDetector(
                      onTap: profileId != null
                          ? () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) =>
                                        ProfileScreen(profileId: profileId)),
                              );
                            }
                          : null,
                      child: const CircleAvatar(
                        backgroundColor: IndiagramTheme.surface,
                        child: Icon(Icons.person),
                      ),
                    ),
                    title: TappableUsername(
                      username: username,
                      profileId: profileId,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) async {
                        if (value == 'delete') {
                          final confirmed = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Delete Post'),
                              content: const Text(
                                  'Are you sure you want to delete this post?'),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Cancel'),
                                ),
                                TextButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Delete',
                                      style: TextStyle(color: Colors.red)),
                                ),
                              ],
                            ),
                          );

                          if (confirmed == true && mounted) {
                            try {
                              await Supabase.instance.client
                                  .from('posts')
                                  .delete()
                                  .eq('id', widget.postId);

                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content:
                                          Text('Post deleted successfully')),
                                );
                                Navigator.pop(context);
                              }
                            } catch (e) {
                              if (mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                      content: Text('Error deleting post: $e')),
                                );
                              }
                            }
                          }
                        }
                      },
                      itemBuilder: (context) => [
                        const PopupMenuItem<String>(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete, color: Colors.red, size: 20),
                              SizedBox(width: 12),
                              Text('Delete',
                                  style: TextStyle(color: Colors.red)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 🖼️ IMAGE
                  if (photoUrl != null && photoUrl.isNotEmpty)
                    Container(
                      color: IndiagramTheme.background,
                      child: Image.network(
                        photoUrl,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return Center(
                              child: CircularProgressIndicator(
                                  value: progress.expectedTotalBytes != null
                                      ? progress.cumulativeBytesLoaded /
                                          progress.expectedTotalBytes!
                                      : null));
                        },
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: IndiagramTheme.surface,
                            child: const Center(
                                child: Icon(Icons.image_not_supported,
                                    color: IndiagramTheme.textSoft)),
                          );
                        },
                      ),
                    ),

                  // ═════ ACTION BAR =====
                  SizedBox(
                    height: 40,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          GestureDetector(
                            onTap: _isTogglingLike
                                ? null
                                : () async {
                                    debugPrint(
                                        '🎯 [PostDetail] ❤️ Like pressed: ${widget.postId}');
                                    await toggleLike(widget.postId);
                                  },
                            child: AnimatedScale(
                              scale: effectiveIsLiked ? 1.35 : 1,
                              duration: const Duration(milliseconds: 220),
                              child: Icon(
                                effectiveIsLiked
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                color: effectiveIsLiked
                                    ? IndiagramTheme.saffron
                                    : IndiagramTheme.textMain,
                                size: 24,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          GestureDetector(
                            onTap: () {
                              debugPrint(
                                  '🎯 [PostDetail] 💬 Comment pressed: ${widget.postId}');
                              _openCommentsSheet(context, widget.postId);
                            },
                            child: const Icon(
                              Icons.comment_outlined,
                              size: 24,
                              color: IndiagramTheme.textMain,
                            ),
                          ),
                          const SizedBox(width: 16),
                          GestureDetector(
                            onTap: () {
                              debugPrint(
                                  '🎯 [PostDetail] 📤 Share pressed: ${widget.postId}');
                              sharePost(widget.postId);
                            },
                            child: const Icon(
                              Icons.send_outlined,
                              size: 24,
                              color: IndiagramTheme.textMain,
                            ),
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: () {
                              debugPrint(
                                  '🎯 [PostDetail] 🔖 Save pressed: ${widget.postId}');
                              savePost(widget.postId);
                            },
                            child: const Icon(Icons.bookmark_border,
                                size: 24, color: IndiagramTheme.textMain),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // 📝 LIKE COUNT + CAPTION
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Like count placeholder (would fetch from database in real app)
                        Text(
                          '$effectiveLikesCount ${effectiveLikesCount == 1 ? 'like' : 'likes'}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: captionTextColor,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        // Caption with username (Text.rich for proper baseline)
                        if (caption.isNotEmpty)
                          Text.rich(
                            TextSpan(
                              style: TextStyle(
                                color: captionTextColor,
                                fontSize: 14,
                                height: 1.4,
                              ),
                              children: [
                                tappableUsernameSpan(
                                  context: context,
                                  username: username,
                                  profileId: profileId,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: captionTextColor,
                                    fontSize: 14,
                                    height: 1.4,
                                  ),
                                ),
                                const TextSpan(text: ' '),
                                TextSpan(text: caption),
                              ],
                            ),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            softWrap: true,
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),

          // ✍️ COMMENT INPUT (FIXED AT BOTTOM)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: IndiagramTheme.surface,
              border: Border(
                  top:
                      BorderSide(color: IndiagramTheme.purple.withOpacity(.4))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    focusNode: commentFocusNode,
                    decoration: InputDecoration(
                      hintText: 'Add a comment...',
                      hintStyle:
                          const TextStyle(color: IndiagramTheme.textSoft),
                      filled: true,
                      fillColor: IndiagramTheme.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide(
                            color: IndiagramTheme.purple.withOpacity(.4)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide(
                          color: IndiagramTheme.purple.withOpacity(.4),
                        ),
                      ),
                      focusedBorder: const OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(20)),
                        borderSide: BorderSide(
                          color: IndiagramTheme.saffron,
                          width: 1.5,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                    ),
                    maxLines: 1,
                    style: const TextStyle(color: IndiagramTheme.textMain),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: _isSubmittingComment
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(
                          Icons.send_outlined,
                          color: IndiagramTheme.saffron,
                        ),
                  onPressed: _isSubmittingComment ? null : _submitComment,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// ✅ CHECK IF USER HAS LIKED THIS POST
  Future<void> _checkIfLiked() async {
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) return;

      final response = await Supabase.instance.client
          .from('likes')
          .select('post_id') // ✅ Select existing column (not 'id')
          .eq('post_id', widget.postId)
          .eq('user_id', userId);

      if (mounted) {
        final v = response.isNotEmpty;
        setState(() => isLiked = v);
        ref.read(postsProvider.notifier).setLiked(widget.postId, v);
      }
    } catch (e) {
      debugPrint('❌ Error checking like status: $e');
    }
  }

  /// ✅ TOGGLE LIKE
  Future<void> toggleLike(String postId) async {
    if (_isTogglingLike) return;
    if (mounted) {
      setState(() => _isTogglingLike = true);
    }

    try {
      bool currentLiked;
      try {
        currentLiked =
            ref.read(postsProvider).firstWhere((p) => p.id == postId).isLiked;
      } catch (_) {
        currentLiked = isLiked;
      }

      final nextLiked = !currentLiked;

      // Update UI + provider immediately
      if (mounted) {
        setState(() => isLiked = nextLiked);
      }
      ref.read(postsProvider.notifier).setLiked(postId, nextLiked);

      // Call RPC function - handles toggle atomically
      await Supabase.instance.client.rpc('toggle_like', params: {
        'p_post_id': postId,
      });

      debugPrint('✅ Like toggled successfully via RPC');
    } catch (e) {
      debugPrint('❌ Error toggling like: $e');
      if (mounted) {
        _showSnackBar('Failed to update like: $e');
      }
      // Rollback UI + provider on error
      bool rollback;
      try {
        rollback =
            ref.read(postsProvider).firstWhere((p) => p.id == postId).isLiked;
      } catch (_) {
        rollback = isLiked;
      }

      final v = !rollback;
      if (mounted) {
        setState(() => isLiked = v);
      }
      ref.read(postsProvider.notifier).setLiked(postId, v);
    } finally {
      if (mounted) {
        setState(() => _isTogglingLike = false);
      }
    }
  }

  /// ✅ SHARE POST
  void sharePost(String postId) {
    Share.share('Check this post on India-Gram!');
  }

  /// ✅ SAVE POST
  void savePost(String postId) {
    _showSnackBar('✅ Post saved!');
  }

  /// 📱 OPEN COMMENTS BOTTOM SHEET
  void _openCommentsSheet(BuildContext context, String postId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) {
        return FractionallySizedBox(
          heightFactor: 0.85,
          child: CommentsSheet(postId: postId),
        );
      },
    );
  }
}

/// 💬 COMMENTS SHEET - Bottom sheet modal for comments
class CommentsSheet extends StatefulWidget {
  final String postId;

  const CommentsSheet({super.key, required this.postId});

  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  late TextEditingController _commentController;
  List<Map<String, dynamic>> comments = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _commentController = TextEditingController();
    loadComments();
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  /// ✅ LOAD COMMENTS FROM DATABASE
  Future<void> loadComments() async {
    setState(() => _isLoading = true);
    try {
      final response = await Supabase.instance.client
          .from('comments')
          .select(
              '''id, comment_text, created_at, profiles(id, username, profile_photo_url)''')
          .eq('post_id', widget.postId)
          .order('created_at', ascending: false);

      if (mounted) {
        setState(() {
          comments = List<Map<String, dynamic>>.from(response);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('❌ Error loading comments: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// ✅ POST COMMENT
  Future<void> _postComment() async {
    if (_commentController.text.trim().isEmpty) return;

    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) return;

      await Supabase.instance.client.from('comments').insert({
        'post_id': widget.postId,
        'user_id': userId,
        'comment_text': _commentController.text.trim(),
      });

      _commentController.clear();
      await loadComments();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Comment posted!')),
        );
      }
    } catch (e) {
      debugPrint('❌ Error posting comment: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        /// 🎯 DRAG HANDLE
        Container(
          margin: const EdgeInsets.all(10),
          height: 4,
          width: 40,
          decoration: BoxDecoration(
            color: IndiagramTheme.textSoft,
            borderRadius: BorderRadius.circular(10),
          ),
        ),

        /// HEADER
        const Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'Comments',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),

        const Divider(height: 1),

        /// COMMENTS LIST
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : comments.isEmpty
                  ? const Center(
                      child: Text(
                        'No comments yet',
                        style: TextStyle(color: IndiagramTheme.textSoft),
                      ),
                    )
                  : ListView.builder(
                      itemCount: comments.length,
                      itemBuilder: (context, index) {
                        final comment = comments[index];
                        final profile =
                            comment['profiles'] as Map<String, dynamic>?;
                        final username =
                            profile?['username'] as String? ?? 'Unknown';
                        final commentText =
                            comment['comment_text'] as String? ?? '';

                        return ListTile(
                          title: Text(
                            username,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(commentText),
                          isThreeLine: true,
                        );
                      },
                    ),
        ),

        /// INPUT BOX
        Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
            left: 12,
            right: 12,
            top: 12,
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _commentController,
                  decoration: InputDecoration(
                    hintText: 'Add a comment...',
                    hintStyle: const TextStyle(color: IndiagramTheme.textSoft),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide(
                          color: IndiagramTheme.purple.withOpacity(.4)),
                    ),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                  maxLines: 1,
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.send_outlined),
                onPressed: _postComment,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 🎬 VIDEO POST VIEW
class _VideoPostView extends StatefulWidget {
  final Map<String, dynamic> post;
  final String postId;

  const _VideoPostView({required this.post, required this.postId});

  @override
  State<_VideoPostView> createState() => _VideoPostViewState();
}

class _VideoPostViewState extends State<_VideoPostView> {
  late VideoPlayerController _controller;
  bool _initialized = false;
  bool _playing = false;
  final _commentController = TextEditingController();
  bool _isSubmittingComment = false;

  @override
  void initState() {
    super.initState();
    // ✅ Initialize video on ANDROID/iOS ONLY (not on web or desktop)
    bool isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    if (isMobile) {
      _initializeVideo();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _commentController.dispose();
    super.dispose();
  }

  /// ✅ FETCH COMMENTS FROM DATABASE
  // ignore: unused_element
  Future<List<Map<String, dynamic>>> _fetchComments() async {
    try {
      final response = await Supabase.instance.client
          .from('comments')
          .select('''
            id,
            comment_text,
            created_at,
            profiles (
              id,
              username,
              profile_photo_url
            )
            ''')
          .eq('post_id', widget.postId)
          .order('created_at', ascending: false);

      debugPrint('✅ Fetched ${response.length} comments');
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('❌ Comments fetch error: $e');
      return [];
    }
  }

  /// 💬 SUBMIT COMMENT
  Future<void> _submitComment() async {
    if (_commentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Comment cannot be empty')),
      );
      return;
    }

    setState(() => _isSubmittingComment = true);

    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please login to comment')),
        );
        return;
      }

      await Supabase.instance.client.from('comments').insert({
        'post_id': widget.postId,
        'user_id': userId,
        'comment_text': _commentController.text.trim(),
      });

      debugPrint('✅ Comment posted successfully');
      _commentController.clear();

      // ✅ REFRESH COMMENTS LIST IMMEDIATELY
      setState(() {});

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✅ Comment posted!')),
      );
    } catch (e) {
      debugPrint('❌ Error posting comment: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      setState(() => _isSubmittingComment = false);
    }
  }

  /// ✅ INITIALIZE VIDEO PLAYER
  void _initializeVideo() {
    final mediaUrl = widget.post['media_url'] as String?;
    if (mediaUrl == null || mediaUrl.isEmpty) {
      debugPrint('❌ No media URL for video post');
      return;
    }

    debugPrint('🎬 Initializing video: $mediaUrl');

    _controller = VideoPlayerController.networkUrl(Uri.parse(mediaUrl))
      ..initialize().then((_) {
        if (mounted) {
          setState(() {
            _initialized = true;
          });
          // Auto-play
          _controller.setLooping(true);
          _controller.play();
          setState(() {
            _playing = true;
          });
        }
      }).catchError((e) {
        debugPrint('❌ Video initialization error: $e');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error loading video: $e')),
          );
        }
      });
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.post['profiles'] as Map<String, dynamic>?;
    final caption = widget.post['caption'] as String? ?? '';
    final username = profile?['username'] as String? ?? 'Unknown';
    final profileId = profile?['id'] as String?;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 👤 HEADER
          ListTile(
            leading: GestureDetector(
              onTap: profileId != null
                  ? () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                ProfileScreen(profileId: profileId)),
                      );
                    }
                  : null,
              child: const CircleAvatar(
                backgroundColor: IndiagramTheme.surface,
                child: Icon(Icons.person),
              ),
            ),
            title: TappableUsername(
              username: username,
              profileId: profileId,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            trailing: const Icon(Icons.more_vert),
          ),

          // 🌐 Desktop/Web: Show placeholder | 📱 Mobile: Show video
          if ((() {
            bool isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
            return !isMobile;
          })()
              ? true
              : false)
            ReelWebPlaceholder(
              thumbnailUrl: widget.postId,
            )
          else if (_initialized)
            Container(
              color: IndiagramTheme.background,
              child: AspectRatio(
                aspectRatio: _controller.value.aspectRatio,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    VideoPlayer(_controller),
                    Center(
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            if (_playing) {
                              _controller.pause();
                            } else {
                              _controller.play();
                            }
                            _playing = !_playing;
                          });
                        },
                        child: Container(
                          decoration: const BoxDecoration(
                            color: IndiagramTheme.overlayBlack54,
                            shape: BoxShape.circle,
                          ),
                          padding: const EdgeInsets.all(16),
                          child: Icon(
                            _playing ? Icons.pause : Icons.play_arrow,
                            color: IndiagramTheme.textMain,
                            size: 40,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            AspectRatio(
              aspectRatio: 1,
              child: Container(
                color: IndiagramTheme.surface,
                child: const Center(child: CircularProgressIndicator()),
              ),
            ),

          // 📝 CAPTION
          if (caption.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(caption, style: const TextStyle(fontSize: 14)),
            ),

          const Divider(height: 1),

          // 💬 COMMENTS SECTION
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Comments',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 12),
                CommentsRealtimeList(postId: widget.postId),
              ],
            ),
          ),

          // ✍️ COMMENT INPUT
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border(
                  top:
                      BorderSide(color: IndiagramTheme.purple.withOpacity(.4))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _commentController,
                    decoration: InputDecoration(
                      hintText: 'Add a comment...',
                      hintStyle:
                          const TextStyle(color: IndiagramTheme.textSoft),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide(
                            color: IndiagramTheme.purple.withOpacity(.4)),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                    ),
                    maxLines: 1,
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  icon: _isSubmittingComment
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send),
                  onPressed: _isSubmittingComment ? null : _submitComment,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
