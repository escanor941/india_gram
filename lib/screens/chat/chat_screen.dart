import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../services/chat_service.dart';
import '../../core/animation/micro_animations.dart';
import '../../core/theme/indiagram_theme.dart';
import '../../widgets/messages/chat_bubble.dart';

/// Chat screen for one-to-one messaging
class ChatScreen extends StatefulWidget {
  final String conversationId;
  final String otherUserId;
  final String otherUserName;
  final String? otherUserAvatar;

  const ChatScreen({
    super.key,
    required this.conversationId,
    required this.otherUserId,
    required this.otherUserName,
    this.otherUserAvatar,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _chatService = ChatService();
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    // Mark messages as read when opening chat
    _chatService.markAsRead(widget.conversationId);
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    setState(() => _isSending = true);
    _messageController.clear();

    try {
      await _chatService.sendMessage(widget.conversationId, text);
      // Scroll to bottom after sending
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final myId = _chatService.currentUserId;

    return Scaffold(
      backgroundColor: IndiagramTheme.background,
      appBar: AppBar(
        backgroundColor: IndiagramTheme.purple,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: IndiagramTheme.textMain),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: IndiagramTheme.surface,
              backgroundImage: widget.otherUserAvatar != null
                  ? CachedNetworkImageProvider(widget.otherUserAvatar!)
                  : null,
              child: widget.otherUserAvatar == null
                  ? const Icon(Icons.person, color: IndiagramTheme.textMain, size: 20)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                widget.otherUserName,
                style: const TextStyle(
                  color: IndiagramTheme.textMain,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.videocam_outlined, color: IndiagramTheme.textMain),
            onPressed: () {
              // Video call - future feature
            },
          ),
          IconButton(
            icon: const Icon(Icons.call_outlined, color: IndiagramTheme.textMain),
            onPressed: () {
              // Voice call - future feature
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Messages list
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: _chatService.getMessages(widget.conversationId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: IndiagramTheme.textMain),
                  );
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Error: ${snapshot.error}',
                      style: const TextStyle(color: Colors.red),
                    ),
                  );
                }

                final messages = (snapshot.data ?? []).reversed.toList();

                if (messages.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 40,
                          backgroundColor: IndiagramTheme.surface,
                          backgroundImage: widget.otherUserAvatar != null
                              ? CachedNetworkImageProvider(widget.otherUserAvatar!)
                              : null,
                          child: widget.otherUserAvatar == null
                              ? const Icon(Icons.person, color: IndiagramTheme.textMain, size: 40)
                              : null,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          widget.otherUserName,
                          style: const TextStyle(
                            color: IndiagramTheme.textMain,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Start a conversation',
                          style: TextStyle(color: IndiagramTheme.textSoft, fontSize: 14),
                        ),
                      ],
                    ),
                  );
                }

                // Mark as read when messages load
                _chatService.markAsRead(widget.conversationId);

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: messages.length,
                  reverse: true,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final isMe = message['sender_id'] == myId;
                    final content = message['content'] as String? ?? '';
                    final createdAt = DateTime.tryParse(message['created_at'] ?? '') ?? DateTime.now();
                    final messageId = message['id']?.toString() ?? '$index-$createdAt';

                    return TweenAnimationBuilder<double>(
                      key: ValueKey(messageId),
                      tween: Tween(begin: 0, end: 1),
                      duration: MicroAnimations.normal,
                      curve: MicroAnimations.entranceCurve,
                      builder: (context, value, child) {
                        return Opacity(
                          opacity: value,
                          child: Transform.translate(
                            offset: Offset(isMe ? 20 * (1 - value) : -20 * (1 - value), 10 * (1 - value)),
                            child: child,
                          ),
                        );
                      },
                      child: ChatBubble(
                        message: content,
                        isMe: isMe,
                        time: createdAt,
                      ),
                    );
                  },
                );
              },
            ),
          ),
          // Message input
          _buildMessageInput(),
        ],
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: IndiagramTheme.surface,
        boxShadow: [
          BoxShadow(
            color: IndiagramTheme.neutralBlack.withOpacity(.3),
            blurRadius: 8,
            offset: const Offset(0, -2),
          )
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            // Camera icon
            IconButton(
              icon: const Icon(Icons.camera_alt_outlined, color: IndiagramTheme.textSoft),
              onPressed: () {
                // Future: Send image
              },
            ),
            // Text field
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: IndiagramTheme.purple,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  controller: _messageController,
                  style: const TextStyle(color: IndiagramTheme.textMain),
                  decoration: const InputDecoration(
                    hintText: 'Message...',
                    hintStyle: TextStyle(color: IndiagramTheme.textSoft),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                  ),
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Send button
            GestureDetector(
              onTap: _sendMessage,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: _isSending
                      ? null
                      : const LinearGradient(
                          colors: [
                            Color(0xFFFFB703), // saffron
                            Color(0xFFFF8C00),
                          ],
                        ),
                  color: _isSending ? IndiagramTheme.surface : null,
                  shape: BoxShape.circle,
                ),
                child: _isSending
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: IndiagramTheme.textMain,
                        ),
                      )
                    : const Icon(Icons.send, color: IndiagramTheme.neutralBlack, size: 20),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
