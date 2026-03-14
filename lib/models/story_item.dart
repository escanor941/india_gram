/// Story item data model for frontend display
/// Can be mapped from Supabase stories table later
class StoryItem {
  final String mediaUrl;
  final String mediaType; // 'image' | 'video'
  final String username;
  final String avatarUrl;

  StoryItem({
    required this.mediaUrl,
    required this.mediaType,
    required this.username,
    required this.avatarUrl,
  });

  /// Factory constructor to create from JSON (for Supabase integration)
  factory StoryItem.fromJson(Map<String, dynamic> json) {
    return StoryItem(
      mediaUrl: json['media_url'] as String,
      mediaType: json['media_type'] as String? ?? 'image',
      username: json['username'] as String,
      avatarUrl: json['avatar_url'] as String,
    );
  }

  /// Convert to JSON (for API calls)
  Map<String, dynamic> toJson() {
    return {
      'media_url': mediaUrl,
      'media_type': mediaType,
      'username': username,
      'avatar_url': avatarUrl,
    };
  }
}
