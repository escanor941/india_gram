import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/profile_service.dart';
import 'main_screen.dart';
import 'profile_setup_screen.dart';

/// Gate that checks profile completion and routes to appropriate screen
class OnboardingGate extends StatefulWidget {
  const OnboardingGate({super.key});

  @override
  State<OnboardingGate> createState() => _OnboardingGateState();
}

class _OnboardingGateState extends State<OnboardingGate> {
  late Future<bool> _profileCheckFuture;

  @override
  void initState() {
    super.initState();
    _profileCheckFuture = _checkProfileComplete();
  }

  Future<bool> _checkProfileComplete() async {
    try {
      final userId = Supabase.instance.client.auth.currentUser?.id;
      if (userId == null) return false;

      final profileService = ProfileService();
      // Ensure a row exists, then check completeness (username present)
      await profileService.ensureProfileExists();
      return await profileService.isProfileComplete();
    } catch (e) {
      debugPrint('Error checking profile: $e');
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _profileCheckFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Text('Error: ${snapshot.error}'),
            ),
          );
        }

        // Profile complete → show main feed
        if (snapshot.data == true) {
          return const MainScreen();
        }

        // Profile incomplete → onboarding
        return const OnboardingScreen();
      },
    );
  }
}
