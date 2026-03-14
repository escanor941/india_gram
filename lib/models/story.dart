/// 📖 Story Model - Represents a user's story
class Story {
  final String id;
  final String userId;
  final String mediaUrl;
  final String mediaType; // 'image' or 'video'
  final String? username;
  final String? avatarUrl;
  final DateTime createdAt;
  final DateTime expiresAt;
  final List<String> seenBy; // List of user IDs who have seen this story

  Story({
    required this.id,
    required this.userId,
    required this.mediaUrl,
    required this.mediaType,
    required this.createdAt,
    required this.expiresAt,
    this.username,
    this.avatarUrl,
    this.seenBy = const [],
  });

  /// Parse from Supabase JSON
  factory Story.fromMap(Map<String, dynamic> map) {
    return Story(
      id: map['id'] as String,
      userId: map['user_id'] as String,
      mediaUrl: map['media_url'] as String,
      mediaType: map['media_type'] as String? ?? 'image',
      createdAt: DateTime.parse(map['created_at'] as String),
      expiresAt: DateTime.parse(map['expires_at'] as String),
      username: map['username'] as String?,
      avatarUrl: (map['profile_photo_url'] as String?) ?? (map['avatar_url'] as String?),
      seenBy: (map['seen_by'] as List<dynamic>?)?.cast<String>() ?? [],
    );
  }

  /// Convert to JSON for storage
  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'media_url': mediaUrl,
        'media_type': mediaType,
        'created_at': createdAt.toIso8601String(),
        'expires_at': expiresAt.toIso8601String(),
        'username': username,
        'avatar_url': avatarUrl,
        'seen_by': seenBy,
      };

  /// Check if story is expired
  bool get isExpired => DateTime.now().isAfter(expiresAt);
}
