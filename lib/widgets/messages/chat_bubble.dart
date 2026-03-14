import 'package:flutter/material.dart';
import '../../core/theme/indiagram_theme.dart';

enum ChatBubbleState { sending, sent, failed }

class ChatBubble extends StatelessWidget {
  final String message;
  final bool isMe;
  final DateTime time;
  final ChatBubbleState? state;
  final VoidCallback? onRetry;

  const ChatBubble({
    super.key,
    required this.message,
    required this.isMe,
    required this.time,
    this.state,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(
          vertical: 6,
          horizontal: 12,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          gradient: isMe
              ? const LinearGradient(
                  colors: [
                    Color(0xFFFFB703), // saffron
                    Color(0xFFFF8C00),
                  ],
                )
              : null,
          color: isMe ? null : IndiagramTheme.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isMe ? 18 : 4),
            bottomRight: Radius.circular(isMe ? 4 : 18),
          ),
          boxShadow: [
            BoxShadow(
              color: IndiagramTheme.neutralBlack.withOpacity(.4),
              blurRadius: 6,
              offset: const Offset(0, 3),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              message,
              style: TextStyle(
                color: isMe ? IndiagramTheme.neutralBlack : IndiagramTheme.textMain,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _timeFormat(time),
                  style: TextStyle(
                    fontSize: 10,
                    color: isMe ? IndiagramTheme.overlayBlack87 : IndiagramTheme.textSoft,
                  ),
                ),
                if (isMe && state == ChatBubbleState.sending) ...[
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.schedule,
                    size: 12,
                    color: IndiagramTheme.overlayBlack87,
                  ),
                ],
                if (isMe && state == ChatBubbleState.failed) ...[
                  const SizedBox(width: 6),
                  GestureDetector(
                    onTap: onRetry,
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 12,
                          color: Colors.red,
                        ),
                        SizedBox(width: 3),
                        Text(
                          'Retry',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.red,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _timeFormat(DateTime t) {
    final h = t.hour;
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
