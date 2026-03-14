/// 📦 SIMPLE, NULL-SAFE POST MODEL
class Post {
  final String id;
  final String userId;
  final String mediaUrl;
  final String caption;
  final String postType;
  final DateTime createdAt;

  // Joined profile fields (null-safe with defaults)
  final String username;
  final String avatarUrl;

  // Optional metadata
  final int likesCount;
  final int commentsCount;
  final int viewsCount;
  final bool isOptimistic;

  Post({
    required this.id,
    required this.userId,
    required this.mediaUrl,
    required this.caption,
    required this.postType,
    required this.createdAt,
    required this.username,
    required this.avatarUrl,
    this.likesCount = 0,
    this.commentsCount = 0,
    this.viewsCount = 0,
    this.isOptimistic = false,
  });

  /// ✅ SAFE PARSING - Handles all NULL cases
  factory Post.fromJson(Map<String, dynamic> json) {
    final profile = json['profiles'] as Map<String, dynamic>?;

    return Post(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      mediaUrl: json['media_url'] as String,
      caption: json['caption'] ?? '',
      postType: json['post_type'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      username: profile?['username'] as String? ?? 'Unknown',
      avatarUrl: profile?['avatar_url'] as String? ?? '',
      likesCount: json['likes_count'] as int? ?? 0,
      commentsCount: json['comments_count'] as int? ?? 0,
      viewsCount: json['views_count'] as int? ?? 0,
      isOptimistic: json['isOptimistic'] as bool? ?? false,
    );
  }

  /// Convert to JSON for storage
  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'media_url': mediaUrl,
    'caption': caption,
    'post_type': postType,
    'created_at': createdAt.toIso8601String(),
    'username': username,
    'avatar_url': avatarUrl,
    'likes_count': likesCount,
    'comments_count': commentsCount,
    'views_count': viewsCount,
    'isOptimistic': isOptimistic,
  };
}
