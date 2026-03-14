import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/profile_model.dart';

/// Represents the state of profile loading
class ProfileState {
  final Profile? profile;
  final bool loading;
  final String? error;

  const ProfileState({
    this.profile,
    this.loading = false,
    this.error,
  });

  ProfileState copyWith({
    Profile? profile,
    bool? loading,
    String? error,
  }) {
    return ProfileState(
      profile: profile ?? this.profile,
      loading: loading ?? this.loading,
      error: error ?? this.error,
    );
  }
}

/// Profile Notifier - manages current user's profile state
class ProfileNotifier extends StateNotifier<ProfileState> {
  ProfileNotifier() : super(const ProfileState(loading: false));

  /// Load the current user's profile from Supabase
  Future<void> loadProfile() async {
    final supabase = Supabase.instance.client;
    final user = supabase.auth.currentUser;

    if (user == null) {
      state = const ProfileState(error: 'No authenticated user');
      return;
    }

    state = state.copyWith(loading: true, error: null);

    try {
      final data = await supabase
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (data == null) {
        state = const ProfileState(
          loading: false,
          error: 'Profile not found',
        );
        return;
      }

      final profile = Profile.fromMap(data);
      state = ProfileState(profile: profile, loading: false);
    } catch (e) {
      state = ProfileState(
        loading: false,
        error: 'Failed to load profile: $e',
      );
    }
  }

  /// Update the current profile
  Future<void> updateProfile(Profile updatedProfile) async {
    final supabase = Supabase.instance.client;

    try {
      await supabase.from('profiles').update(updatedProfile.toMap()).eq(
            'id',
            updatedProfile.id,
          );

      state = state.copyWith(profile: updatedProfile);
    } catch (e) {
      state = state.copyWith(error: 'Failed to update profile: $e');
    }
  }

  /// Clear profile when user logs out
  void clear() {
    state = const ProfileState(loading: false);
  }

  /// Refresh profile from server
  Future<void> refresh() async {
    await loadProfile();
  }
}

/// The profile provider
/// 
/// Usage:
/// - Watch: `context.watch<ProfileProvider>().profile`
/// - Update: `ref.read(profileProvider.notifier).loadProfile()`
final profileProvider =
    StateNotifierProvider<ProfileNotifier, ProfileState>((ref) {
  return ProfileNotifier();
});
