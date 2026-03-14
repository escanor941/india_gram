/// Profile model for the currently logged-in user
/// 
/// This is the single source of truth for the current user's profile data
class Profile {
  final String id;
  final String username;
  final String? fullName;
  final String? bio;
  final String? avatarUrl;
  final int followersCount;
  final int followingCount;
  final bool onboardingCompleted;
  final bool isPrivate;

  Profile({
    required this.id,
    required this.username,
    this.fullName,
    this.bio,
    this.avatarUrl,
    this.followersCount = 0,
    this.followingCount = 0,
    this.onboardingCompleted = false,
    this.isPrivate = false,
  });

  /// Create Profile from Supabase JSON
  factory Profile.fromMap(Map<String, dynamic> map) {
    return Profile(
      id: map['id'] as String,
      username: map['username'] as String,
      fullName: map['full_name'] as String?,
      bio: map['bio'] as String?,
      avatarUrl: map['profile_photo_url'] as String?,
      followersCount: map['followers_count'] as int? ?? 0,
      followingCount: map['following_count'] as int? ?? 0,
      onboardingCompleted: map['onboarding_completed'] as bool? ?? false,
      isPrivate: map['is_private'] as bool? ?? false,
    );
  }

  /// Convert to JSON for Supabase
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'full_name': fullName,
      'bio': bio,
      'profile_photo_url': avatarUrl,
      'followers_count': followersCount,
      'following_count': followingCount,
      'onboarding_completed': onboardingCompleted,
      'is_private': isPrivate,
    };
  }

  Profile copyWith({
    String? id,
    String? username,
    String? fullName,
    String? bio,
    String? avatarUrl,
    int? followersCount,
    int? followingCount,
    bool? onboardingCompleted,
    bool? isPrivate,
  }) {
    return Profile(
      id: id ?? this.id,
      username: username ?? this.username,
      fullName: fullName ?? this.fullName,
      bio: bio ?? this.bio,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      followersCount: followersCount ?? this.followersCount,
      followingCount: followingCount ?? this.followingCount,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      isPrivate: isPrivate ?? this.isPrivate,
    );
  }

  @override
  String toString() =>
      'Profile(id: $id, username: $username, fullName: $fullName, bio: $bio)';
}
