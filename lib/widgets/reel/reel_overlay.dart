import 'package:flutter/material.dart';
import '../../models/post_model.dart';
import '../../utils/constants.dart';
import '../../core/theme/indiagram_theme.dart';
import '../../core/animation/micro_animations.dart';
import '../../utils/helpers.dart';
import '../like_count_listener.dart';

class ReelOverlay extends StatelessWidget {
  final PostModel post;
  final bool isLiked;
  final int likeCount;
  final int commentCount;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onShare;
  final bool isLoadingLike;
  final bool useRealtimeLikes; // ← NEW: Enable realtime like count

  const ReelOverlay({
    super.key,
    required this.post,
    required this.isLiked,
    required this.likeCount,
    required this.commentCount,
    required this.onLike,
    required this.onComment,
    required this.onShare,
    this.isLoadingLike = false,
    this.useRealtimeLikes = false, // ← NEW: Default to false for backward compat
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Like Button
        _ActionButton(
          icon: isLiked ? Icons.favorite : Icons.favorite_border,
          label: 'Like',
          count: useRealtimeLikes
              ? LikeCountListener(postId: post.id)
              : Helpers.formatNumber(likeCount),
          color: isLiked ? Colors.red : AppConstants.textPrimaryColor,
          onTap: onLike,
          isLoading: isLoadingLike,
        ),
        const SizedBox(height: 20),

        // Comment Button
        _ActionButton(
          icon: Icons.chat_bubble_outline,
          label: 'Comment',
          count: Helpers.formatNumber(commentCount),
          color: AppConstants.textPrimaryColor,
          onTap: onComment,
        ),
        const SizedBox(height: 20),

        // Share Button
        _ActionButton(
          icon: Icons.send,
          label: 'Share',
          count: Helpers.formatNumber(post.sharesCount),
          color: AppConstants.textPrimaryColor,
          onTap: onShare,
        ),
        const SizedBox(height: 20),

        // More Options Button
        GestureDetector(
          onTap: () => _showMoreOptions(context),
          child: Container(
            padding: const EdgeInsets.all(8),
            child: const Icon(
              Icons.more_horiz,
              color: AppConstants.textPrimaryColor,
              size: 28,
            ),
          ),
        ),
      ],
    );
  }

  void _showSnackBar(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 1),
  }) {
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

  void _showMoreOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppConstants.surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppConstants.textSecondaryColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              _MoreOption(
                icon: Icons.bookmark_border,
                label: 'Save',
                onTap: () {
                  Navigator.pop(context);
                  _showSnackBar(
                    context,
                    'Saved (UI only)',
                    duration: const Duration(seconds: 1),
                  );
                },
              ),
              _MoreOption(
                icon: Icons.link,
                label: 'Copy Link',
                onTap: () {
                  Navigator.pop(context);
                  _showSnackBar(
                    context,
                    'Link copied (UI only)',
                    duration: const Duration(seconds: 1),
                  );
                },
              ),
              _MoreOption(
                icon: Icons.report_outlined,
                label: 'Report',
                onTap: () {
                  Navigator.pop(context);
                  _showSnackBar(
                    context,
                    'Report (UI only)',
                    duration: const Duration(seconds: 1),
                  );
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}

class _ActionButton extends StatefulWidget {
  final IconData icon;
  final String label;
  final dynamic count; // ← Can be String or Widget
  final Color color;
  final VoidCallback onTap;
  final bool isLoading;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.count,
    required this.color,
    required this.onTap,
    this.isLoading = false,
  });

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.isLoading
          ? null
          : () {
              debugPrint('🔥 BUTTON TAPPED: ${widget.label}');
              widget.onTap();
            },
      onTapDown: widget.isLoading ? null : (_) => _setPressed(true),
      onTapUp: widget.isLoading ? null : (_) => _setPressed(false),
      onTapCancel: widget.isLoading ? null : () => _setPressed(false),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Icon with background
          AnimatedScale(
            scale: _pressed ? 0.94 : 1,
            duration: MicroAnimations.veryFast,
            curve: MicroAnimations.pulseCurve,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: IndiagramTheme.neutralBlack.withOpacity(0.1),
              ),
              child: widget.isLoading
                  ? SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(widget.color),
                      ),
                    )
                  : Icon(
                      widget.icon,
                      color: widget.color,
                      size: 32,
                    ),
            ),
          ),
          const SizedBox(height: 4),
          AnimatedOpacity(
            opacity: _pressed ? 0.88 : 1,
            duration: MicroAnimations.veryFast,
            child: widget.count is Widget
                ? widget.count as Widget
                : Text(
                    widget.count as String,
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
          const SizedBox(height: 2),
          // Label
          AnimatedOpacity(
            opacity: _pressed ? 0.88 : 1,
            duration: MicroAnimations.veryFast,
            child: Text(
              widget.label,
              style: const TextStyle(
                color: AppConstants.textPrimaryColor,
                fontSize: 10,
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
    );
  }
}

class _MoreOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _MoreOption({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppConstants.textPrimaryColor),
      title: Text(
        label,
        style: const TextStyle(color: AppConstants.textPrimaryColor),
      ),
      onTap: onTap,
    );
  }
}
