import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase configuration and initialization
/// 
/// This class handles the initialization of Supabase client
/// and provides access to the Supabase instance throughout the app.
class SupabaseConfig {
  // Singleton pattern
  static final SupabaseConfig _instance = SupabaseConfig._internal();
  factory SupabaseConfig() => _instance;
  SupabaseConfig._internal();

  static const String url =
      'https://ejbpxvtcswjolvfmassf.supabase.co';

  static const String anonKey =
      'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImVqYnB4dnRjc3dqb2x2Zm1hc3NmIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjgxOTgzODcsImV4cCI6MjA4Mzc3NDM4N30.lX-jnDFxoqG2M0FjfGV6PKqRLLdpkEhCtkx9s2oe0bw';

  /// Initialize Supabase
  /// 
  /// Call this before runApp() in main.dart
  /// 
  /// Example:
  /// ```dart
  /// await SupabaseConfig.initialize();
  /// ```
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: url,
      anonKey: anonKey,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
        autoRefreshToken: true,
      ),
      realtimeClientOptions: const RealtimeClientOptions(
        logLevel: RealtimeLogLevel.info,
      ),
      storageOptions: const StorageClientOptions(
        retryAttempts: 3,
      ),
    );
  }

  /// Get Supabase client instance
  static SupabaseClient get client => Supabase.instance.client;

  /// Get current user
  static User? get currentUser => client.auth.currentUser;

  /// Get current user ID
  static String? get currentUserId => currentUser?.id;

  /// Get current user's profiles.id (NOT auth.uid)
  /// 
  /// ✅ CRITICAL: Use this for all follow-related queries
  /// auth.uid() != profiles.id in Supabase
  /// 
  static Future<String?> getCurrentUserProfileId() async {
    final userId = currentUserId;
    if (userId == null) return null;

    try {
      final response = await client
          .from('profiles')
          .select('id')
          .eq('id', userId)
          .single();
      
      return response['id'] as String?;
    } catch (e) {
      return null;
    }
  }

  /// Check if user is authenticated
  static bool get isAuthenticated => currentUser != null;

  /// Get auth state stream
  static Stream<AuthState> get authStateChanges => client.auth.onAuthStateChange;
}

/// Extension for easy access to Supabase client
extension SupabaseExtension on Object {
  SupabaseClient get supabase => SupabaseConfig.client;
}
