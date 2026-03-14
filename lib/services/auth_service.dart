import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart';
import '../config/supabase_config.dart';

/// Authentication service for handling user authentication
/// 
/// Supports:
/// - Phone OTP authentication
/// - Email/Password authentication
/// - Session management
/// - User profile creation
class AuthService {
  final SupabaseClient _supabase = SupabaseConfig.client;

  /// Sign in with email (OTP)
  ///
  /// Sends login link to the provided email address
  /// Returns true if login link was sent successfully
  Future<bool> signInWithEmailOtp(String email) async {
    try {
      await _supabase.auth.signInWithOtp(
        email: email,
        emailRedirectTo: 'india-gram://login-callback',
      );
      return true;
    } catch (e) {
      throw Exception('Failed to send login link: $e');
    }
  }

  /// Sign in with phone number (OTP)
  ///
  /// Sends OTP to the provided phone number
  /// Returns true if OTP was sent successfully
  Future<bool> signInWithPhone(String phoneNumber) async {
    try {
      await _supabase.auth.signInWithOtp(
        phone: phoneNumber,
      );
      return true;
    } catch (e) {
      throw Exception('Failed to send OTP: $e');
    }
  }

  /// Verify phone OTP
  /// 
  /// Verifies the OTP code sent to the phone number
  /// Returns the authenticated user session
  Future<AuthResponse> verifyPhoneOTP({
    required String phone,
    required String token,
  }) async {
    try {
      final response = await _supabase.auth.verifyOTP(
        phone: phone,
        token: token,
        type: OtpType.sms,
      );
      return response;
    } catch (e) {
      throw Exception('Failed to verify OTP: $e');
    }
  }

  /// Sign up with email and password
  /// 
  /// Creates a new user account with email/password
  /// Also creates a profile entry in the profiles table
  Future<AuthResponse> signUpWithEmail({
    required String email,
    required String password,
    required String username,
    String? fullName,
  }) async {
    try {
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {
          'username': username,
          'full_name': fullName ?? username,
        },
      );
      return response;
    } catch (e) {
      throw Exception('Failed to sign up: $e');
    }
  }

  /// Sign in with email and password
  /// 
  /// Authenticates user with email/password credentials
  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      return response;
    } catch (e) {
      throw Exception('Failed to sign in: $e');
    }
  }

  /// Sign out current user
  /// 
  /// Clears the current session
  Future<void> signOut() async {
    try {
      await _supabase.auth.signOut();
    } catch (e) {
      throw Exception('Failed to sign out: $e');
    }
  }

  /// Complete logout with all cleanup
  /// 
  /// - Calls signOut()
  /// - Clears all cached auth data
  /// - Revokes session tokens
  Future<void> logout() async {
    try {
      // Call sign out to revoke session
      await signOut();
      
      // Optional: Log the logout event
      debugPrint('✅ User logged out successfully');
    } catch (e) {
      debugPrint('❌ Logout error: $e');
      rethrow;
    }
  }

  /// Get current user
  /// 
  /// Returns the currently authenticated user or null
  User? getCurrentUser() {
    return _supabase.auth.currentUser;
  }

  /// Get current user ID
  /// 
  /// Returns the ID of the currently authenticated user or null
  String? getCurrentUserId() {
    return _supabase.auth.currentUser?.id;
  }

  /// Check if user is authenticated
  /// 
  /// Returns true if a user is currently signed in
  bool isAuthenticated() {
    return _supabase.auth.currentUser != null;
  }

  /// Listen to auth state changes
  /// 
  /// Returns a stream of auth state changes
  Stream<AuthState> get authStateChanges {
    return _supabase.auth.onAuthStateChange;
  }

  /// Reset password
  /// 
  /// Sends a password reset email to the user
  Future<void> resetPassword(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(email);
    } catch (e) {
      throw Exception('Failed to send password reset email: $e');
    }
  }

  /// Update password
  /// 
  /// Updates the password for the currently authenticated user
  Future<UserResponse> updatePassword(String newPassword) async {
    try {
      final response = await _supabase.auth.updateUser(
        UserAttributes(password: newPassword),
      );
      return response;
    } catch (e) {
      throw Exception('Failed to update password: $e');
    }
  }

  /// Refresh session
  /// 
  /// Refreshes the current user session
  Future<AuthResponse> refreshSession() async {
    try {
      final response = await _supabase.auth.refreshSession();
      return response;
    } catch (e) {
      throw Exception('Failed to refresh session: $e');
    }
  }
}
