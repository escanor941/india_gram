import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/post_model.dart';
import '../../services/follow_service_v2.dart';
import '../../utils/constants.dart';
import '../../utils/profile_navigation.dart';
import '../../core/theme/indiagram_theme.dart';

class ReelBottomInfo extends StatefulWidget {
  final PostModel post;
  final int likeCount;
  final int commentCount;

  const ReelBottomInfo({
    super.key,
    required this.post,
    this.likeCount = 0,
    this.commentCount = 0,
  });

  @override
  State<ReelBottomInfo> createState() => _ReelBottomInfoState();
}

class _ReelBottomInfoState extends State<ReelBottomInfo> {
  bool _isExpanded = false;
  final FollowServiceV2 _followService = FollowServiceV2();
  String? _followStatus; // null | 'pending' | 'approved'
  bool _followLoading = false;

  void _showSnackBar(
    String message, {
    Duration duration = const Duration(seconds: 1),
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
  void initState() {
    super.initState();
    _loadFollowStatus();
  }

  Future<void> _loadFollowStatus() async {
    final myId = Supabase.instance.client.auth.currentUser?.id;
    if (myId == null) return;

    // Don't show follow state for own posts
    if (myId == widget.post.user.id) return;

    try {
      final status = await _followService.getFollowStatus(widget.post.user.id);
      if (!mounted) return;
      setState(() => _followStatus = status);
    } catch (_) {
      // ignore
    }
  }

  Future<void> _toggleFollow() async {
    if (_followLoading) return;

    final myId = Supabase.instance.client.auth.currentUser?.id;
    if (myId == null) return;
    if (myId == widget.post.user.id) return;

    setState(() => _followLoading = true);
    try {
      if (_followStatus != null) {
        await _followService.unfollowUser(widget.post.user.id);
      } else {
        await _followService.followUser(widget.post.user.id);
      }

      await _loadFollowStatus();

      if (!mounted) return;
      final label = _followStatus == 'approved'
          ? 'Following ${widget.post.user.username}'
          : _followStatus == 'pending'
              ? 'Follow request sent'
              : 'Unfollowed ${widget.post.user.username}';
      _showSnackBar(label, duration: const Duration(seconds: 1));
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Error: $e', duration: const Duration(seconds: 1));
    } finally {
      if (mounted) setState(() => _followLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ═════════════════════════════════════════
          // Profile Section
          // ═════════════════════════════════════════
          Row(
            children: [
              // Profile Picture
              GestureDetector(
                onTap: () {
                  ProfileNavigation.openProfile(context, widget.post.user.id);
                },
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppConstants.textPrimaryColor,
                      width: 2,
                    ),
                  ),
                  child: ClipOval(
                    child: Image.network(
                      widget.post.user.profileImageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          color: AppConstants.surfaceColor,
                          child: const Icon(
                            Icons.person,
                            color: AppConstants.textPrimaryColor,
                            size: 22,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              
              // Username + Verified Badge
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    ProfileNavigation.openProfile(context, widget.post.user.id);
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            widget.post.user.username,
                            style: const TextStyle(
                              color: AppConstants.textPrimaryColor,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              shadows: [
                                Shadow(
                                  offset: Offset(0, 1),
                                  blurRadius: 2,
                                  color: IndiagramTheme.overlayBlack45,
                                ),
                              ],
                            ),
                          ),
                          if (widget.post.user.isVerified) ...[
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.verified,
                              color: Colors.blue,
                              size: 16,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Follow',
                        style: TextStyle(
                          color: AppConstants.textSecondaryColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              
              // Follow Button
              GestureDetector(
                onTap: _followLoading ? null : _toggleFollow,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: (_followStatus == 'approved') ? AppConstants.surfaceColor : AppConstants.textPrimaryColor,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _followLoading
                        ? '...'
                        : _followStatus == 'approved'
                            ? 'Following'
                            : _followStatus == 'pending'
                                ? 'Requested'
                                : 'Follow',
                    style: TextStyle(
                      color: (_followStatus == 'approved') ? AppConstants.textPrimaryColor : AppConstants.backgroundColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // ═════════════════════════════════════════
          // Like & Comment Count (Instagram Style)
          // ═════════════════════════════════════════
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 0),
            child: Text(
              '${widget.likeCount} likes',
              style: const TextStyle(
                color: AppConstants.textPrimaryColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                shadows: [
                  Shadow(
                    offset: Offset(0, 1),
                    blurRadius: 2,
                    color: IndiagramTheme.overlayBlack45,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 8),

          // ═════════════════════════════════════════
          // Caption Section
          // ═════════════════════════════════════════
          GestureDetector(
            onTap: () {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
            child: Text(
              widget.post.caption,
              maxLines: _isExpanded ? null : 3,
              overflow: _isExpanded ? TextOverflow.visible : TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppConstants.textPrimaryColor,
                fontSize: 13,
                height: 1.4,
                shadows: [
                  Shadow(
                    offset: Offset(0, 1),
                    blurRadius: 2,
                    color: IndiagramTheme.overlayBlack45,
                  ),
                ],
              ),
            ),
          ),
          
          if (!_isExpanded && widget.post.caption.length > 100) ...[
            const SizedBox(height: 4),
            GestureDetector(
              onTap: () {
                setState(() {
                  _isExpanded = true;
                });
              },
              child: const Text(
                'more',
                style: TextStyle(
                  color: AppConstants.textSecondaryColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],

          const SizedBox(height: 8),

          // ═════════════════════════════════════════
          // Hashtags Section
          // ═════════════════════════════════════════
          if (widget.post.hashtags.isNotEmpty)
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: widget.post.hashtags.take(4).map((hashtag) {
                return GestureDetector(
                  onTap: () {
                    _showSnackBar(
                      'Search #$hashtag',
                      duration: const Duration(seconds: 1),
                    );
                  },
                  child: Text(
                    '#$hashtag',
                    style: const TextStyle(
                      color: Colors.blue,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      shadows: [
                        Shadow(
                          offset: Offset(0, 1),
                          blurRadius: 2,
                          color: IndiagramTheme.overlayBlack45,
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),

          const SizedBox(height: 8),

          // ═════════════════════════════════════════
          // Audio/Music Label
          // ═════════════════════════════════════════
          if (widget.post.audioName.isNotEmpty)
            GestureDetector(
              onTap: () {
                _showSnackBar(
                  'Playing: ${widget.post.audioName}',
                  duration: const Duration(seconds: 1),
                );
              },
              child: Row(
                children: [
                  const Icon(
                    Icons.music_note,
                    color: AppConstants.textPrimaryColor,
                    size: 14,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      widget.post.audioName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppConstants.textPrimaryColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        shadows: [
                          Shadow(
                            offset: Offset(0, 1),
                            blurRadius: 2,
                            color: IndiagramTheme.overlayBlack45,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
