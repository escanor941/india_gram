import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/notification_provider.dart';
import '../../utils/constants.dart';
import '../../core/theme/indiagram_theme.dart';
import '../../widgets/notification/notification_item.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    // Refresh unread count when screen opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(unreadNotificationsCountProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final notificationsAsync = ref.watch(notificationsProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);

    return Scaffold(
      backgroundColor: IndiagramTheme.background,
      appBar: AppBar(
        backgroundColor: IndiagramTheme.purple,
        title: const Text('Notifications'),
        actions: [
          if (unreadCount > 0)
            TextButton(
              onPressed: () async {
                await ref.read(notificationsProvider.notifier).markAllAsRead();
                // Refresh unread count after marking all as read
                ref.read(unreadNotificationsCountProvider.notifier).refresh();
              },
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: notificationsAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(
            color: AppConstants.primaryColor,
          ),
        ),
        error: (error, stackTrace) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                size: 80,
                color: AppConstants.textSecondaryColor,
              ),
              const SizedBox(height: 16),
              const Text(
                'Failed to load notifications',
                style: TextStyle(
                  color: AppConstants.textSecondaryColor,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  ref.read(notificationsProvider.notifier).fetchNotifications();
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (notifications) {
          if (notifications.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.notifications_none,
                    size: 80,
                    color: AppConstants.textSecondaryColor,
                  ),
                  SizedBox(height: 16),
                  Text(
                    AppStrings.noNotifications,
                    style: TextStyle(
                      color: AppConstants.textSecondaryColor,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              await ref.read(notificationsProvider.notifier).fetchNotifications();
              ref.read(unreadNotificationsCountProvider.notifier).refresh();
            },
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(
                vertical: AppConstants.paddingMedium,
              ),
              itemCount: notifications.length,
              itemBuilder: (context, index) {
                return NotificationItem(
                  notification: notifications[index],
                  onMarkAsRead: () {
                    ref.read(notificationsProvider.notifier).markAsRead(notifications[index].id);
                    // Refresh unread count after marking as read
                    ref.read(unreadNotificationsCountProvider.notifier).refresh();
                  },
                  onRefresh: () async {
                    await ref.read(notificationsProvider.notifier).fetchNotifications();
                    ref.read(unreadNotificationsCountProvider.notifier).refresh();
                  },
                );
              },
            ),
          );
        },
      ),
    );
  }
}
