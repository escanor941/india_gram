import '../config/supabase_config.dart';
import '../models/notification_model.dart';
import '../models/user_model.dart';
import 'package:postgrest/postgrest.dart';

/// Notification service for handling notifications from Supabase
class NotificationService {
  final supabase = SupabaseConfig.client;
  static const List<String> _recipientColumns = [
    'recipient_id',
    'receiver_id',
    'user_id',
  ];

  bool _isMissingColumnError(PostgrestException error, String columnName) {
    final message =
        '${error.message} ${error.details ?? ''} ${error.hint ?? ''}'.toLowerCase();
    return error.code == '42703' ||
      error.code == 'PGRST204' ||
      message.contains('could not find') ||
        (message.contains(columnName.toLowerCase()) &&
        (message.contains('does not exist') ||
          message.contains('could not find')));
  }

  Future<T> _withRecipientColumn<T>(
    Future<T> Function(String recipientColumn) operation,
  ) async {
    PostgrestException? lastMissingColumnError;

    for (final column in _recipientColumns) {
      try {
        return await operation(column);
      } on PostgrestException catch (error) {
        if (_isMissingColumnError(error, column)) {
          lastMissingColumnError = error;
          continue;
        }
        rethrow;
      }
    }

    if (lastMissingColumnError != null) {
      throw lastMissingColumnError;
    }
    throw Exception('No compatible notification recipient column found.');
  }

  /// Fetch notifications for the current user
  /// Orders by created_at DESC and joins actor profile data
  Future<List<NotificationModel>> fetchNotifications() async {
    try {
      final userId = SupabaseConfig.currentUserId;
      if (userId == null) {
        return [];
      }

      final response = await _withRecipientColumn(
        (recipientColumn) => supabase
            .from('notifications')
            .select('''
              id,
              type,
              post_id,
              is_read,
              created_at,
              actor:actor_id (
                id,
                username,
                profile_photo_url
              ),
              post:post_id (
                thumbnail_url
              )
            ''')
            .eq(recipientColumn, userId)
            .order('created_at', ascending: false),
      );

      final notifications = (response as List<dynamic>).map((data) {
        final actorData = data['actor'] as Map<String, dynamic>?;
        final postData = data['post'] as Map<String, dynamic>?;

        if (actorData == null) return null;

        final actor = UserModel(
          id: actorData['id'] as String,
          username: actorData['username'] as String,
          displayName: actorData['username'] as String, // Using username as display name
          profileImageUrl: actorData['profile_photo_url'] as String? ?? '',
        );

        // Map database notification type to enum
        NotificationType type;
        switch (data['type'] as String) {
          case 'like':
            type = NotificationType.like;
            break;
          case 'comment':
            type = NotificationType.comment;
            break;
          case 'follow':
            type = NotificationType.follow;
            break;
          case 'follow_request':
            type = NotificationType.follow_request;
            break;
          case 'mention':
            type = NotificationType.mention;
            break;
          default:
            type = NotificationType.like; // fallback
        }

        return NotificationModel(
          id: data['id'] as String,
          user: actor,
          type: type,
          postId: data['post_id'] as String?,
          postThumbnail: postData?['thumbnail_url'] as String?,
          commentText: null, // No comment_text field in notifications table
          createdAt: DateTime.parse(data['created_at'] as String),
          isRead: data['is_read'] as bool? ?? false,
        );
      }).whereType<NotificationModel>().toList();

      return notifications;
    } catch (e) {
      print('Failed to fetch notifications: $e');
      return [];
    }
  }

  /// Mark a specific notification as read
  /// Only allows marking own notifications as read
  Future<bool> markAsRead(String notificationId) async {
    try {
      final userId = SupabaseConfig.currentUserId;
      if (userId == null) {
        return false;
      }
      await _withRecipientColumn(
        (recipientColumn) => supabase
            .from('notifications')
            .update({'is_read': true})
            .eq('id', notificationId)
            .eq(recipientColumn, userId)
            .select('id')
            .single(),
      );

      return true;
    } catch (e) {
      print('Failed to mark notification as read: $e');
      return false;
    }
  }

  /// Fetch unread notification count for current user
  Future<int> fetchUnreadCount() async {
    try {
      final userId = SupabaseConfig.currentUserId;
      if (userId == null) {
        return 0;
      }

      final response = await _withRecipientColumn(
        (recipientColumn) => supabase
            .from('notifications')
            .select('id')
            .eq(recipientColumn, userId)
            .eq('is_read', false),
      );

      return (response as List).length;
    } catch (e) {
      print('Failed to fetch unread count: $e');
      return 0;
    }
  }

  /// Mark all notifications as read for current user
  Future<bool> markAllAsRead() async {
    try {
      final userId = SupabaseConfig.currentUserId;
      if (userId == null) {
        return false;
      }

      await _withRecipientColumn(
        (recipientColumn) => supabase
            .from('notifications')
            .update({'is_read': true})
            .eq(recipientColumn, userId)
            .eq('is_read', false),
      );

      return true;
    } catch (e) {
      print('Failed to mark all notifications as read: $e');
      return false;
    }
  }
}
