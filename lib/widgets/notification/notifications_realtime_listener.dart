import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/notification_model.dart';
import '../../models/user_model.dart';

/// 🔔 REALTIME NOTIFICATIONS LISTENER
/// 
/// Listens to notifications table for new inserts
/// Only subscribes to notifications for CURRENT USER
/// Pattern: Subscribe in initState, unsubscribe in dispose
/// Updates: Appends new notifications to list (no refetch)
class NotificationsRealtimeListener extends StatefulWidget {
  final String userId;
  final Function(NotificationModel) onNewNotification;
  
  const NotificationsRealtimeListener({
    super.key,
    required this.userId,
    required this.onNewNotification,
  });

  @override
  State<NotificationsRealtimeListener> createState() => 
      _NotificationsRealtimeListenerState();
}

class _NotificationsRealtimeListenerState 
    extends State<NotificationsRealtimeListener> {
  late RealtimeChannel _channel;
  final supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  /// Subscribe to realtime notification inserts
  void _subscribe() {
    // Subscribe ONLY to this user's notifications
    _channel = supabase.channel('notifications-${widget.userId}');

    _channel
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          callback: (payload) async {
            try {
              final newNotificationData = payload.newRecord;
              final recipientId =
                  (newNotificationData['recipient_id'] ??
                          newNotificationData['receiver_id'] ??
                          newNotificationData['user_id'])
                      ?.toString();

              if (recipientId != widget.userId) {
                return;
              }
              
              // 🔍 Fetch full notification with actor profile
              final actorData = await supabase
                  .from('profiles')
                  .select()
                  .eq('id', newNotificationData['actor_id'] as String)
                  .single();

              // 🔍 Fetch post thumbnail if applicable
              String? postThumbnail;
              if (newNotificationData['post_id'] != null) {
                try {
                  final postResult = await supabase
                      .from('posts')
                      .select('thumbnail_url')
                      .eq('id', newNotificationData['post_id'] as String)
                      .single();
                  postThumbnail = postResult['thumbnail_url'] as String?;
                } catch (e) {
                  debugPrint('⚠️ Post not found: $e');
                }
              }

              // 📱 Convert type string to enum
              NotificationType type = NotificationType.like;
              final typeStr = (newNotificationData['type'] as String).toLowerCase();
              if (typeStr.contains('like')) {
                type = NotificationType.like;
              } else if (typeStr.contains('comment')) {
                type = NotificationType.comment;
              } else if (typeStr.contains('follow')) {
                type = NotificationType.follow;
              } else if (typeStr.contains('mention')) {
                type = NotificationType.mention;
              }

              // Build notification model
              final notification = NotificationModel(
                id: newNotificationData['id'] as String,
                type: type,
                user: UserModel(
                  id: actorData['id'] as String,
                  username: actorData['username'] as String,
                  displayName: actorData['display_name'] as String? ?? actorData['username'] as String,
                  profileImageUrl: actorData['profile_photo_url'] as String? ?? '',
                ),
                postId: newNotificationData['post_id'] as String?,
                postThumbnail: postThumbnail,
                commentText: newNotificationData['comment_text'] as String?,
                createdAt: DateTime.parse(newNotificationData['created_at'] as String),
                isRead: newNotificationData['is_read'] as bool? ?? false,
              );

              // ✅ Notify parent widget
              if (mounted) {
                widget.onNewNotification(notification);
                debugPrint('✅ New notification received: ${notification.type}');
              }
            } catch (e) {
              debugPrint('❌ Error processing notification: $e');
            }
          },
        )
        .subscribe();

    debugPrint('🔔 Subscribed to notifications for user: ${widget.userId}');
  }

  @override
  void dispose() {
    // ⚠️ CRITICAL: Remove channel to prevent memory leaks
    supabase.removeChannel(_channel);
    debugPrint('🔔 Unsubscribed from notifications');
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // This widget doesn't render anything
    // It only listens and calls the callback
    return const SizedBox.shrink();
  }
}
