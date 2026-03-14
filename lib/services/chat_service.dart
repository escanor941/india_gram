import 'package:supabase_flutter/supabase_flutter.dart';

/// Chat service for handling direct messages
/// 
/// Features:
/// - One-to-one conversations
/// - Real-time messages
/// - No duplicate chats
/// 
/// Schema uses conversation_members join table:
/// - conversations (id, created_at, updated_at)
/// - conversation_members (conversation_id, user_id, joined_at)
/// - messages (id, conversation_id, sender_id, content, read_at, created_at)
class ChatService {
  final SupabaseClient _supabase = Supabase.instance.client;

  /// Get current user ID
  String? get currentUserId => _supabase.auth.currentUser?.id;

  /// Open or create a conversation with another user
  /// 
  /// Uses RPC function to get existing conversation or create new one
  /// Returns conversation ID
  Future<String> openChat(String otherUserId) async {
    final myId = _supabase.auth.currentUser!.id;

    final res = await _supabase.rpc(
      'get_or_create_conversation',
      params: {
        'user1': myId,
        'user2': otherUserId,
      },
    );

    return res as String;
  }

  /// Stream messages for a conversation (realtime)
  /// 
  /// Returns a stream of messages ordered by created_at
  Stream<List<Map<String, dynamic>>> getMessages(String conversationId) {
    return _supabase
        .from('messages')
        .stream(primaryKey: ['id'])
        .eq('conversation_id', conversationId)
        .order('created_at')
        .map((e) => e.toList());
  }

  /// Send a message in a conversation
  /// Returns inserted message row for optimistic/UI merge.
  Future<Map<String, dynamic>> sendMessage(String conversationId, String text) async {
    final myId = _supabase.auth.currentUser!.id;

    final inserted = await _supabase
        .from('messages')
        .insert({
          'conversation_id': conversationId,
          'sender_id': myId,
          'content': text,
        })
        .select()
        .single();

    return Map<String, dynamic>.from(inserted);
  }

  /// Get all conversations for current user with member details
  Future<List<Map<String, dynamic>>> getConversationsWithDetails() async {
    final myId = _supabase.auth.currentUser!.id;

    // Get conversations where current user is a member
    final myConvos = await _supabase
        .from('conversation_members')
        .select('conversation_id')
        .eq('user_id', myId);

    if (myConvos.isEmpty) return [];

    final convoIds = (myConvos as List).map((c) => c['conversation_id']).toList();

    // Get conversation details with other members
    final conversations = await _supabase
        .from('conversations')
        .select('''
          id,
          created_at,
          updated_at
        ''')
        .inFilter('id', convoIds)
        .order('updated_at', ascending: false);

    // For each conversation, get the other member
    final result = <Map<String, dynamic>>[];
    for (final convo in conversations) {
      final convoId = convo['id'];
      
      // Get other member(s)
      final members = await _supabase
          .from('conversation_members')
          .select('user_id, profiles(id, username, avatar_url, full_name)')
          .eq('conversation_id', convoId)
          .neq('user_id', myId);

      // Get last message
      final lastMessages = await _supabase
          .from('messages')
          .select('content, created_at, sender_id')
          .eq('conversation_id', convoId)
          .order('created_at', ascending: false)
          .limit(1);

      result.add({
        ...convo,
        'other_user': members.isNotEmpty ? members.first['profiles'] : null,
        'last_message': lastMessages.isNotEmpty ? lastMessages.first : null,
      });
    }

    return result;
  }

  /// Get all conversations for current user (non-realtime)
  Future<List<Map<String, dynamic>>> getConversations() async {
    return getConversationsWithDetails();
  }

  /// Mark messages as read
  Future<void> markAsRead(String conversationId) async {
    final myId = _supabase.auth.currentUser!.id;

    await _supabase
        .from('messages')
        .update({'read_at': DateTime.now().toIso8601String()})
        .eq('conversation_id', conversationId)
        .neq('sender_id', myId)
        .isFilter('read_at', null);
  }

  /// Get other user in conversation (for conversation_members schema)
  Map<String, dynamic>? getOtherUser(Map<String, dynamic> conversation) {
    return conversation['other_user'] as Map<String, dynamic>?;
  }

  /// Delete a message
  Future<void> deleteMessage(String messageId) async {
    await _supabase.from('messages').delete().eq('id', messageId);
  }

  /// Get unread message count
  Future<int> getUnreadCount() async {
    final myId = _supabase.auth.currentUser?.id;
    if (myId == null) return 0;

    // Get my conversations
    final myConvos = await _supabase
        .from('conversation_members')
        .select('conversation_id')
        .eq('user_id', myId);

    if (myConvos.isEmpty) return 0;

    final convoIds = (myConvos as List).map((c) => c['conversation_id']).toList();

    final res = await _supabase
        .from('messages')
        .select('id')
        .inFilter('conversation_id', convoIds)
        .neq('sender_id', myId)
        .isFilter('read_at', null);

    return (res as List).length;
  }
}
