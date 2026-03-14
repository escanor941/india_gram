import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as provider;
import 'package:hive_flutter/hive_flutter.dart';
import 'config/supabase_config.dart';
import 'providers/notification_provider.dart';
import 'providers/current_user_provider.dart';
import 'providers/user_state.dart';
import 'providers/story_controller.dart';
import 'widgets/auth_gate.dart';
import 'auth/deep_link_handler.dart';
import 'package:app_links/app_links.dart';
import 'core/theme/indiagram_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Hive for local caching
  await Hive.initFlutter();
  await Hive.openBox('feed');

  // Initialize Supabase
  await SupabaseConfig.initialize();

  // ✅ Consume magic-link on cold start before runApp
  await handleInitialMagicLink();

  // 🔥 MUST BE AWAITED
  await DeepLinkHandler.start();

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Color(0xFF090013),
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: IndiagramTheme.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Set preferred orientations
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(
    ProviderScope(
      child: provider.MultiProvider(
        providers: [
          provider.ChangeNotifierProvider(create: (_) => StoryController()),
          provider.ChangeNotifierProvider(create: (_) => CurrentUserProvider()),
          provider.ChangeNotifierProvider(create: (_) => UserState()),
        ],
        child: const IndiaGramApp(),
      ),
    ),
  );
}

// Handles initial deep link for cold start to avoid race conditions
Future<void> handleInitialMagicLink() async {
  final appLinks = AppLinks();
  final initialUri = await appLinks.getInitialLink();
  if (initialUri == null) return;

  try {
    await SupabaseConfig.client.auth.getSessionFromUrl(initialUri);
    print('✅ Cold-start session extracted from initial URI');
  } catch (e) {
    print('❌ Cold-start session extraction error: $e');
  }
}

class IndiaGramApp extends ConsumerStatefulWidget {
  const IndiaGramApp({super.key});

  @override
  ConsumerState<IndiaGramApp> createState() => _IndiaGramAppState();
}

class _IndiaGramAppState extends ConsumerState<IndiaGramApp> {
  @override
  void initState() {
    super.initState();
    
    // Listen for auth state changes to prevent login loop
    SupabaseConfig.client.auth.onAuthStateChange.listen((data) {
      final session = data.session;
      if (session != null && mounted) {
        // Session created - AuthGate will handle routing
        setState(() {});
      }
    });
    
    // Refresh unread notification count when app starts
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(unreadNotificationsCountProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'India-Gram',
      debugShowCheckedModeBanner: false,
      theme: IndiagramTheme.dark.copyWith(
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
            TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
            TargetPlatform.fuchsia: FadeUpwardsPageTransitionsBuilder(),
          },
        ),
      ),
      home: const AuthGate(),
    );
  }
}
