import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/animation/micro_animations.dart';
import '../../widgets/messages/chat_bubble.dart';
import '../../core/theme/indiagram_theme.dart';
import '../../services/chat_service.dart';

enum _LocalMessageStatus { sending, sent, failed }

class _LocalMessage {
  final String localId;
  final String content;
  final DateTime createdAt;
  final _LocalMessageStatus status;
  final String? serverId;

  const _LocalMessage({
    required this.localId,
    required this.content,
    required this.createdAt,
    required this.status,
    this.serverId,
  });

  _LocalMessage copyWith({
    _LocalMessageStatus? status,
    String? serverId,
  }) {
    return _LocalMessage(
      localId: localId,
      content: content,
      createdAt: createdAt,
      status: status ?? this.status,
      serverId: serverId ?? this.serverId,
    );
  }
}

class _RenderMessage {
  final String key;
  final String content;
  final DateTime createdAt;
  final bool isMe;
  final ChatBubbleState? bubbleState;
  final VoidCallback? onRetry;

  const _RenderMessage({
    required this.key,
    required this.content,
    required this.createdAt,
    required this.isMe,
    this.bubbleState,
    this.onRetry,
  });
}

class ChatScreen extends StatefulWidget {
  final String conversationId;
  final String otherUserName;
  final String? otherUserAvatar;

  const ChatScreen({
    super.key,
    required this.conversationId,
    required this.otherUserName,
    this.otherUserAvatar,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final supabase = Supabase.instance.client;
  final controller = TextEditingController();
  final _chatService = ChatService();

  late final String myId;
  final List<_LocalMessage> _localMessages = [];

  @override
  void initState() {
    super.initState();
    myId = supabase.auth.currentUser!.id;
  }

  Stream<List<Map<String, dynamic>>> getMessages() {
    return _chatService.getMessages(widget.conversationId);
  }

  Future<void> send() async {
    final text = controller.text.trim();
    if (text.isEmpty) return;

    final localId = DateTime.now().microsecondsSinceEpoch.toString();
    final now = DateTime.now();

    setState(() {
      _localMessages.add(
        _LocalMessage(
          localId: localId,
          content: text,
          createdAt: now,
          status: _LocalMessageStatus.sending,
        ),
      );
    });

    controller.clear();

    await _pushLocalMessage(localId);
  }

  Future<void> _pushLocalMessage(String localId) async {
    final index = _localMessages.indexWhere((m) => m.localId == localId);
    if (index == -1) return;

    final local = _localMessages[index];

    try {
      final inserted = await _chatService.sendMessage(
        widget.conversationId,
        local.content,
      );

      if (!mounted) return;

      final serverId = inserted['id']?.toString();
      setState(() {
        _localMessages[index] = _localMessages[index].copyWith(
          status: _LocalMessageStatus.sent,
          serverId: serverId,
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _localMessages[index] = _localMessages[index].copyWith(
          status: _LocalMessageStatus.failed,
        );
      });
    }
  }

  Future<void> _retry(String localId) async {
    final index = _localMessages.indexWhere((m) => m.localId == localId);
    if (index == -1) return;

    setState(() {
      _localMessages[index] = _localMessages[index].copyWith(
        status: _LocalMessageStatus.sending,
      );
    });

    await _pushLocalMessage(localId);
  }

  List<_RenderMessage> _mergeMessages(List<Map<String, dynamic>> serverMessages) {
    final serverIds = <String>{
      for (final msg in serverMessages)
        if (msg['id'] != null) msg['id'].toString(),
    };

    final retainedLocal = _localMessages.where((local) {
      if (local.serverId == null) return true;
      return !serverIds.contains(local.serverId);
    }).toList();

    final serverRender = serverMessages.map((msg) {
      final senderId = msg['sender_id']?.toString();
      final isMe = senderId == myId;
      final createdAtRaw = msg['created_at'];
      final createdAt = createdAtRaw == null
          ? DateTime.now()
          : DateTime.parse(createdAtRaw.toString());

      return _RenderMessage(
        key: msg['id']?.toString() ?? createdAt.microsecondsSinceEpoch.toString(),
        content: (msg['content'] ?? '').toString(),
        createdAt: createdAt,
        isMe: isMe,
      );
    }).toList();

    final localRender = retainedLocal.map((local) {
      ChatBubbleState state;
      if (local.status == _LocalMessageStatus.failed) {
        state = ChatBubbleState.failed;
      } else if (local.status == _LocalMessageStatus.sending) {
        state = ChatBubbleState.sending;
      } else {
        state = ChatBubbleState.sent;
      }

      return _RenderMessage(
        key: 'local-${local.localId}',
        content: local.content,
        createdAt: local.createdAt,
        isMe: true,
        bubbleState: state,
        onRetry: local.status == _LocalMessageStatus.failed
            ? () => _retry(local.localId)
            : null,
      );
    }).toList();

    final merged = [...serverRender, ...localRender]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

    return merged;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: IndiagramTheme.background,
      appBar: AppBar(
        backgroundColor: IndiagramTheme.purple,
        title: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: IndiagramTheme.surface,
              backgroundImage: widget.otherUserAvatar != null
                  ? NetworkImage(widget.otherUserAvatar!)
                  : null,
              child: widget.otherUserAvatar == null
                  ? const Icon(Icons.person, color: IndiagramTheme.textMain, size: 18)
                  : null,
            ),
            const SizedBox(width: 10),
            Text(widget.otherUserName, style: const TextStyle(color: IndiagramTheme.textMain)),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder(
              stream: getMessages(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final messages = _mergeMessages(snapshot.data!);

                return ListView.builder(
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final msg = messages[index];
                    final isMe = msg.isMe;
                    final createdAt = msg.createdAt;
                    final messageId = msg.key;

                    return TweenAnimationBuilder<double>(
                      key: ValueKey(messageId),
                      tween: Tween(begin: 0, end: 1),
                      duration: MicroAnimations.normal,
                      curve: MicroAnimations.entranceCurve,
                      builder: (context, value, child) {
                        return Opacity(
                          opacity: value,
                          child: Transform.translate(
                            offset: Offset(isMe ? 20 * (1 - value) : -20 * (1 - value), 8 * (1 - value)),
                            child: child,
                          ),
                        );
                      },
                      child: ChatBubble(
                        message: msg.content,
                        isMe: isMe,
                        time: createdAt,
                        state: msg.bubbleState,
                        onRetry: msg.onRetry,
                      ),
                    );
                  },
                );
              },
            ),
          ),

          // Input bar
          SafeArea(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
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
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      style: const TextStyle(color: IndiagramTheme.textMain),
                      decoration: InputDecoration(
                        hintText: 'Message...',
                        hintStyle: const TextStyle(color: IndiagramTheme.textSoft),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        filled: true,
                        fillColor: IndiagramTheme.purple,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Color(0xFFFFB703), // saffron
                          Color(0xFFFF8C00),
                        ],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.send, color: IndiagramTheme.neutralBlack),
                      onPressed: send,
                    ),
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
