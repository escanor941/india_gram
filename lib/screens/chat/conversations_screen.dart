import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../services/chat_service.dart';
import '../../utils/constants.dart';
import 'chat_screen.dart';

/// Conversations list screen (DMs inbox)
class ConversationsScreen extends StatefulWidget {
  const ConversationsScreen({super.key});

  @override
  State<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends State<ConversationsScreen> {
  final _chatService = ChatService();
  bool _isLoading = true;
  List<Map<String, dynamic>> _conversations = [];

  @override
  void initState() {
    super.initState();
    _loadConversations();
  }

  Future<void> _loadConversations() async {
    try {
      final conversations = await _chatService.getConversationsWithDetails();
      if (mounted) {
        setState(() {
          _conversations = conversations;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading conversations: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppConstants.backgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppConstants.textPrimaryColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Messages',
          style: TextStyle(
            color: AppConstants.textPrimaryColor,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_square, color: AppConstants.textPrimaryColor),
            onPressed: () {
              // Future: New message composer
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppConstants.textPrimaryColor),
            )
          : _conversations.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _loadConversations,
                  color: AppConstants.primaryColor,
                  backgroundColor: AppConstants.surfaceColor,
                  strokeWidth: 3,
                  displacement: 52,
                  child: ListView.builder(
                    itemCount: _conversations.length,
                    itemBuilder: (context, index) {
                      final conversation = _conversations[index];
                      return _ConversationTile(
                        conversation: conversation,
                        chatService: _chatService,
                        onTap: () => _openChat(conversation),
                      );
                    },
                  ),
                ),
    );
  }

  Widget _buildEmptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.chat_bubble_outline,
            size: 80,
            color: AppConstants.textSecondaryColor,
          ),
          SizedBox(height: 16),
          Text(
            'No messages yet',
            style: TextStyle(
              color: AppConstants.textPrimaryColor,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Start a conversation from someone\'s profile',
            style: TextStyle(
              color: AppConstants.textSecondaryColor,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  void _openChat(Map<String, dynamic> conversation) {
    final otherUser = _chatService.getOtherUser(conversation);
    if (otherUser == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChatScreen(
          conversationId: conversation['id'] as String,
          otherUserId: otherUser['id'] as String,
          otherUserName: otherUser['username'] as String? ?? 'User',
          otherUserAvatar: otherUser['avatar_url'] as String?,
        ),
      ),
    ).then((_) => _loadConversations()); // Refresh on return
  }
}

/// Conversation tile widget
class _ConversationTile extends StatelessWidget {
  final Map<String, dynamic> conversation;
  final ChatService chatService;
  final VoidCallback onTap;

  const _ConversationTile({
    required this.conversation,
    required this.chatService,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final otherUser = chatService.getOtherUser(conversation);
    if (otherUser == null) return const SizedBox.shrink();

    final username = otherUser['username'] as String? ?? 'User';
    final fullName = otherUser['full_name'] as String?;
    final avatarUrl = otherUser['avatar_url'] as String?;
    
    // Get last message (now a single Map, not a List)
    final lastMessage = conversation['last_message'] as Map<String, dynamic>?;
    final lastMessageContent = lastMessage?['content'] as String? ?? '';
    final lastMessageTime = lastMessage != null
        ? DateTime.tryParse(lastMessage['created_at'] ?? '')
        : null;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            // Avatar
            CircleAvatar(
              radius: 28,
              backgroundColor: AppConstants.surfaceColor,
              backgroundImage: avatarUrl != null
                  ? CachedNetworkImageProvider(avatarUrl)
                  : null,
              child: avatarUrl == null
                  ? const Icon(Icons.person, color: AppConstants.textPrimaryColor, size: 28)
                  : null,
            ),
            const SizedBox(width: 12),
            // Name and last message
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    fullName ?? username,
                    style: const TextStyle(
                      color: AppConstants.textPrimaryColor,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          lastMessageContent.isEmpty
                              ? 'No messages yet'
                              : lastMessageContent,
                          style: const TextStyle(
                            color: AppConstants.textSecondaryColor,
                            fontSize: 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (lastMessageTime != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          _formatTime(lastMessageTime),
                          style: const TextStyle(
                            color: AppConstants.textSecondaryColor,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            // Camera icon (for quick photo send)
            IconButton(
              icon: const Icon(Icons.camera_alt_outlined, color: AppConstants.textSecondaryColor),
              onPressed: () {
                // Future: Quick photo send
              },
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inMinutes < 1) {
      return 'Now';
    } else if (diff.inHours < 1) {
      return '${diff.inMinutes}m';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}d';
    } else {
      return '${time.day}/${time.month}';
    }
  }
}
