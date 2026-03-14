import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';

// Notification service provider
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

// Notifications provider
final notificationsProvider = StateNotifierProvider<NotificationsNotifier, AsyncValue<List<NotificationModel>>>((ref) {
  final notificationService = ref.watch(notificationServiceProvider);
  return NotificationsNotifier(notificationService);
});

// Unread count provider
final unreadNotificationsCountProvider = StateNotifierProvider<UnreadCountNotifier, int>((ref) {
  final notificationService = ref.watch(notificationServiceProvider);
  return UnreadCountNotifier(notificationService);
});

class NotificationsNotifier extends StateNotifier<AsyncValue<List<NotificationModel>>> {
  final NotificationService _notificationService;

  NotificationsNotifier(this._notificationService) : super(const AsyncValue.loading()) {
    fetchNotifications();
  }

  Future<void> fetchNotifications() async {
    state = const AsyncValue.loading();
    try {
      final notifications = await _notificationService.fetchNotifications();
      state = AsyncValue.data(notifications);
    } catch (e, stackTrace) {
      state = AsyncValue.error(e, stackTrace);
    }
  }

  Future<void> markAsRead(String notificationId) async {
    try {
      final success = await _notificationService.markAsRead(notificationId);
      if (success) {
        // Update local state
        state = state.maybeWhen(
          data: (notifications) {
            return AsyncValue.data(
              notifications.map((notification) {
                if (notification.id == notificationId) {
                  return notification.copyWith(isRead: true);
                }
                return notification;
              }).toList(),
            );
          },
          orElse: () => state,
        );
      }
    } catch (e) {
      // Handle error - could show snackbar or retry
      print('Failed to mark notification as read: $e');
    }
  }

  Future<void> markAllAsRead() async {
    try {
      final success = await _notificationService.markAllAsRead();
      if (success) {
        // Update local state
        state = state.maybeWhen(
          data: (notifications) {
            return AsyncValue.data(
              notifications.map((notification) => notification.copyWith(isRead: true)).toList(),
            );
          },
          orElse: () => state,
        );
      }
    } catch (e) {
      print('Failed to mark all notifications as read: $e');
    }
  }

  int get unreadCount {
    return state.maybeWhen(
      data: (notifications) => notifications.where((n) => !n.isRead).length,
      orElse: () => 0,
    );
  }
}

class UnreadCountNotifier extends StateNotifier<int> {
  final NotificationService _notificationService;

  UnreadCountNotifier(this._notificationService) : super(0) {
    fetchUnreadCount();
  }

  Future<void> fetchUnreadCount() async {
    try {
      final count = await _notificationService.fetchUnreadCount();
      state = count;
    } catch (e) {
      print('Failed to fetch unread count: $e');
      state = 0;
    }
  }

  void refresh() {
    fetchUnreadCount();
  }
}
