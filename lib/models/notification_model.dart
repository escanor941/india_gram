import 'user_model.dart';

enum NotificationType { like, comment, follow, follow_request, mention }

class NotificationModel {
  final String id;
  final UserModel user;
  final NotificationType type;
  final String? postId;
  final String? postThumbnail;
  final String? commentText;
  final DateTime createdAt;
  final bool isRead;

  NotificationModel({
    required this.id,
    required this.user,
    required this.type,
    this.postId,
    this.postThumbnail,
    this.commentText,
    required this.createdAt,
    this.isRead = false,
  });

  String get message {
    switch (type) {
      case NotificationType.like:
        return 'liked your post';
      case NotificationType.comment:
        return 'commented: ${commentText ?? ''}';
      case NotificationType.follow:
        return 'started following you';
      case NotificationType.follow_request:
        return 'sent you a follow request';
      case NotificationType.mention:
        return 'mentioned you in a comment';
    }
  }

  NotificationModel copyWith({
    String? id,
    UserModel? user,
    NotificationType? type,
    String? postId,
    String? postThumbnail,
    String? commentText,
    DateTime? createdAt,
    bool? isRead,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      user: user ?? this.user,
      type: type ?? this.type,
      postId: postId ?? this.postId,
      postThumbnail: postThumbnail ?? this.postThumbnail,
      commentText: commentText ?? this.commentText,
      createdAt: createdAt ?? this.createdAt,
      isRead: isRead ?? this.isRead,
    );
  }
}
