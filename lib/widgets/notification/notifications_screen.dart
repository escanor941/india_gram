import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/notification_model.dart';
import '../../services/notification_service.dart';
import 'notification_item.dart';
import 'notifications_realtime_listener.dart';
import '../../core/theme/indiagram_theme.dart';

/// 🔔 NOTIFICATIONS SCREEN WITH REALTIME UPDATES
/// 
/// Features:
/// - Load initial notifications
/// - Listen to realtime inserts (no refetch)
/// - Update badge count instantly
/// - Mark as read when viewing
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final supabase = Supabase.instance.client;
  final notificationService = NotificationService();
  
  List<NotificationModel> notifications = [];
  bool isLoading = true;
  int unreadCount = 0;
  
  late String currentUserId;

  @override
  void initState() {
    super.initState();
    currentUserId = supabase.auth.currentUser?.id ?? '';
    _loadInitial();
  }

  /// Load initial notifications from database
  Future<void> _loadInitial() async {
    try {
      final loaded = await notificationService.fetchNotifications();
      
      if (mounted) {
        setState(() {
          notifications = loaded;
          unreadCount = notifications.where((n) => !n.isRead).length;
          isLoading = false;
        });
      }
      
      debugPrint('✅ Loaded ${notifications.length} notifications');
    } catch (e) {
      debugPrint('❌ Error loading notifications: $e');
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  /// Handle new realtime notification
  void _onNewNotification(NotificationModel newNotification) {
    setState(() {
      // 📌 Add to top of list
      notifications.insert(0, newNotification);
      
      // 🔔 Update badge count
      if (!newNotification.isRead) {
        unreadCount++;
      }
    });
    
    debugPrint('📬 Notification appended to list, unread: $unreadCount');
  }

  /// Mark all notifications as read
  Future<void> _markAllAsRead() async {
    try {
      final success = await notificationService.markAllAsRead();
      if (!success) {
        return;
      }
      
      if (mounted) {
        setState(() {
          notifications = notifications
              .map((notification) => notification.copyWith(isRead: true))
              .toList();
          unreadCount = 0;
        });
      }
      
      debugPrint('✅ All notifications marked as read');
    } catch (e) {
      debugPrint('❌ Error marking as read: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        elevation: 0,
        actions: [
          if (unreadCount > 0)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: GestureDetector(
                  onTap: _markAllAsRead,
                  child: Text(
                    'Mark all as read',
                    style: TextStyle(
                      color: Theme.of(context).primaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Stack(
        children: [
          // 📌 Main content
          isLoading
              ? _buildLoader()
              : notifications.isEmpty
                  ? _buildEmptyState()
                  : _buildNotificationsList(),
          
          // 🔔 Realtime listener (invisible widget)
          NotificationsRealtimeListener(
            userId: currentUserId,
            onNewNotification: _onNewNotification,
          ),
        ],
      ),
    );
  }

  /// Loading state with skeleton loaders
  Widget _buildLoader() {
    return ListView.builder(
      itemCount: 5,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Avatar skeleton
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  color: IndiagramTheme.surface,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              // Text skeleton
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 12,
                      width: 150,
                      color: IndiagramTheme.surface,
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 10,
                      color: IndiagramTheme.surface,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Empty state
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.notifications_none,
            size: 64,
            color: IndiagramTheme.textSoft,
          ),
          const SizedBox(height: 16),
          Text(
            'No notifications yet',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: IndiagramTheme.textSoft,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'We\'ll let you know when something happens',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: IndiagramTheme.textSoft,
            ),
          ),
        ],
      ),
    );
  }

  /// Notifications list with badge
  Widget _buildNotificationsList() {
    return Column(
      children: [
        // Badge indicator for unread
        if (unreadCount > 0)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            color: Colors.blue.withOpacity(0.1),
            child: Text(
              '$unreadCount new notification${unreadCount > 1 ? 's' : ''}',
              style: TextStyle(
                color: Colors.blue[700],
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        
        // Notifications list
        Expanded(
          child: ListView.builder(
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final notification = notifications[index];
              
              return NotificationItem(
                notification: notification,
                onMarkAsRead: () async {
                  // Mark as read
                  if (!notification.isRead) {
                    try {
                      await supabase
                          .from('notifications')
                          .update({'is_read': true})
                          .eq('id', notification.id);
                      
                      setState(() {
                        notifications[index] = 
                            notification.copyWith(isRead: true);
                        unreadCount--;
                      });
                    } catch (e) {
                      debugPrint('❌ Error marking as read: $e');
                    }
                  }
                  
                  // Navigate to relevant screen
                  if (notification.postId != null) {
                    // Navigator.push(...) to post detail screen
                  }
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
