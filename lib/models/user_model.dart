class UserModel {
  final String id;
  final String username;
  final String displayName;
  final String profileImageUrl;
  final String bio;
  final int followersCount;
  final int followingCount;
  final bool isVerified;
  final bool isFollowing;
  final bool isPrivate;

  UserModel({
    required this.id,
    required this.username,
    required this.displayName,
    required this.profileImageUrl,
    this.bio = '',
    this.followersCount = 0,
    this.followingCount = 0,
    this.isVerified = false,
    this.isFollowing = false,
    this.isPrivate = false,
  });

  /// Create UserModel from Supabase JSON
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String,
      username: json['username'] as String,
      displayName: json['full_name'] as String? ?? '',
      profileImageUrl: json['profile_photo_url'] as String? ?? '',
      bio: json['bio'] as String? ?? '',
      followersCount: json['followers_count'] as int? ?? 0,
      followingCount: json['following_count'] as int? ?? 0,
      isVerified: json['is_verified'] as bool? ?? false,
      isFollowing: json['is_following'] as bool? ?? false,
      isPrivate: json['is_private'] as bool? ?? false,
    );
  }

  /// Convert UserModel to Supabase JSON
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'full_name': displayName,
      'profile_photo_url': profileImageUrl,
      'bio': bio,
      'followers_count': followersCount,
      'following_count': followingCount,
      'is_verified': isVerified,
    };
  }

  UserModel copyWith({
    String? id,
    String? username,
    String? displayName,
    String? profileImageUrl,
    String? bio,
    int? followersCount,
    int? followingCount,
    bool? isVerified,
    bool? isFollowing,
    bool? isPrivate,
  }) {
    return UserModel(
      id: id ?? this.id,
      username: username ?? this.username,
      displayName: displayName ?? this.displayName,
      profileImageUrl: profileImageUrl ?? this.profileImageUrl,
      bio: bio ?? this.bio,
      followersCount: followersCount ?? this.followersCount,
      followingCount: followingCount ?? this.followingCount,
      isVerified: isVerified ?? this.isVerified,
      isFollowing: isFollowing ?? this.isFollowing,
      isPrivate: isPrivate ?? this.isPrivate,
    );
  }
}
