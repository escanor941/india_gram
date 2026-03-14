import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../controllers/feed_controller.dart';
import '../controllers/profile_controller.dart';
import '../services/realtime_service.dart';

/// 🎯 FeedController Provider
/// Single instance shared across the app
final feedControllerProvider = Provider<FeedController>((ref) {
  return FeedController();
});

/// 🎯 ProfileController Provider
/// Scoped to current user
final profileControllerProvider = FutureProvider<ProfileController>((ref) async {
  final currentUser = Supabase.instance.client.auth.currentUser;
  if (currentUser == null) throw Exception('User not authenticated');
  
  return ProfileController(currentUser.id);
});

/// 🎯 RealtimeService Provider
final realtimeServiceProvider = Provider<RealtimeService>((ref) {
  return RealtimeService();
});
