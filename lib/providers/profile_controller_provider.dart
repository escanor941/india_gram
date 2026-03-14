import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../controllers/profile_controller.dart';

/// 🎯 Profile Controller Provider
/// Global access to profile state management
final profileControllerProvider = ChangeNotifierProvider((ref) {
  final currentUser = Supabase.instance.client.auth.currentUser;
  final userId = currentUser?.id ?? 'unknown';
  return ProfileController(userId);
});
