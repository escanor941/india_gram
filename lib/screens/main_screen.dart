import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../providers/navigation_provider.dart';
import '../utils/constants.dart';
import '../core/widgets/app_image.dart';
import 'home/modern_home_screen.dart';
import 'reels/reels_screen.dart';
import 'discover/discover_screen.dart';
import 'create/create_screen.dart';
import 'profile/profile_screen.dart' show ProfileScreen;
import '../core/theme/indiagram_theme.dart';

/// 🌍 GLOBAL Avatar Notifier - syncs avatar across entire app (top + bottom nav)
final ValueNotifier<String?> avatarNotifier = ValueNotifier<String?>(null);

class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> {
  DateTime? _lastHomeTabTapAt;

  @override
  void initState() {
    super.initState();

    // 🔐 Wait for auth to be ready, then load profile
    Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      final session = data.session;

      if (session != null) {
        print('✅ AUTH READY - Loading profile and notifications');
        _loadProfileData();
        _loadAvatarData();
      }
    });
  }

  /// Load profile and sync avatar across app
  Future<void> _loadProfileData() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      final profile = await Supabase.instance.client
          .from('profiles')
          .select('profile_photo_url')
          .eq('id', user.id)
          .maybeSingle();

      if (profile != null && mounted) {
        final avatarUrl = profile['profile_photo_url'] as String?;
        avatarNotifier.value = avatarUrl;
        print('🎯 Avatar loaded: $avatarUrl');
      }
    } catch (e) {
      print('❌ Error loading profile: $e');
    }
  }

  /// Force fetch latest avatar from database
  Future<void> _loadAvatarData() async {
    try {
      final user = Supabase.instance.client.auth.currentUser;
      if (user == null) return;

      final res = await Supabase.instance.client
          .from('profiles')
          .select('profile_photo_url')
          .eq('id', user.id)
          .maybeSingle();

      if (!mounted) return;

      if (res != null) {
        avatarNotifier.value = res['profile_photo_url'] as String?;
        print('🔄 Avatar refreshed: ${avatarNotifier.value}');
      }
    } catch (e) {
      print('❌ Error refreshing avatar: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = ref.watch(navigationIndexProvider);
    final safeIndex =
        currentIndex < 0 ? 0 : (currentIndex > 4 ? 4 : currentIndex);
    final selectedDiscoverReelId = ref.watch(selectedDiscoverReelIdProvider);

    final screens = [
      const ModernHomeScreen(),
      const DiscoverScreen(),
      const CreateScreen(),
      ReelsScreen(
        isTabActive: safeIndex == 3,
        initialPostId: selectedDiscoverReelId,
      ),
      const ProfileScreen(),
    ];

    if (safeIndex != currentIndex) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ref.read(navigationIndexProvider.notifier).state = safeIndex;
      });
    }

    return Scaffold(
      body: IndexedStack(
        index: safeIndex,
        children: screens,
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(
              color: AppConstants.dividerColor,
              width: 0.5,
            ),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: safeIndex,
          onTap: (index) {
            if (index == 0 && safeIndex == 0) {
              final now = DateTime.now();
              final isDoubleTap = _lastHomeTabTapAt != null &&
                  now.difference(_lastHomeTabTapAt!) <=
                      const Duration(milliseconds: 450);
              _lastHomeTabTapAt = now;

              if (isDoubleTap) {
                ref.read(homeScrollToTopSignalProvider.notifier).state++;
                return;
              }
            } else {
              _lastHomeTabTapAt = null;
            }

            ref.read(navigationIndexProvider.notifier).state = index;
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: IndiagramTheme.background,
          selectedItemColor: IndiagramTheme.saffron,
          unselectedItemColor: IndiagramTheme.textSoft,
          showSelectedLabels: false,
          showUnselectedLabels: false,
          elevation: 0,
          items: [
            BottomNavigationBarItem(
              icon: Icon(
                safeIndex == 0 ? Icons.home : Icons.home_outlined,
                size: 28,
              ),
              label: AppStrings.home,
            ),
            BottomNavigationBarItem(
              icon: Icon(
                safeIndex == 1 ? Icons.explore : Icons.explore_outlined,
                size: 28,
              ),
              label: AppStrings.discover,
            ),
            BottomNavigationBarItem(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  gradient:
                      safeIndex == 2 ? AppConstants.primaryGradient : null,
                  border: safeIndex == 2
                      ? null
                      : Border.all(
                          color: AppConstants.textSecondaryColor,
                          width: 2,
                        ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.add,
                  size: 24,
                  color: AppConstants.textPrimaryColor,
                ),
              ),
              label: AppStrings.create,
            ),
            BottomNavigationBarItem(
              icon: Icon(
                safeIndex == 3
                    ? Icons.smart_display
                    : Icons.smart_display_outlined,
                size: 28,
              ),
              label: AppStrings.reels,
            ),
            BottomNavigationBarItem(
              icon: ValueListenableBuilder<String?>(
                valueListenable: avatarNotifier,
                builder: (context, avatarUrl, _) {
                  final isProfileTab = safeIndex == 4;

                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      // 🟡 Outer ring (white) when profile tab is active
                      if (isProfileTab)
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: IndiagramTheme.textMain,
                              width: 2,
                            ),
                          ),
                        ),
                      // 🎯 Profile avatar with border
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isProfileTab
                                ? AppConstants.textPrimaryColor
                                : AppConstants.textSecondaryColor,
                            width: 2,
                          ),
                        ),
                        child: ClipOval(
                          child: avatarUrl != null
                              ? AppImage(
                                  url: avatarUrl,
                                  fit: BoxFit.cover,
                                  memCacheHeight:
                                      64, // Small avatar optimization
                                  errorWidget: Container(
                                    color: AppConstants.surfaceColor,
                                    child: const Icon(
                                      Icons.person,
                                      size: 16,
                                    ),
                                  ),
                                )
                              : Container(
                                  color: AppConstants.surfaceColor,
                                  child: const Icon(
                                    Icons.person,
                                    size: 16,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              label: AppStrings.profile,
            ),
          ],
        ),
      ),
    );
  }
}
