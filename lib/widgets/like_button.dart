import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/post_provider.dart';
import '../core/theme/indiagram_theme.dart';

/// ❤️ LIKE BUTTON - UI + Actions
/// - Displays isLiked from provider (source of truth)
/// - Displays likesCount from provider (source of truth)
/// - Sends like/unlike actions to service
/// - Provider updates counts automatically via realtime
class LikeButton extends ConsumerStatefulWidget {
  final String postId;

  const LikeButton({
    super.key,
    required this.postId,
  });

  @override
  ConsumerState<LikeButton> createState() => _LikeButtonState();
}

class _LikeButtonState extends ConsumerState<LikeButton> {
  bool _actionInFlight = false;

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
    final posts = ref.watch(postsProvider);
    final post = posts.firstWhereOrNull((p) => p.id == widget.postId);

    if (post == null) {
      return const SizedBox.shrink();
    }

    return GestureDetector(
      onTap: _actionInFlight
          ? null
          : () async {
              setState(() => _actionInFlight = true);
        final notifier = ref.read(postsProvider.notifier);

        try {
          if (post.isLiked) {
            await notifier.unlike(widget.postId);
          } else {
            await notifier.like(widget.postId);
          }
        } catch (e) {
          debugPrint('❌ [LikeButton] Error: $e');
          _showSnackBar('❌ Failed to update like: $e');
        } finally {
          if (mounted) {
            setState(() => _actionInFlight = false);
          }
        }
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            post.isLiked ? Icons.favorite : Icons.favorite_border,
            color: post.isLiked ? Colors.red : IndiagramTheme.textSoft,
            size: 24,
          ),
          if (post.likesCount > 0)
            Text(
              '${post.likesCount}',
              style: const TextStyle(
                fontSize: 10,
                color: IndiagramTheme.textSoft,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (_actionInFlight)
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: SizedBox(
                  width: 10,
                  height: 10,
                  child: CircularProgressIndicator(strokeWidth: 1.5),
                ),
              ),
        ],
      ),
    );
  }
}

extension _ListFirstWhereOrNull<T> on List<T> {
  T? firstWhereOrNull(bool Function(T) test) {
    try {
      return firstWhere(test);
    } catch (e) {
      return null;
    }
  }
}
