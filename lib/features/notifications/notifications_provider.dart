import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

final notificationsProvider = StreamProvider((ref) {
  final supabase = Supabase.instance.client;
  final uid = supabase.auth.currentUser!.id;

  return supabase
      .from('notifications')
      .stream(primaryKey: ['id'])
      .eq('receiver_id', uid)
      .order('created_at', ascending: false);
});
