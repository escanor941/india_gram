import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/comment_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../utils/constants.dart';
import '../../screens/main_screen.dart' show avatarNotifier;

class CommentInput extends ConsumerStatefulWidget {
  final String postId;
  final VoidCallback? onCommentAdded;

  const CommentInput({
    super.key,
    required this.postId,
    this.onCommentAdded,
  });

  @override
  ConsumerState<CommentInput> createState() => _CommentInputState();
}

class _CommentInputState extends ConsumerState<CommentInput> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  bool _isSubmitting = false;

  bool get _canSubmit => _controller.text.trim().isNotEmpty && !_isSubmitting;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _submitComment() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _isSubmitting) return;

    setState(() => _isSubmitting = true);
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) {
        _showSnackBar('Please sign in to comment.');
        return;
      }

      await Supabase.instance.client.from('comments').insert({
        'post_id': widget.postId,
        'user_id': userId,
        'comment_text': text,
      });

      await ref.read(commentsProvider(widget.postId).notifier).refresh();
      widget.onCommentAdded?.call();

      if (mounted) {
        _controller.clear();
        _focusNode.unfocus();
        HapticFeedback.lightImpact();
        _showSnackBar(
          'Comment posted.',
          duration: const Duration(seconds: 1),
        );
      }
    } catch (e) {
      _showRetrySnackBar(
        'Could not post comment. Check your connection and retry.',
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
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

  void _showRetrySnackBar(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: SnackBarAction(
            label: 'Retry',
            onPressed: _canSubmit ? _submitComment : () {},
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppConstants.backgroundColor,
        border: Border(
          top: BorderSide(
            color: AppConstants.dividerColor,
            width: 1,
          ),
        ),
      ),
      padding: EdgeInsets.only(
        left: AppConstants.paddingMedium,
        right: AppConstants.paddingMedium,
        top: AppConstants.paddingMedium,
        bottom: MediaQuery.of(context).viewInsets.bottom +
            AppConstants.paddingMedium,
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isSubmitting) ...[
              const LinearProgressIndicator(minHeight: 2),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                ValueListenableBuilder<String?>(
                  valueListenable: avatarNotifier,
                  builder: (context, avatarUrl, _) {
                    final hasAvatar = avatarUrl != null && avatarUrl.isNotEmpty;
                    return CircleAvatar(
                      radius: 18,
                      backgroundColor: AppConstants.surfaceColor,
                      backgroundImage:
                          hasAvatar ? NetworkImage(avatarUrl) : null,
                      onBackgroundImageError: hasAvatar ? (_, __) {} : null,
                      child: hasAvatar
                          ? null
                          : const Icon(
                              Icons.person,
                              size: 18,
                              color: AppConstants.textSecondaryColor,
                            ),
                    );
                  },
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _focusNode,
                    enabled: !_isSubmitting,
                    maxLines: null,
                    maxLength: AppConstants.commentMaxLength,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _submitComment(),
                    decoration: const InputDecoration(
                      hintText: AppStrings.commentPlaceholder,
                      border: InputBorder.none,
                      counterText: '',
                      contentPadding: EdgeInsets.zero,
                    ),
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
                IconButton(
                  onPressed: _isSubmitting
                      ? null
                      : () {
                          _showSnackBar(
                            'Emoji picker (UI only)',
                            duration: const Duration(seconds: 1),
                          );
                        },
                  icon: const Icon(
                    Icons.emoji_emotions_outlined,
                    color: AppConstants.textSecondaryColor,
                  ),
                ),
                IconButton(
                  onPressed: _canSubmit ? _submitComment : null,
                  icon: Icon(
                    Icons.send,
                    color: _canSubmit
                        ? AppConstants.primaryColor
                        : AppConstants.textSecondaryColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
