import 'package:flutter/material.dart';

/// Simple cache notifier for real-time profile refresh
/// This notifies all listeners when the profile is updated
/// so they can refetch the latest data without logging out
class ProfileCache extends ChangeNotifier {
  static final instance = ProfileCache._();
  
  ProfileCache._();

  /// Call this after updating profile data in Supabase
  /// This will trigger all AnimatedBuilder listeners to rebuild
  void refresh() {
    notifyListeners();
  }
}
