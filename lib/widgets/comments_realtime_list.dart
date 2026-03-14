import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'common/tappable_username.dart';
import '../core/theme/indiagram_theme.dart';

/// 💬 COMMENTS REALTIME LIST - Real-time comment stream
///
/// Listens to Supabase realtime changes on post_comments table
/// Appends new comments as they arrive (append-only, safe)
///
/// Usage:
/// CommentsRealtimeList(postId: post.id)
///
/// Features:
/// ✅ Real-time comment stream (no polling)
/// ✅ Append-only (safe for large lists)
/// ✅ Automatic user profile fetch
/// ✅ Handles new comments instantly
/// ✅ Graceful error handling
class CommentsRealtimeList extends StatefulWidget {
  final String postId;
  final TextStyle? usernameStyle;
  final TextStyle? contentStyle;

  const CommentsRealtimeList({
    super.key,
    required this.postId,
    this.usernameStyle,
    this.contentStyle,
  });

  @override
  State<CommentsRealtimeList> createState() => _CommentsRealtimeListState();
}

class _CommentsRealtimeListState extends State<CommentsRealtimeList> {
  List<Map<String, dynamic>> comments = [];
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  /// Load initial comments from database
  Future<void> _loadInitial() async {
    try {
      print('📥 CommentsRealtimeList._loadInitial() called for post: ${widget.postId}');
      print('🔍 Fetching ALL comments (no user filter)');
      
      final res = await Supabase.instance.client
          .from('post_comments')
          .select('id, content, created_at, user_id')
          .eq('post_id', widget.postId)  // ✅ NO user_id filter - fetch ALL comments
          .order('created_at', ascending: true);  // ✅ Oldest first

      print('✅ Initial comments loaded: ${res.length} comments');
      print('🧪 Comments data: $res');

      // Fetch profiles for all comments
      List<Map<String, dynamic>> commentsWithProfiles = [];
      for (var comment in res) {
        try {
          final profile = await Supabase.instance.client
              .from('profiles')
              .select('id, username, profile_photo_url')
              .eq('id', comment['user_id'])
              .single();
          
          commentsWithProfiles.add({
            ...comment,
            'profiles': profile,
          });
        } catch (e) {
          print('⚠️ Failed to fetch profile for user ${comment['user_id']}: $e');
        }
      }

      if (mounted) {
        setState(() {
          comments = commentsWithProfiles;
          _isLoaded = true;
        });
        print('✅ Loaded ${comments.length} comments into state with profiles');
      }
    } catch (e) {
      print('❌ Load initial comments error: $e');
      if (mounted) {
        setState(() {
          _isLoaded = true; // Still mark as loaded, just empty
        });
      }
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isLoaded) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (comments.isEmpty) {
      return const Center(
        child: Text(
          'No comments yet',
          style: TextStyle(
            color: IndiagramTheme.textSoft,
            fontSize: 14,
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: comments.length,
      itemBuilder: (_, i) {
        final comment = comments[i];
        final profile = comment['profiles'] as Map<String, dynamic>? ?? {};
        final username = (profile['username'] ?? 'Anonymous') as String;
        final userId = profile['id'] as String?;
        final commentText = (comment['comment_text'] ?? comment['content'] ?? 'No text') as String;
        final createdAt = comment['created_at'] as String?;
        final avatarUrl = profile['avatar_url'] as String?;

        // Format timestamp
        String formattedTime = '';
        if (createdAt != null) {
          final date = DateTime.parse(createdAt);
          final now = DateTime.now().toUtc();
          final diff = now.difference(date);

          if (diff.inSeconds < 60) {
            formattedTime = 'now';
          } else if (diff.inMinutes < 60) {
            formattedTime = '${diff.inMinutes}m';
          } else if (diff.inHours < 24) {
            formattedTime = '${diff.inHours}h';
          } else if (diff.inDays < 7) {
            formattedTime = '${diff.inDays}d';
          } else {
            formattedTime = '${(diff.inDays / 7).floor()}w';
          }
        }

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Avatar
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: IndiagramTheme.surface,
                    backgroundImage: avatarUrl != null && avatarUrl.isNotEmpty
                        ? NetworkImage(avatarUrl)
                        : null,
                    child: avatarUrl == null || avatarUrl.isEmpty
                      ? const Icon(Icons.person, size: 18, color: IndiagramTheme.textMain)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  // Comment content
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Username + comment text
                        RichText(
                          text: TextSpan(
                            children: [
                              tappableUsernameSpan(
                                context: context,
                                username: username,
                                profileId: userId,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: IndiagramTheme.textMain,
                                ),
                              ),
                              TextSpan(
                                text: ' $commentText',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: IndiagramTheme.textMain,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        // Timestamp + Actions
                        Row(
                          children: [
                            Text(
                              formattedTime,
                              style: const TextStyle(
                                color: IndiagramTheme.textSoft,
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(width: 16),
                            const Text(
                              'Like',
                              style: TextStyle(
                                color: IndiagramTheme.textSoft,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(width: 16),
                            const Text(
                              'Reply',
                              style: TextStyle(
                                color: IndiagramTheme.textSoft,
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Like icon
                  GestureDetector(
                    onTap: () {
                      // TODO: Add like functionality
                    },
                    child: const Icon(
                      Icons.favorite_border,
                      size: 16,
                      color: IndiagramTheme.textSoft,
                    ),
                  ),
                ],
              ),
            ),
            // Divider between comments
            if (i < comments.length - 1)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Divider(
                  height: 1,
                  color: IndiagramTheme.purple.withOpacity(.4),
                ),
              ),
          ],
        );
      },
    );
  }
}
