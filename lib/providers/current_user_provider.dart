import 'package:flutter/foundation.dart';

/// Global state for current user profile
/// This is the single source of truth for the logged-in user's data
/// Any component can listen to changes in the current user's profile
class CurrentUserProvider extends ChangeNotifier {
  String? _avatarUrl;
  String? _username;
  String? _displayName;
  String? _bio;

  // Getters
  String? get avatarUrl => _avatarUrl;
  String? get username => _username;
  String? get displayName => _displayName;
  String? get bio => _bio;

  /// Update avatar and notify all listeners
  void updateAvatar(String newUrl) {
    if (_avatarUrl != newUrl) {
      _avatarUrl = newUrl;
      notifyListeners();
    }
  }

  /// Update username and notify all listeners
  void updateUsername(String newUsername) {
    if (_username != newUsername) {
      _username = newUsername;
      notifyListeners();
    }
  }

  /// Update display name and notify all listeners
  void updateDisplayName(String newName) {
    if (_displayName != newName) {
      _displayName = newName;
      notifyListeners();
    }
  }

  /// Update bio and notify all listeners
  void updateBio(String newBio) {
    if (_bio != newBio) {
      _bio = newBio;
      notifyListeners();
    }
  }

  /// Update entire user profile at once
  void updateProfile({
    String? avatarUrl,
    String? username,
    String? displayName,
    String? bio,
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

    if (changed) {
      notifyListeners();
    }
  }

  /// Reset all user data (for logout)
  void clear() {
    _avatarUrl = null;
    _username = null;
    _displayName = null;
    _bio = null;
    notifyListeners();
  }
}
