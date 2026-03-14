import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/notification_model.dart';
import '../../services/follow_service_v2.dart';
import '../../core/theme/indiagram_theme.dart';
import '../common/tappable_username.dart';

class NotificationItem extends ConsumerWidget {
  final NotificationModel notification;
  final VoidCallback? onMarkAsRead;
  final Function? onRefresh;

  const NotificationItem({
    super.key,
    required this.notification,
    this.onMarkAsRead,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      splashColor: IndiagramTheme.saffron.withOpacity(.2),
      onTap: () {
        // Call the callback to mark as read
        onMarkAsRead?.call();
        _handleNotificationTap(context);
      },
      child: Container(
        margin: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 6,
        ),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: IndiagramTheme.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: IndiagramTheme.neutralBlack.withOpacity(.4),
              blurRadius: 8,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Row(
          children: [
            // ICON with Saffron Glow
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: IndiagramTheme.saffron.withOpacity(.15),
              ),
              child: Icon(
                _getIcon(notification.type),
                color: IndiagramTheme.saffron,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),

            // TEXT Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Username and Message
                  RichText(
                    text: TextSpan(
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.4,
                      ),
                      children: [
                        tappableUsernameSpan(
                          context: context,
                          username: notification.user.username,
                          profileId: notification.user.id,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            height: 1.4,
                            color: IndiagramTheme.textMain,
                          ),
                        ),
                        TextSpan(
                          text: ' ${notification.message}',
                          style: const TextStyle(
                            color: IndiagramTheme.textSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),

                  // Time
                  Text(
                    _timeAgo(notification.createdAt),
                    style: const TextStyle(
                      color: IndiagramTheme.textSoft,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: 12),

            // Post Thumbnail or Follow Button
            if (notification.postThumbnail != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  notification.postThumbnail!,
                  width: 48,
                  height: 64,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 48,
                      height: 64,
                      color: IndiagramTheme.purple,
                      child: const Icon(
                        Icons.image,
                        size: 24,
                        color: IndiagramTheme.textSoft,
                      ),
                    );
                  },
                ),
              )
            else if (notification.type == NotificationType.follow)
              _FollowButton(notification: notification)
            else if (notification.type == NotificationType.follow_request)
              _FollowRequestButtons(notification: notification, onRefresh: onRefresh),

            // Unread Indicator
            if (!notification.isRead)
              Container(
                width: 8,
                height: 8,
                margin: const EdgeInsets.only(left: 8),
                decoration: const BoxDecoration(
                  color: IndiagramTheme.saffron,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }

  IconData _getIcon(NotificationType type) {
    switch (type) {
      case NotificationType.like:
        return Icons.favorite;
      case NotificationType.comment:
        return Icons.comment;
      case NotificationType.follow:
        return Icons.person_add;
      case NotificationType.follow_request:
        return Icons.person_add_outlined;
      case NotificationType.mention:
        return Icons.alternate_email;
    }
  }

  String _timeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);

    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m';
    }
    if (diff.inHours < 24) {
      return '${diff.inHours}h';
    }
    return '${diff.inDays}d';
  }

  void _handleNotificationTap(BuildContext context) {
    String message = '';
    switch (notification.type) {
      case NotificationType.like:
        message = 'Navigate to post (UI only)';
        break;
      case NotificationType.comment:
        message = 'Navigate to post comments (UI only)';
        break;
      case NotificationType.follow:
        message = 'Navigate to ${notification.user.username}\'s profile (UI only)';
        break;
      case NotificationType.follow_request:
        message = 'Navigate to ${notification.user.username}\'s profile (UI only)';
        break;
      case NotificationType.mention:
        message = 'Navigate to mentioned comment (UI only)';
        break;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 1),
      ),
    );
  }
}

// Follow Button Widget
class _FollowButton extends StatelessWidget {
  final NotificationModel notification;

  const _FollowButton({required this.notification});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: () {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Follow back (UI only)'),
            duration: Duration(seconds: 1),
          ),
        );
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: IndiagramTheme.saffron,
        foregroundColor: IndiagramTheme.neutralBlack,
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 8,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
      ),
      child: const Text(
        'Follow',
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

// Follow Request Buttons Widget
class _FollowRequestButtons extends ConsumerWidget {
  final NotificationModel notification;
  final Function? onRefresh;

  const _FollowRequestButtons({
    required this.notification,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Accept Button
        IconButton(
          icon: const Icon(Icons.check, color: Colors.green),
          iconSize: 20,
          onPressed: () async {
            try {
              final followService = FollowServiceV2();
              await followService.approveFollowRequest(notification.user.id);

              if (onRefresh != null) {
                await onRefresh!();
              }

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Follow request approved'),
                    duration: Duration(seconds: 1),
                  ),
                );
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error: $e'),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            }
          },
        ),
        // Reject Button
        IconButton(
          icon: const Icon(Icons.close, color: Colors.red),
          iconSize: 20,
          onPressed: () async {
            try {
              final followService = FollowServiceV2();
              await followService.rejectFollowRequest(notification.user.id);

              if (onRefresh != null) {
                await onRefresh!();
              }

              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Follow request rejected'),
                    duration: Duration(seconds: 1),
                  ),
                );
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error: $e'),
                    duration: const Duration(seconds: 2),
                  ),
                );
              }
            }
          },
        ),
      ],
    );
  }
}
