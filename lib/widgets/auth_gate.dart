import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:provider/provider.dart' as provider_pkg;
import '../screens/login_screen.dart';
import '../screens/main_screen.dart';
import '../screens/profile_setup_screen.dart';
import '../providers/profile_provider.dart';
import '../services/follow_service_v2.dart';
import '../providers/my_profile_provider.dart';
import '../providers/current_user_provider.dart';
import '../providers/user_state.dart';

/// Minimal auth gate: if there's a session show Home, otherwise show login.
/// 
/// Also handles:
/// - Ensuring profile exists after auth
/// - Loading current user profile data
/// - Loading feed data
class AuthGate extends ConsumerStatefulWidget {
  const AuthGate({super.key});

  @override
  ConsumerState<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends ConsumerState<AuthGate> {
  StreamSubscription<AuthState>? _authSub;

  @override
  void initState() {
    super.initState();
    
    _authSub = Supabase.instance.client.auth.onAuthStateChange.listen((event) {
      if (!mounted) return;
      
      // When auth state changes, rebuild to re-check profile
      setState(() {});
      
      // Clear data on logout
      if (event.session == null) {
        ref.read(profileProvider.notifier).clear();
        if (mounted) {
          provider_pkg.Provider.of<CurrentUserProvider>(context, listen: false).clear();
          provider_pkg.Provider.of<UserState>(context, listen: false).clear();
        }
      }
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = Supabase.instance.client.auth.currentSession;

    // No session → show login
    if (session == null) {
      return const LoginScreen();
    }

    // Has session → check if profile exists and is complete
    return FutureBuilder<dynamic>(
      future: Supabase.instance.client
          .from('profiles')
          .select('onboarding_completed')
          .eq('id', session.user.id)
          .maybeSingle(),
      builder: (context, snapshot) {
        // Loading
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        // Error
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(child: Text('Error: ${snapshot.error}')),
          );
        }

        // Profile doesn't exist → create it (go to onboarding)
        if (snapshot.data == null) {
          return const OnboardingScreen();
        }

        // Profile exists but onboarding not completed → force complete
        final profileData = snapshot.data as Map<String, dynamic>;
        final onboardingCompleted = profileData['onboarding_completed'] as bool? ?? false;
        
        if (!onboardingCompleted) {
          return const OnboardingScreen();
        }

        // Profile exists and onboarding complete → load data and show home
        // Delay initialization to avoid modifying providers during build
        Future.microtask(() => _initializeAppData());
        return const MainScreen();
      },
    );
  }

  /// Initialize app data (profile + feed)
  Future<void> _initializeAppData() async {
    try {
      // Load profile data
      await ref.read(profileProvider.notifier).loadProfile();

      // 🌍 Load current user profile into global UserState and CurrentUserProvider
      final profileState = ref.read(profileProvider);
      if (profileState.profile != null && mounted) {
        final profile = profileState.profile!;
        provider_pkg.Provider.of<CurrentUserProvider>(context, listen: false).updateProfile(
          avatarUrl: profile.avatarUrl,
          username: profile.username,
          displayName: profile.fullName,
          bio: profile.bio,
        );
        
        // 🔥 Also update UserState for bottom nav
        provider_pkg.Provider.of<UserState>(context, listen: false).updateProfile(
          avatarUrl: profile.avatarUrl,
          username: profile.username,
          displayName: profile.fullName,
          bio: profile.bio,
        );
      }

      // Feed data loads via realtime subscriptions, no need to manually load

      // 🌍 Load own profile stats (followers/following) into global state
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId != null && mounted) {
        try {
          final followService = FollowServiceV2();
          
          // 🧹 CLEANUP: Remove stale pending records and recalculate stats
          // This ensures we never have incorrect counts from stale data
          await followService.cleanupPendingAndRefresh();
          
          // Now load the fresh counts
          final followersCount = await followService.getFollowersCount(userId);
          final followingCount = await followService.getFollowingCount(userId);
          
          ref.read(myProfileProvider.notifier).setStats(
            followers: followersCount,
            following: followingCount,
          );
          
          debugPrint('✅ Profile stats loaded fresh from DB');
        } catch (e) {
          debugPrint('⚠️ Failed to load profile stats: $e');
        }
      }
    } catch (e) {
      debugPrint('⚠️ Failed to initialize app data: $e');
    }
  }
}
