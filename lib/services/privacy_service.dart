import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/supabase_config.dart';

class PrivacyService {
  final SupabaseClient _client = SupabaseConfig.client;

  /// Check if current user can view a profile
  /// Returns true if:
  /// - User is the owner
  /// - Profile is public
  /// - User has approved follower status
  Future<bool> canViewProfile(String profileUserId) async {
    try {
      final myId = _client.auth.currentUser?.id;
      if (myId == null) return false;

      // Owner can always view their own profile
      if (myId == profileUserId) return true;

      // Check if profile is private
      final profileResponse = await _client
          .from('profiles')
          .select('is_private')
          .eq('id', profileUserId)
          .maybeSingle();

      // Handle null response (RLS hiccup or user not found)
      if (profileResponse == null) {
        return false;
      }

      final isPrivate = profileResponse['is_private'] as bool;

      // Public profiles are always viewable
      if (!isPrivate) return true;

      // For private profiles, check if user has approved follower status
      final followResponse = await _client
          .from('followers')
          .select()
          .eq('following_id', profileUserId)
          .eq('follower_id', myId)
          .eq('status', 'approved');

      final canView = followResponse.isNotEmpty;
      
      // 🔍 DEBUG
      print('🔍 PRIVACY SERVICE DEBUG:');
      print('   My ID: $myId');
      print('   Profile ID: $profileUserId');
      print('   Is Private: $isPrivate');
      print('   Follow Response: ${followResponse.length} records');
      if (followResponse.isNotEmpty) {
        print("   Status: ${followResponse.first['status']}");
      } else {
        print('   ⚠️ NO FOLLOW RECORD FOUND - User cannot view private profile');
      }
      print('   RESULT - Can View: $canView');

      return canView;
    } catch (e) {
      print('Error checking profile privacy: $e');
      return false;
    }
  }

  /// Get profile visibility info (for showing UI hints)
  Future<Map<String, dynamic>> getProfileVisibility(
      String profileUserId) async {
    try {
      final myId = _client.auth.currentUser?.id;
      if (myId == null) {
        return {'canView': false, 'isPrivate': false, 'followStatus': 'none'};
      }

      if (myId == profileUserId) {
        return {'canView': true, 'isPrivate': false, 'followStatus': 'owner'};
      }

      final profileResponse = await _client
          .from('profiles')
          .select('is_private')
          .eq('id', profileUserId)
          .maybeSingle();

      // Handle null response (RLS hiccup or user not found)
      if (profileResponse == null) {
        return {'canView': false, 'isPrivate': false, 'followStatus': 'none'};
      }

      final isPrivate = profileResponse['is_private'] as bool;

      if (!isPrivate) {
        return {
          'canView': true,
          'isPrivate': false,
          'followStatus': 'public'
        };
      }

      // Check follow status
      final followResponse = await _client
          .from('followers')
          .select('status')
          .eq('following_id', profileUserId)
          .eq('follower_id', myId);

      if (followResponse.isEmpty) {
        return {
          'canView': false,
          'isPrivate': true,
          'followStatus': 'none'
        };
      }

      final status = followResponse.first['status'] as String;
      final canView = status == 'approved';

      return {
        'canView': canView,
        'isPrivate': true,
        'followStatus': status
      };
    } catch (e) {
      print('Error getting profile visibility: $e');
      return {'canView': false, 'isPrivate': false, 'followStatus': 'none'};
    }
  }
}
