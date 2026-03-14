import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../core/theme/indiagram_theme.dart';
import 'chat_screen.dart';

class InboxScreen extends StatefulWidget {
  const InboxScreen({super.key});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> {
  final supabase = Supabase.instance.client;
  final _searchController = TextEditingController();
  
  late final String myId;
  bool _isSearching = false;
  List<Map<String, dynamic>> _searchResults = [];
  bool _isLoadingSearch = false;
  
  // Chat list state
  List<Map<String, dynamic>> _chats = [];
  bool _isLoadingChats = true;

  @override
  void initState() {
    super.initState();
    myId = supabase.auth.currentUser!.id;
    _loadChats();
  }

  Future<void> _loadChats() async {
    setState(() => _isLoadingChats = true);
    try {
      final chats = await getInbox();
      if (mounted) {
        setState(() {
          _chats = chats;
          _isLoadingChats = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading chats: $e');
      if (mounted) {
        setState(() => _isLoadingChats = false);
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// Get inbox using RPC - returns chats with user info and last message
  Future<List<Map<String, dynamic>>> getInbox() async {
    final res = await supabase.rpc('get_user_inbox', params: {'uid': myId});
    return List<Map<String, dynamic>>.from(res);
  }

  String _formatTime(String? timeStr) {
    if (timeStr == null) return '';
    try {
      final time = DateTime.parse(timeStr);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final messageDate = DateTime(time.year, time.month, time.day);
      
      if (messageDate == today) {
        return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
      } else if (messageDate == today.subtract(const Duration(days: 1))) {
        return 'Yesterday';
      } else {
        return '${time.day}/${time.month}';
      }
    } catch (e) {
      return '';
    }
  }

  Future<void> _searchUsers(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _isLoadingSearch = false;
      });
      return;
    }

    setState(() => _isLoadingSearch = true);

    try {
      final results = await supabase
          .from('profiles')
          .select('id, username, full_name, avatar_url')
          .neq('id', myId)
          .or('username.ilike.%$query%,full_name.ilike.%$query%')
          .limit(20);

      setState(() {
        _searchResults = List<Map<String, dynamic>>.from(results);
        _isLoadingSearch = false;
      });
    } catch (e) {
      debugPrint('Search error: $e');
      setState(() => _isLoadingSearch = false);
    }
  }

  Future<void> _openChatWithUser(Map<String, dynamic> user) async {
    try {
      final convoId = await supabase.rpc(
        'get_or_create_conversation',
        params: {
          'user1': myId,
          'user2': user['id'],
        },
      );

      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            conversationId: convoId,
            otherUserName: user['full_name'] ?? user['username'] ?? 'User',
            otherUserAvatar: user['avatar_url'],
          ),
        ),
      );
      // Refresh chats when returning
      _loadChats();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: IndiagramTheme.background,
      appBar: AppBar(
        backgroundColor: IndiagramTheme.background,
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: IndiagramTheme.textMain),
                decoration: const InputDecoration(
                  hintText: 'Search users...',
                  hintStyle: TextStyle(color: IndiagramTheme.textSoft),
                  border: InputBorder.none,
                ),
                onChanged: _searchUsers,
              )
            : const Text('Messages', style: TextStyle(color: IndiagramTheme.textMain)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: IndiagramTheme.textMain),
          onPressed: () {
            if (_isSearching) {
              setState(() {
                _isSearching = false;
                _searchController.clear();
                _searchResults = [];
              });
            } else {
              Navigator.pop(context);
            }
          },
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isSearching ? Icons.close : Icons.search,
              color: IndiagramTheme.textMain,
            ),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                  _searchResults = [];
                }
              });
            },
          ),
        ],
      ),
      body: _isSearching ? _buildSearchResults() : _buildChatList(),
    );
  }

  Widget _buildSearchResults() {
    if (_isLoadingSearch) {
      return const Center(
        child: CircularProgressIndicator(color: IndiagramTheme.textMain),
      );
    }

    if (_searchController.text.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search, size: 64, color: IndiagramTheme.textSoft),
            SizedBox(height: 16),
            Text(
              'Search for users to message',
              style: TextStyle(color: IndiagramTheme.textSoft, fontSize: 16),
            ),
          ],
        ),
      );
    }

    if (_searchResults.isEmpty) {
      return const Center(
        child: Text(
          'No users found',
          style: TextStyle(color: IndiagramTheme.textSoft, fontSize: 16),
        ),
      );
    }

    return ListView.builder(
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final user = _searchResults[index];
        final username = user['username'] as String? ?? 'User';
        final fullName = user['full_name'] as String?;
        final avatarUrl = user['avatar_url'] as String?;

        return ListTile(
          leading: CircleAvatar(
            radius: 24,
            backgroundColor: IndiagramTheme.surface,
            backgroundImage: avatarUrl != null
                ? CachedNetworkImageProvider(avatarUrl)
                : null,
            child: avatarUrl == null
                ? const Icon(Icons.person, color: IndiagramTheme.textMain)
                : null,
          ),
          title: Text(
            fullName ?? username,
            style: const TextStyle(color: IndiagramTheme.textMain, fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            '@$username',
            style: const TextStyle(color: IndiagramTheme.textSoft),
          ),
          onTap: () => _openChatWithUser(user),
        );
      },
    );
  }

  Widget _buildChatList() {
    if (_isLoadingChats) {
      return const Center(
        child: CircularProgressIndicator(color: IndiagramTheme.textMain),
      );
    }

    if (_chats.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.chat_bubble_outline, size: 80, color: IndiagramTheme.textSoft),
            const SizedBox(height: 16),
            const Text(
              'No messages yet',
              style: TextStyle(
                color: IndiagramTheme.textMain,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tap the search icon to find people',
              style: TextStyle(color: IndiagramTheme.textSoft, fontSize: 14),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                setState(() => _isSearching = true);
              },
              icon: const Icon(Icons.search),
              label: const Text('Search Users'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: IndiagramTheme.textMain,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadChats,
      child: ListView.builder(
        itemCount: _chats.length,
        itemBuilder: (context, index) {
          final chat = _chats[index];
          final username = chat['username'] as String? ?? 'User';
          final fullName = chat['full_name'] as String?;
          final avatarUrl = chat['avatar_url'] as String?;
          final lastMessage = chat['last_message'] as String?;
          final lastTime = chat['last_time']?.toString();

          return ListTile(
            leading: CircleAvatar(
              radius: 28,
              backgroundColor: IndiagramTheme.surface,
              backgroundImage: avatarUrl != null ? CachedNetworkImageProvider(avatarUrl) : null,
              child: avatarUrl == null ? const Icon(Icons.person, color: IndiagramTheme.textMain) : null,
            ),
            title: Text(
              fullName ?? username,
              style: const TextStyle(color: IndiagramTheme.textMain, fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              lastMessage ?? 'Tap to chat',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: IndiagramTheme.textSoft),
            ),
            trailing: Text(
              _formatTime(lastTime),
              style: const TextStyle(color: IndiagramTheme.textSoft, fontSize: 12),
            ),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatScreen(
                    conversationId: chat['conversation_id'],
                    otherUserName: fullName ?? username,
                    otherUserAvatar: avatarUrl,
                  ),
                ),
              );
              // Refresh when returning
              _loadChats();
            },
          );
        },
      ),
    );
  }
}
