
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';
import '../models/user_model.dart';

/// Profile service for managing user profiles
/// 
/// Handles:
/// - Fetching user profiles
/// - Updating profiles
/// - Following/unfollowing users
/// - Profile photo uploads
class ProfileService {
  final SupabaseClient _supabase = SupabaseConfig.client;

  /// Get user profile by ID
  /// 
  /// Fetches a user's profile information
  /// Uses maybeSingle() to avoid RLS hiccup errors
  Future<UserModel?> getProfile(String userId) async {
    try {
      print('🔍 ProfileService.getProfile() - START');
      print('   userId = $userId');
      
      final response = await _supabase
          .from('profiles')
          .select('id, username, full_name, profile_photo_url, bio, followers_count, following_count, is_verified, is_private')
          .eq('id', userId)
          .maybeSingle();

      print('   Response: $response');

      // Handle null response (RLS issue or profile not found)
      if (response == null) {
        print('❌ ProfileService.getProfile() - RESPONSE IS NULL (profile not found or RLS blocked it)');
        return null;
      }

      print("✅ ProfileService.getProfile() - SUCCESS: got ${response['username']}");

      // Check if current user follows this profile
      final currentUserId = SupabaseConfig.currentUserId;
      bool isFollowing = false;
      
      if (currentUserId != null && currentUserId != userId) {
        // ✅ Get current user's profiles.id (NOT auth.uid)
        final profileId = await SupabaseConfig.getCurrentUserProfileId();
        if (profileId != null) {
          final followCheck = await _supabase
              .from('followers')
              .select('status')
              .eq('follower_id', profileId)
              .eq('following_id', userId)
              .maybeSingle();

          isFollowing = followCheck != null && followCheck['status'] == 'approved';
        }
      }

      return UserModel.fromJson({
        ...response,
        'is_following': isFollowing,
      });
    } catch (e) {
      print('❌ ProfileService.getProfile() - EXCEPTION: $e');
      print('   Stack trace: ${StackTrace.current}');
      throw Exception('Failed to fetch profile: $e');
    }
  }

  /// Get current user's profile
  /// 
  /// Fetches the authenticated user's profile
  Future<UserModel?> getCurrentUserProfile() async {
    try {
      final userId = SupabaseConfig.currentUserId;
      if (userId == null) {
        return null;
      }

      return await getProfile(userId);
    } catch (e) {
      throw Exception('Failed to fetch current user profile: $e');
    }
  }

  /// Ensure profile exists for current user
  /// 
  /// If profile row doesn't exist, creates a minimal profile with:
  /// - username: 'user_<first 6 chars of userId>'
  /// - full_name: empty string
  /// - bio: empty string
  /// - profile_photo_url: null
  /// 
  /// Returns the existing or newly created profile.
  Future<void> ensureProfileExists() async {
    try {
      final userId = SupabaseConfig.currentUserId;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Check if profile already exists
      final existing = await _supabase
          .from('profiles')
          .select('id')
          .eq('id', userId)
          .maybeSingle();

      if (existing != null) {
        // Profile already exists, nothing to do
        return;
      }

      // Profile doesn't exist, create a basic one with specified defaults
      final defaultUsername = 'user_${userId.substring(0, 6)}';

      await _supabase
          .from('profiles')
          .insert({
            'id': userId,
            'username': defaultUsername,
            'full_name': '',
            'bio': '',
            'profile_photo_url': null,
          });
    } catch (e) {
      throw Exception('Failed to ensure profile exists: $e');
    }
  }

  /// Check if the current user's profile is complete (has a non-empty username)
  Future<bool> isProfileComplete() async {
    final userId = SupabaseConfig.currentUserId;
    if (userId == null) return false;

    final response = await _supabase
        .from('profiles')
        .select('username')
        .eq('id', userId)
        .maybeSingle();

    if (response == null) return false;
    final username = (response['username'] as String?)?.trim();
    return username != null && username.isNotEmpty;
  }

  /// Check if a username is available (case-sensitive equality)
  Future<bool> isUsernameAvailable(String username) async {
    final normalized = username.trim();
    if (normalized.isEmpty) return false;

    final response = await _supabase
        .from('profiles')
        .select('id')
        .eq('username', normalized)
        .limit(1);

    return (response as List).isEmpty;
  }

  /// Set or update the current user's username (upsert)
  Future<void> setUsername(String username) async {
    final userId = SupabaseConfig.currentUserId;
    if (userId == null) {
      throw Exception('User not authenticated');
    }

    final normalized = username.trim();
    if (normalized.isEmpty) {
      throw Exception('Username cannot be empty');
    }

    await _supabase.from('profiles').upsert({
      'id': userId,
      'username': normalized,
    });
  }

  /// Returns true if the current user follows at least one other user.
  Future<bool> hasFollowing() async {
    final userId = SupabaseConfig.currentUserId;
    if (userId == null) return false;

    final response = await _supabase
      .from('followers')
      .select('id')
      .eq('follower_id', userId)
      .limit(1)
      .maybeSingle();

    return response != null;
  }

  /// Update user profile
  /// 
  /// Updates profile information for the current user
  Future<UserModel> updateProfile({
    String? username,
    String? fullName,
    String? bio,
    String? language,
  }) async {
    try {
      final userId = SupabaseConfig.currentUserId;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final updates = <String, dynamic>{};
      if (username != null) updates['username'] = username;
      if (fullName != null) updates['full_name'] = fullName;
      if (bio != null) updates['bio'] = bio;
      if (language != null) updates['language'] = language;

      final response = await _supabase
          .from('profiles')
          .update(updates)
          .eq('id', userId)
          .select()
          .single();

      return UserModel.fromJson(response);
    } catch (e) {
      throw Exception('Failed to update profile: $e');
    }
  }

  /// Upload profile photo
  /// 
  /// Uploads a new profile photo and updates the profile
  Future<String> uploadProfilePhoto(File photoFile) async {
    try {
      final userId = SupabaseConfig.currentUserId;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Delete old profile photo if exists
      final profile = await getProfile(userId);
      if (profile?.profileImageUrl != null && profile!.profileImageUrl.isNotEmpty) {
        try {
          final oldFileName = profile.profileImageUrl.split('/').last;
          await _supabase.storage
              .from('profile-photos')
              .remove(['$userId/$oldFileName']);
        } catch (e) {
          print('Failed to delete old profile photo: $e');
        }
      }

      // Upload new photo
      final fileName = '$userId/${DateTime.now().millisecondsSinceEpoch}_${photoFile.path.split('/').last}';
      
      await _supabase.storage.from('profile-photos').upload(
        fileName,
        photoFile,
        fileOptions: const FileOptions(upsert: true),
      );

      final photoUrl = _supabase.storage
          .from('profile-photos')
          .getPublicUrl(fileName);

      // Update profile with new photo URL
      await _supabase
          .from('profiles')
          .update({'profile_photo_url': photoUrl})
          .eq('id', userId);

      return photoUrl;
    } catch (e) {
      throw Exception('Failed to upload profile photo: $e');
    }
  }

  /// Follow a user
  /// 
  /// Creates a follow relationship (triggers counter updates via database trigger)
  /// ✅ CRITICAL: Uses profiles.id (NOT auth.uid)
  Future<void> followUser(String userId) async {
    try {
      final currentUserId = SupabaseConfig.currentUserId;
      if (currentUserId == null) {
        throw Exception('User not authenticated');
      }

      if (currentUserId == userId) {
        throw Exception('Cannot follow yourself');
      }

      // ✅ Get current user's profiles.id (NOT auth.uid)
      final profileId = await SupabaseConfig.getCurrentUserProfileId();
      if (profileId == null) {
        throw Exception('Profile not found');
      }

      // Fetch target privacy and insert correct status
      final target = await _supabase
          .from('profiles')
          .select('is_private')
          .eq('id', userId)
          .maybeSingle();

      final bool isPrivate = target?['is_private'] == true;
      final status = isPrivate ? 'pending' : 'approved';

      await _supabase.from('followers').insert({
        'follower_id': profileId,
        'following_id': userId,
        'status': status,
      });
    } catch (e) {
      throw Exception('Failed to follow user: $e');
    }
  }

  /// Unfollow a user
  /// 
  /// Removes follow relationship (triggers counter updates via database trigger)
  /// ✅ CRITICAL: Uses profiles.id (NOT auth.uid)
  Future<void> unfollowUser(String userId) async {
    try {
      final currentUserId = SupabaseConfig.currentUserId;
      if (currentUserId == null) {
        throw Exception('User not authenticated');
      }

      // ✅ Get current user's profiles.id (NOT auth.uid)
      final profileId = await SupabaseConfig.getCurrentUserProfileId();
      if (profileId == null) {
        throw Exception('Profile not found');
      }

      await _supabase
          .from('followers')
          .delete()
          .eq('follower_id', profileId)
          .eq('following_id', userId);
    } catch (e) {
      throw Exception('Failed to unfollow user: $e');
    }
  }

  /// Get followers list
  /// 
  /// Fetches list of users following the specified user
  Future<List<UserModel>> getFollowers({
    required String userId,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      debugPrint('📍 Fetching followers for userId: $userId');
      
      final response = await _supabase
          .from('followers')
          .select('follower:profiles!followers_follower_id_fkey(id, username, full_name, profile_photo_url, bio, followers_count, following_count)')
          .eq('following_id', userId)
          .eq('status', 'approved')
          .range(offset, offset + limit - 1);

      debugPrint('✅ Got followers response: $response');
      
      final List<UserModel> followers = [];
      for (final item in response) {
        final profileData = item['follower'];
        if (profileData != null) {
          followers.add(UserModel.fromJson(profileData));
        }
      }

      debugPrint('✅ Converted to UserModel: ${followers.length} followers');
      return followers;
    } catch (e) {
      debugPrint('❌ Error fetching followers: $e');
      throw Exception('Failed to fetch followers: $e');
    }
  }

  /// Get following list
  /// 
  /// Fetches list of users that the specified user is following
  Future<List<UserModel>> getFollowing({
    required String userId,
    int limit = 50,
    int offset = 0,
  }) async {
    try {
      debugPrint('📍 Fetching following for userId: $userId');
      
      final response = await _supabase
          .from('followers')
          .select('following:profiles!followers_following_id_fkey(id, username, full_name, profile_photo_url, bio, followers_count, following_count)')
          .eq('follower_id', userId)
          .eq('status', 'approved')
          .range(offset, offset + limit - 1);

      debugPrint('✅ Got following response: $response');
      
      final List<UserModel> following = [];
      for (final item in response) {
        final profileData = item['following'];
        if (profileData != null) {
          following.add(UserModel.fromJson(profileData));
        }
      }

      debugPrint('✅ Converted to UserModel: ${following.length} following');
      return following;
    } catch (e) {
      debugPrint('❌ Error fetching following: $e');
      throw Exception('Failed to fetch following: $e');
    }
  }

  /// Search users by username
  /// 
  /// Searches for users matching the query
  Future<List<UserModel>> searchUsers({
    required String query,
    int limit = 20,
  }) async {
    try {
      final response = await _supabase
          .from('profiles')
          .select()
          .ilike('username', '%$query%')
          .limit(limit);

      return response.map<UserModel>((json) => UserModel.fromJson(json)).toList();
    } catch (e) {
      throw Exception('Failed to search users: $e');
    }
  }

  /// Check if current user follows another user
  /// 
  /// Returns true if the current user follows the specified user
  /// ✅ CRITICAL: Uses profiles.id (NOT auth.uid)
  Future<bool> isFollowing(String userId) async {
    try {
      final currentUserId = SupabaseConfig.currentUserId;
      if (currentUserId == null) {
        return false;
      }

      // ✅ Get current user's profiles.id (NOT auth.uid)
      final profileId = await SupabaseConfig.getCurrentUserProfileId();
      if (profileId == null) {
        return false;
      }

      final response = await _supabase
          .from('followers')
          .select('status')
          .eq('follower_id', profileId)
          .eq('following_id', userId)
          .maybeSingle();

      return response != null && response['status'] == 'approved';
    } catch (e) {
      return false;
    }
  }
}
