class FollowRequest {
  final String id;
  final String followerId;
  final String followerUsername;
  final String? followerFullName;
  final String? followerAvatarUrl;
  final String status;
  final DateTime createdAt;

  FollowRequest({
    required this.id,
    required this.followerId,
    required this.followerUsername,
    this.followerFullName,
    this.followerAvatarUrl,
    required this.status,
    required this.createdAt,
  });

  factory FollowRequest.fromMap(Map<String, dynamic> map) {
    final profile = map['profiles'] as Map<String, dynamic>?;

    return FollowRequest(
      id: map['id'] as String,
      followerId: map['follower_id'] as String,
      followerUsername: profile?['username'] as String? ?? 'Unknown',
      followerFullName: profile?['full_name'] as String?,
      followerAvatarUrl: profile?['profile_photo_url'] as String?,
      status: map['status'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
