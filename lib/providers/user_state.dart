import 'package:flutter/material.dart';

/// Global User State - Single source of truth for current user's profile data
/// 
/// This provider manages:
/// - Avatar URL (profile picture)
/// - Username
/// - Display name
/// - Bio
/// - Following/follower counts
/// 
/// Used by:
/// - Bottom Navigation (shows avatar)
/// - Profile Screen
/// - Any widget that needs current user info
class UserState extends ChangeNotifier {
  String? _avatarUrl;
  String? _username;
  String? _displayName;
  String? _bio;
  int _followersCount = 0;
  int _followingCount = 0;

  // ✅ Getters
  String? get avatarUrl => _avatarUrl;
  String? get username => _username;
  String? get displayName => _displayName;
  String? get bio => _bio;
  int get followersCount => _followersCount;
  int get followingCount => _followingCount;

  /// 🔥 Set avatar URL and notify all listeners (bottom nav, profile, etc)
  void setAvatar(String? url) {
    if (_avatarUrl != url) {
      _avatarUrl = url;
      notifyListeners();
      debugPrint('✅ Avatar updated: $url');
    }
  }

  /// Update username
  void setUsername(String? username) {
    if (_username != username) {
      _username = username;
      notifyListeners();
    }
  }

  /// Update display name
  void setDisplayName(String? displayName) {
    if (_displayName != displayName) {
      _displayName = displayName;
      notifyListeners();
    }
  }

  /// Update bio
  void setBio(String? bio) {
    if (_bio != bio) {
      _bio = bio;
      notifyListeners();
    }
  }

  /// Update follower count
  void setFollowersCount(int count) {
    if (_followersCount != count) {
      _followersCount = count;
      notifyListeners();
    }
  }

  /// Update following count
  void setFollowingCount(int count) {
    if (_followingCount != count) {
      _followingCount = count;
      notifyListeners();
    }
  }

  /// Update entire profile at once (from login or profile fetch)
  void updateProfile({
    String? avatarUrl,
    String? username,
    String? displayName,
    String? bio,
    int? followersCount,
    int? followingCount,
  }) {
    bool changed = false;

    if (avatarUrl != null && _avatarUrl != avatarUrl) {
      _avatarUrl = avatarUrl;
      changed = true;
    }
    if (username != null && _username != username) {
      _username = username;
      changed = true;
    }
    if (displayName != null && _displayName != displayName) {
      _displayName = displayName;
      changed = true;
    }
    if (bio != null && _bio != bio) {
      _bio = bio;
      changed = true;
    }
    if (followersCount != null && _followersCount != followersCount) {
      _followersCount = followersCount;
      changed = true;
    }
    if (followingCount != null && _followingCount != followingCount) {
      _followingCount = followingCount;
      changed = true;
    }

    if (changed) {
      notifyListeners();
      debugPrint('✅ Profile updated');
    }
  }

  /// Clear all data (for logout)
  void clear() {
    _avatarUrl = null;
    _username = null;
    _displayName = null;
    _bio = null;
    _followersCount = 0;
    _followingCount = 0;
    notifyListeners();
    debugPrint('✅ User state cleared');
  }
}
