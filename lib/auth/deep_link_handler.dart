import 'dart:async';
import 'package:app_links/app_links.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DeepLinkHandler {
  static StreamSubscription? _sub;

  static Future<void> start() async {
    final appLinks = AppLinks();

    // ✅ HANDLE APP COLD START (THIS WAS MISSING)
    final initialUri = await appLinks.getInitialLink();
    if (initialUri != null) {
      await _handleUri(initialUri);
    }

    // ✅ HANDLE APP RESUME / OPEN WHILE RUNNING
    _sub = appLinks.uriLinkStream.listen((uri) async {
      await _handleUri(uri);
        });
  }

  static Future<void> _handleUri(Uri uri) async {
    final supabase = Supabase.instance.client;

    print('🔗 Deep link received: $uri');
    print('🔍 Query params: ${uri.queryParameters}');

    // Always attempt to extract session; tokens may be in fragment.
    try {
      await supabase.auth.getSessionFromUrl(uri);
      print('✅ Session extraction attempt completed');
    } catch (e) {
      print('❌ Error extracting session: $e');
    }
  }

  static void dispose() {
    _sub?.cancel();
  }
}
