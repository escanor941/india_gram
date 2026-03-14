import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../providers/my_profile_provider.dart';
import '../../providers/profile_controller_provider.dart';
import '../../providers/profile_cache.dart';
import '../../providers/post_provider.dart';
import '../../utils/constants.dart';
import '../../services/auth_service.dart';
import '../../services/user_search_service.dart';
import '../../services/realtime_listener_service.dart' as realtime_listeners_file;
import '../../services/follow_service_v2.dart';
import '../../screens/login_screen.dart';
import '../../screens/settings/settings_screen.dart';
import '../followers_list_screen.dart';
import './edit_profile_screen.dart';
import '../main_screen.dart' show avatarNotifier;
import '../../widgets/profile_posts_grid.dart';
import '../../widgets/story_upload_sheet.dart';
import '../../services/privacy_service.dart';
import './private_profile_view.dart';
import '../messages/chat_screen.dart';
import '../../features/profile/widgets/profile_header.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  final String? profileId; // null = my profile, or other user's id

  const ProfileScreen({super.key, this.profileId});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> with WidgetsBindingObserver {
  final _authService = AuthService();
  final _searchService = UserSearchService();
  final bool _realtimeInitialized = false;

  // ✅ BULLETPROOF STATE: Simple, explicit
  bool isLoading = true;
  Map<String, dynamic>? profile;

  String? effectiveProfileId;
  bool isMyProfile = false;

  int followersCount = 0;
  int followingCount = 0;
  int postsCount = 0;
  bool _isFollowing = false;
  bool _isFollowButtonLoading = false;
  
  // Tab selection: 'posts' or 'reels'
  String _selectedTab = 'posts';
  
  // ✅ NO CACHED _canViewProfile - computed fresh each time
  final _privacyService = PrivacyService();
  final _followServiceV2 = FollowServiceV2();
  
  // 🔄 Track if we need to refresh on resume
  bool _needsRefreshOnResume = false;
  bool _isCoverUploading = false;

  Future<void> _showCoverPhotoOptions() async {
    if (!isMyProfile || _isCoverUploading) return;

    await showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.pop(context);
                _updateCoverFromSource(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take photo'),
              onTap: () {
                Navigator.pop(context);
                _updateCoverFromSource(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _updateCoverFromSource(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        imageQuality: 88,
        maxWidth: 1920,
      );

      if (picked == null || !mounted) return;

      final cropped = await _cropCoverImage(picked);
      if (cropped == null || !mounted) return;

      setState(() {
        _isCoverUploading = true;
      });

      final supabase = Supabase.instance.client;
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final bytes = await cropped.readAsBytes();
      final fileName = '${userId}_cover.jpg';

      await supabase.storage.from('avatars').uploadBinary(
            fileName,
            bytes,
            fileOptions: const FileOptions(
              upsert: true,
              contentType: 'image/jpeg',
            ),
          );

      final baseCoverUrl = supabase.storage.from('avatars').getPublicUrl(fileName);
      final version = DateTime.now().millisecondsSinceEpoch;
      final coverUrl = '$baseCoverUrl?v=$version';

      try {
        await supabase
            .from('profiles')
            .update({'cover_photo_url': coverUrl})
            .eq('id', userId);
      } on PostgrestException catch (dbErr) {
        if (dbErr.message.contains('cover_photo_url')) {
          throw Exception(
            'Cover field missing in database. Add column: cover_photo_url text in profiles table.',
          );
        }
        rethrow;
      }

      if (!mounted) return;
      setState(() {
        profile?['cover_photo_url'] = coverUrl;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cover photo updated ✨')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cover upload failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isCoverUploading = false;
        });
      }
    }
  }

  Future<XFile?> _cropCoverImage(XFile file) async {
    try {
      final cropped = await ImageCropper().cropImage(
        sourcePath: file.path,
        aspectRatio: const CropAspectRatio(ratioX: 16, ratioY: 6),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Adjust cover photo',
            toolbarColor: AppConstants.backgroundColor,
            toolbarWidgetColor: AppConstants.textPrimaryColor,
            hideBottomControls: false,
            lockAspectRatio: false,
          ),
          IOSUiSettings(
            title: 'Adjust cover photo',
          ),
        ],
      );

      if (cropped == null) return null;
      return XFile(cropped.path);
    } catch (e) {
      debugPrint('⚠️ Cover crop skipped: $e');
      return file;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 🔥 Listen to profile cache changes and reload data
    ProfileCache.instance.addListener(_onProfileCacheChanged);
    // � Initialize realtime listener
    // _initializeRealtime();    // commented out - using static methods instead
    // Realtime listeners set up in onAuthStateChange listener
    // �🔥 WAIT for auth session instead of assuming it's ready
    Supabase.instance.client.auth.onAuthStateChange.listen((data) async {
      final session = data.session;

      if (session == null) return;

      final uid = session.user.id;
      debugPrint('🔐 AUTH UID: $uid');

      isMyProfile = widget.profileId == null;

      // 🧠 CRITICAL: For own profile, fetch profile ID from DB using auth UID
      if (isMyProfile) {
        try {
          final myProfileRes = await Supabase.instance.client
              .from('profiles')
              .select('id')
              .eq('id', session.user.id)
              .maybeSingle();

          // Handle null response (RLS issue or profile not found)
          if (myProfileRes == null) {
            debugPrint('Error: Profile not found for user ${session.user.id}');
            setState(() => isLoading = false);
            return;
          }

          effectiveProfileId = myProfileRes['id'] as String;
          debugPrint(
            'AUTH READY → Own profile ID fetched: $effectiveProfileId',
          );
          
          // 🔐 SAFETY CHECK: Verify auth.uid ≠ profile.id
          debugPrint('🔒 SAFETY CHECK:');
          debugPrint('   auth.uid      = $uid');
          debugPrint('   profile.id    = $effectiveProfileId');
          debugPrint('   Different?    = ${uid != effectiveProfileId}');
        } catch (e) {
          debugPrint('Error fetching own profile ID: $e');
          setState(() => isLoading = false);
          return;
        }
      } else {
        // For other profiles, use the passed profileId
        effectiveProfileId = widget.profileId;
        debugPrint(
          'AUTH READY → Other profile: $effectiveProfileId',
        );
      }

      _loadEverything();
      
      // 📡 Setup realtime listeners after profile is loaded
      // Listen for follow events involving the CURRENT USER (not the profile being viewed)
      Future.delayed(const Duration(milliseconds: 500), () async {
        if (mounted) {
          try {
            // Get current user's PROFILE ID (not auth.uid) for realtime listener
            final authUserId = Supabase.instance.client.auth.currentUser?.id;
            if (authUserId == null) return;
            
            final myProfileRes = await Supabase.instance.client
                .from('profiles')
                .select('id')
                .eq('id', authUserId)
                .maybeSingle();
            
            if (myProfileRes == null) return;
            
            final myProfileId = myProfileRes['id'] as String;
            print('🎧 INITIALIZING REALTIME LISTENERS FOR CURRENT USER: $myProfileId');
            print('   Context: Viewing profile $effectiveProfileId');
            
            // 🔥 CRITICAL: Listen for ANY follow event involving the current user
            // This ensures YOUR following count updates when YOU follow someone
            // profileContext makes channel names unique so multiple profile screens don't conflict
            realtime_listeners_file.RealtimeService.listenFollowers(
              myProfileId, 
              (payload) async {
              print('🔥 REALTIME FOLLOW EVENT DETECTED');
              print('   Event Type: ${payload.eventType}');
              print('   My Profile ID: $myProfileId');
              print("   Checking if I'm involved...");

              // Extract IDs from the event
              final newRow = payload.newRecord;
              final oldRow = payload.oldRecord;

              final affected = [
                newRow['follower_id'],
                newRow['following_id'],
                oldRow['follower_id'],
                oldRow['following_id'],
              ];

              // Only reload if the current user is involved in this event
              if (affected.contains(myProfileId)) {
                print('✅ MY FOLLOW DATA CHANGED - Reloading stats');
                print('   Affected IDs: $affected');
                print('   Profile being viewed: $effectiveProfileId');
                print('   My profile ID: $myProfileId');
                print('   Am I viewing my own profile? ${effectiveProfileId == myProfileId}');

                // 🔥 If viewing my own profile, do a complete reload
                if (effectiveProfileId == myProfileId) {
                  print('   🔄 Viewing my own profile - doing FULL reload');
                  await _loadEverything();
                } else {
                  // Viewing someone else's profile - reload their stats
                  print('   🔄 Viewing other profile - reloading their stats');
                  await _loadFollowStats();
                  await _loadFollowStatus();

                  // 🎯 CRITICAL: Update global MyProfileProvider so when user navigates back,
                  // their profile shows the correct following/followers count
                  print('   🔄 Also updating global MyProfileProvider for my stats');
                  try {
                    final myFollowersRes = await Supabase.instance.client
                        .from('followers')
                        .select('follower_id')
                        .eq('following_id', myProfileId)
                        .eq('status', 'approved');

                    final myFollowingRes = await Supabase.instance.client
                        .from('followers')
                        .select('following_id')
                        .eq('follower_id', myProfileId)
                        .eq('status', 'approved');
                    
                    final myFollowersCount = myFollowersRes.length;
                    final myFollowingCount = myFollowingRes.length;
                    
                    print('   ✅ Updating MyProfileProvider: F:$myFollowersCount FG:$myFollowingCount');
                    
                    // 🌟 UPDATE GLOBAL STATE - this persists across navigation!
                    ref.read(myProfileProvider.notifier).setStats(
                      followers: myFollowersCount,
                      following: myFollowingCount,
                    );
                  } catch (e) {
                    print('   ⚠️ Error updating MyProfileProvider: $e');
                  }
                }

                if (mounted) {
                  print('   ✅ Stats reloaded, calling setState()');
                  setState(() {});
                }
              } else {
                print("❌ Event doesn't involve me - ignoring");
              }
            },
            profileContext: effectiveProfileId,
          );

            // Set up posts listener for the profile being viewed
            if (effectiveProfileId != null) {
              realtime_listeners_file.RealtimeService.listenPosts(effectiveProfileId!, () async {
                debugPrint('🔁 Posts changed');
                await reloadStats();
              });
            }
          } catch (e) {
            debugPrint('❌ Error setting up realtime listeners: $e');
          }
        }
      });
    });
  }

  /// 🔥 CRITICAL: Handle profile ID changes (e.g., tapping on a different user's profile)
  /// Without this, navigating from dan1 → dan1294 would still show dan1's posts
  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    
    // If the profileId changed, reload everything
    if (oldWidget.profileId != widget.profileId) {
      debugPrint('🔄 didUpdateWidget: Profile ID changed from ${oldWidget.profileId} to ${widget.profileId}');
      
      // 🔥 CRITICAL: Clear ProfileController posts when switching profiles
      ref.read(profileControllerProvider).setProfile([]);
      
      // Reset state
      setState(() {
        isLoading = true;
        profile = null;
        followersCount = 0;
        followingCount = 0;
        postsCount = 0;
        _isFollowing = false;
        _selectedTab = 'posts';
      });
      
      // Determine new effectiveProfileId
      final session = Supabase.instance.client.auth.currentSession;
      if (session != null) {
        // Check if it's the current user's profile
        final newIsMyProfile = widget.profileId == null;
        
        if (newIsMyProfile) {
          // For own profile, fetch from DB
          try {
            Supabase.instance.client
                .from('profiles')
                .select('id')
                .eq('id', session.user.id)
                .maybeSingle()
                .then((myProfileRes) {
              if (myProfileRes != null) {
                setState(() {
                  effectiveProfileId = myProfileRes['id'] as String;
                  isMyProfile = true;
                });
                _loadEverything();
              }
            });
          } catch (e) {
            debugPrint('Error fetching own profile ID: $e');
            setState(() => isLoading = false);
          }
        } else {
          // For other profiles, use the passed profileId
          setState(() {
            effectiveProfileId = widget.profileId;
            isMyProfile = false;
          });
          _loadEverything();
        }
      }
    }
  }

  /// ✅ SINGLE SOURCE OF TRUTH: Get follow status (always fresh, never cached)
  /// Returns: null (no relation) | 'pending' (request sent) | 'approved' (following)
  Future<String?> getFollowStatusFresh(String profileId) async {
    if (effectiveProfileId == null) return null;
    return await _followServiceV2.getFollowStatus(profileId);
  }

  /// 🔄 Reload profile data from database
  /// CRITICAL: Must call after unfollow/cancel to clear stale state
  Future<void> reloadProfile() async {
    if (effectiveProfileId == null) return;
    
    try {
      final supabase = Supabase.instance.client;
      final data = await supabase
          .from('profiles')
          .select('*')
          .eq('id', effectiveProfileId!)
          .maybeSingle();
      
      if (mounted && data != null) {
        setState(() {
          profile = data;
        });
        print('🔄 Profile reloaded: $effectiveProfileId');
        
        // 🌍 If this is own profile, update global avatar notifier
        if (isMyProfile) {
          final avatarUrl = data['profile_photo_url'] as String?;
          avatarNotifier.value = avatarUrl;
          print('🌍 Global avatar synced: $avatarUrl');
        }
        
        // ✅ Profile reloaded - canView will be computed fresh in build() via FutureBuilder
        print('🔄 Profile reloaded - privacy will be rechecked in build method');
      }
    } catch (e) {
      print('❌ Error reloading profile: $e');
    }
  }

  ///  Listen for follow updates (realtime sync)
  /// ✅ ONE loader function (CRITICAL)
  /// This ALWAYS completes and ALWAYS sets isLoading = false
  Future<void> _loadEverything() async {
    if (effectiveProfileId == null) {
      setState(() => isLoading = false);
      return;
    }

    try {
      final supabase = Supabase.instance.client;

      // 1️⃣ Load profile
      final profileRes = await supabase
          .from('profiles')
          .select('*')
          .eq('id', effectiveProfileId!)
          .maybeSingle();

      // 🔴 THIS PREVENTS INFINITE LOADER: Handle null explicitly
      if (profileRes == null) {
        setState(() {
          isLoading = false;
          profile = null;
        });
        return;
      }

      // 🔒 CHECK PRIVACY ACCESS
      final canViewProfile = await _privacyService.canViewProfile(effectiveProfileId!);
      
      // ✅ CRITICAL: Read is_private correctly as boolean
      final bool isPrivate = profileRes['is_private'] == true;
      
      // 🧪 DEBUG: Print ALL privacy fields
      print('🧪 PROFILE DEBUG:');
      print("   isPrivate(DB) = ${profileRes['is_private']}");
      print('   isPrivate(bool) = $isPrivate');
      print("   status = ${profileRes['status']}");
      print('   Profile ID: $effectiveProfileId');
      print('   Can View: $canViewProfile');
      
      // ✅ CRITICAL: Set profile data BEFORE privacy check
      // Profile exists even if content is hidden
      setState(() {
        profile = profileRes;
        // ❌ DO NOT CACHE canViewProfile - it will be computed fresh in build
      });

      // If cannot view, still show private UI with profile header
      if (!canViewProfile) {
        setState(() => isLoading = false);
        return;
      }

      // 2️⃣ Load counts - ALWAYS from database (Instagram-level)
      await _loadFollowStats();

      // 🌟 Initialize myProfileProvider if viewing own profile
      // This ensures the provider is populated on first load
      if (isMyProfile) {
        ref.read(myProfileProvider.notifier).setStats(
          followers: followersCount,
          following: followingCount,
        );
        print('🎯 Initialized MyProfileProvider: F:$followersCount FG:$followingCount');
      }

      // 2️⃣ Get posts count from central store (postsProvider)
      // Do NOT query DB - ProfilePostsGrid will filter from postsProvider
      final allPosts = ref.read(postsProvider);
      final postsCount = allPosts.where((p) => p.user.id == effectiveProfileId!).length;
      
      debugPrint('✅ ProfileScreen: Profile loaded, $postsCount posts from postsProvider');

      // 3️⃣ Check if following (if not my profile)
      bool isFollowing = false;
      if (!isMyProfile) {
        isFollowing = await _searchService.isFollowing(effectiveProfileId!);
      }
      // Note: For own profile, DO NOT overwrite myProfileProvider here
      // myProfileProvider is the source of truth and is updated by follow/unfollow actions
      // Loading from DB would overwrite realtime updates that haven't synced yet

      // 🔥 MUST ALWAYS EXECUTE: Set isLoading = false in success case
      setState(() {
        profile = profileRes;
        // Counts already set by _loadFollowStats() - no need to override
        this.postsCount = postsCount;
        _isFollowing = isFollowing;
        isLoading = false;
      });

      // 🌍 If this is own profile, update global avatar notifier
      if (isMyProfile) {
        final avatarUrl = profileRes['profile_photo_url'] as String?;
        avatarNotifier.value = avatarUrl;
        print('🌍 Global avatar synced during load: $avatarUrl');
      }

      debugPrint('✅ Profile loaded: profile_photo_url = ${profileRes['profile_photo_url']}');
    } catch (e) {
      print('Error loading profile: $e');
      // 🔥 EVEN ON ERROR, STOP LOADING
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ProfileCache.instance.removeListener(_onProfileCacheChanged);
    if (_realtimeInitialized) {
      debugPrint('🧹 Realtime service disposed');
    }
    // 🧹 Dispose realtime listeners
    realtime_listeners_file.RealtimeService.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Note: This is for app-level lifecycle, not screen navigation
    // The actual refresh on navigation back is handled in didChangeDependencies
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    
    // 🔄 Refresh stats when navigating back to this screen
    if (_needsRefreshOnResume && mounted && effectiveProfileId != null) {
      print('🔄 Screen came back into view - refreshing stats');
      _needsRefreshOnResume = false;
      Future.microtask(() async {
        await _loadFollowStats();
        if (mounted) setState(() {});
      });
    }
  }

  /// 🔥 Callback when profile cache is refreshed (avatar or profile updated)
  void _onProfileCacheChanged() {
    debugPrint('🔄 Profile cache changed - reloading profile data...');
    if (!mounted) return;
    _loadEverything();
  }

  /// Load follow status for the current user viewing a profile
  /// Used in realtime listener to update after approval
  Future<void> _loadFollowStatus() async {
    if (effectiveProfileId == null) return;

    try {
      final followService = FollowServiceV2();
      final status = await followService.getFollowStatus(effectiveProfileId!);
      
      if (mounted) {
        setState(() {
          // Update UI based on new status
          if (status == 'approved') {
            _isFollowing = true;
          } else {
            _isFollowing = false;
          }
        });
        debugPrint('✅ Follow status loaded: $status');
      }
    } catch (e) {
      debugPrint('⚠️ Error loading follow status: $e');
    }
  }

  /// Load follow stats (followers/following counts)
  /// Used in realtime listener to update counts after approval
  /// 🔥 FORCE COUNTS TO ALWAYS COME FROM DB (Instagram-level)
  /// This is the ONLY source of truth for follower/following counts
  /// 🚫 No math, No ++/--, No manual changes
  Future<void> _loadFollowStats() async {
    if (effectiveProfileId == null) return;

    try {
      final id = effectiveProfileId!; // profile being viewed
      
      final followersRes = await Supabase.instance.client
          .from('followers')
          .select('follower_id')
          .eq('following_id', id)
          .eq('status', 'approved');

      final followingRes = await Supabase.instance.client
          .from('followers')
          .select('following_id')
          .eq('follower_id', id)
          .eq('status', 'approved');

      if (!mounted) return;

      setState(() {
        followersCount = followersRes.length;
        followingCount = followingRes.length;
      });

      print('📊 STATS for $id → F:$followersCount FG:$followingCount');
    } catch (e) {
      debugPrint('⚠️ Error loading follow stats: $e');
    }
  }

  /// 🔁 Reload all stats (followers, following, posts)
  /// Called by realtime listeners when data changes
  Future<void> reloadStats() async {
    if (effectiveProfileId == null) return;

    try {
      final followService = FollowServiceV2();
      
      final f1 = await followService.getFollowersCount(effectiveProfileId!);
      final f2 = await followService.getFollowingCount(effectiveProfileId!);
      final p = await followService.getPostCount(effectiveProfileId!);

      if (mounted) {
        setState(() {
          followersCount = f1;
          followingCount = f2;
          postsCount = p;
        });
        debugPrint('✅ Stats reloaded: followers=$f1, following=$f2, posts=$p');
      }
    } catch (e) {
      debugPrint('⚠️ Error reloading stats: $e');
    }
  }

  Future<void> _logout() async {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Logout'),
          content: const Text('Are you sure you want to logout?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                try {
                  await _authService.logout();
                  
                  // 🌍 Reset global profile state on logout
                  if (mounted) {
                    ref.read(myProfileProvider.notifier).reset();
                  }

                  if (mounted) {
                    Navigator.pop(context);
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (_) => false,
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Error: ${e.toString()}'),
                      ),
                    );
                  }
                }
              },
              child: const Text(
                'Logout',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );
  }

  /// Build stat column (Posts, Followers, Following)
  /// 
  /// For 'Followers' and 'Following', this is tappable to show lists
  Widget _buildStat(int count, String label) {
    final isFollowersOrFollowing = label == 'Followers' || label == 'Following';
    
    return GestureDetector(
      onTap: isFollowersOrFollowing && effectiveProfileId != null
          ? () {
              print('🔥 [PROFILE] Tapped on $label');
              print('🔥 [PROFILE] effectiveProfileId: $effectiveProfileId (NOT NULL: ${effectiveProfileId != null})');
              final type = label == 'Followers' ? 'followers' : 'following';
              print('🔥 [PROFILE] Navigating to FollowersListScreen with userId=$effectiveProfileId, type=$type');
              Navigator.push(
                context,
                MaterialPageRoute(
                  fullscreenDialog: true,
                  builder: (_) => FollowersListScreen(
                    userId: effectiveProfileId!,
                    type: type,
                    title: label,
                  ),
                ),
              );
            }
          : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ✨ ANIMATED COUNT - Smooth transition when count changes
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: animation,
              child: child,
            ),
            child: Text(
              count.toString(),
              key: ValueKey<int>(count),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: AppConstants.textSecondaryColor,
              fontSize: 12,
              fontWeight: isFollowersOrFollowing ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  /// Profile header with avatar + stats
  void _shareProfile(String username) {
    final url = 'https://indiagram.app/u/$username';
    Share.share(
      'Check out my India-Gram profile:\n$url',
    );
  }

  // ignore: unused_element
  Widget _buildProfileHeader() {
    // 🌍 For own profile, use global state to show live updates
    int displayFollowers = followersCount;
    int displayFollowing = followingCount;
    
    if (isMyProfile) {
      final myStats = ref.watch(myProfileProvider);
      displayFollowers = myStats.followers;
      displayFollowing = myStats.following;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // Avatar with story "+" button
          Stack(
            children: [
              CircleAvatar(
                radius: 40,
                backgroundColor: AppConstants.surfaceColor,
                backgroundImage: profile!['profile_photo_url'] != null
                    ? NetworkImage(profile!['profile_photo_url'] as String)
                    : null,
                child: profile!['profile_photo_url'] == null
                    ? const Icon(Icons.person, size: 40)
                    : null,
              ),
              // Story "+" button (only for own profile)
              if (isMyProfile)
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: GestureDetector(
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        builder: (context) => const StoryUploadSheet(),
                      );
                    },
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppConstants.primaryColor,
                        border: Border.all(
                          color: AppConstants.backgroundColor,
                          width: 2,
                        ),
                      ),
                      child: const Icon(
                        Icons.add,
                        color: AppConstants.textPrimaryColor,
                        size: 14,
                      ),
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(width: 24),

          // Stats
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStat(postsCount, 'Posts'),
                _buildStat(displayFollowers, 'Followers'),
                _buildStat(displayFollowing, 'Following'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Username + Bio section
  // ignore: unused_element
  Widget _buildBio() {
    final username = profile!['username'] as String? ?? 'Unknown';
    final bio = profile!['bio'] as String?;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            username,
            textAlign: TextAlign.left,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          if (bio != null && bio.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              bio,
              textAlign: TextAlign.left,
            ),
          ],
        ],
      ),
    );
  }

  /// Edit Profile or Follow button
  // ignore: unused_element
  Widget _buildActionButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: isMyProfile
          ? Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const EditProfileScreen(),
                        ),
                      );
                      // 🔄 Reload profile after returning from edit screen
                      if (mounted) {
                        _loadEverything();
                      }
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(
                        color: AppConstants.dividerColor,
                        width: 1,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                    child: const Text(
                      'Edit Profile',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      final username = profile!['username'] as String? ?? 'Unknown';
                      _shareProfile(username);
                    },
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(
                        color: AppConstants.dividerColor,
                        width: 1,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                    child: const Text(
                      'Share Profile',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            )
          : Row(
              children: [
                // Follow Button
                Expanded(
                  child: SizedBox(
                    height: 40,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isFollowing
                            ? AppConstants.surfaceColor
                            : AppConstants.primaryColor,
                      ),
                      onPressed: _isFollowButtonLoading || effectiveProfileId == null
                          ? null
                          : () async {
                              // 🔥 STEP 1: Optimistic UI update - button state only
                              final wasFollowing = _isFollowing;

                              setState(() {
                                _isFollowing = !_isFollowing;
                                _isFollowButtonLoading = true;
                              });

                              // ✨ Haptic feedback
                              HapticFeedback.lightImpact();

                              try {
                                // 🔥 STEP 2: Backend call (background)
                                if (wasFollowing) {
                                  print('🔴 UNFOLLOWING USER: $effectiveProfileId');
                                  await _searchService
                                      .unfollowUser(effectiveProfileId!);
                                  // 🔄 CRITICAL: Reload profile after unfollow to clear cached state
                                  await reloadProfile();
                                } else {
                                  print('🔵 FOLLOWING USER: $effectiveProfileId');
                                  await _searchService
                                      .followUser(effectiveProfileId!);
                                }

                                if (!mounted) return;

                                print('⏳ Waiting 500ms for database to propagate...');
                                await Future.delayed(const Duration(milliseconds: 500));

                                // 🔥 STEP 3: Re-fetch counts from database (NOT manual math)
                                print('📊 Refreshing follow stats from database...');
                                await _loadFollowStats();
                                await _loadFollowStatus();

                                // ✅ Success: clear loading state
                                setState(() {
                                  _isFollowButtonLoading = false;
                                });

                                print('✅ Follow action complete, UI updated');

                                // Show confirmation
                                final action =
                                    wasFollowing ? 'Unfollowed' : 'Following';
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(action),
                                    duration: const Duration(seconds: 1),
                                  ),
                                );
                              } catch (e) {
                                // 🔴 STEP 4: Rollback on failure
                                if (!mounted) return;

                                setState(() {
                                  _isFollowing = wasFollowing;
                                  _isFollowButtonLoading = false;
                                });

                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Error: $e'),
                                  ),
                                );
                              }
                            },
                      child: _isFollowButtonLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor:
                                    AlwaysStoppedAnimation<Color>(AppConstants.textPrimaryColor),
                              ),
                            )
                          : Text(
                              _isFollowing ? 'Unfollow' : 'Follow',
                              style: const TextStyle(
                                color: AppConstants.textPrimaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Message Button
                Expanded(
                  child: SizedBox(
                    height: 40,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(
                          color: AppConstants.dividerColor,
                          width: 1,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      onPressed: effectiveProfileId == null
                          ? null
                          : () async {
                              try {
                                final supabase = Supabase.instance.client;
                                final myId = supabase.auth.currentUser!.id;

                                final convoId = await supabase.rpc(
                                  'get_or_create_conversation',
                                  params: {
                                    'user1': myId,
                                    'user2': effectiveProfileId,
                                  },
                                );

                                if (!mounted) return;
                                final otherUserName = profile!['full_name'] as String? ?? profile!['username'] as String? ?? 'User';
                                final otherUserAvatar = profile!['avatar_url'] as String?;
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ChatScreen(
                                      conversationId: convoId,
                                      otherUserName: otherUserName,
                                      otherUserAvatar: otherUserAvatar,
                                    ),
                                  ),
                                );
                              } catch (e) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text('Error opening chat: $e'),
                                  ),
                                );
                              }
                            },
                      child: const Text(
                        'Message',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  /// Posts/Reels tabs with grid
  Widget _buildTabs() {
    if (effectiveProfileId == null) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        const Divider(height: 1),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            // Posts Tab
            Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedTab = 'posts';
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Icon(
                    Icons.grid_on,
                    color: _selectedTab == 'posts'
                        ? AppConstants.primaryColor
                        : AppConstants.textSecondaryColor,
                  ),
                ),
              ),
            ),
            // Reels Tab
            Expanded(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedTab = 'reels';
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Icon(
                    Icons.play_circle_outline,
                    color: _selectedTab == 'reels'
                        ? AppConstants.primaryColor
                        : AppConstants.textSecondaryColor,
                  ),
                ),
              ),
            ),
          ],
        ),
        const Divider(height: 1),
        // 📸 PROFILE CONTENT - Posts or Reels
        _selectedTab == 'posts'
            ? ProfilePostsGrid(
                profileId: effectiveProfileId!,
                postType: 'image',
              )
            : ProfilePostsGrid(
                profileId: effectiveProfileId!,
                postType: 'video',
              ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ProfileCache.instance,
      builder: (context, _) => _buildProfileUI(context),
    );
  }

  Widget _buildProfileUI(BuildContext context) {
    // 🔄 Check if we need to refresh stats after navigating back
    if (_needsRefreshOnResume && effectiveProfileId != null) {
      print('🔄 Build detected refresh needed - triggering stats reload');
      _needsRefreshOnResume = false;
      Future.microtask(() async {
        await _loadFollowStats();
        if (mounted) setState(() {});
      });
    }

    // Loading state
    if (isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    // Profile not found
    if (profile == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: const Center(child: Text('Profile not found')),
      );
    }

    // � DEBUG: Print canViewProfile status
    final isPrivate = profile!['is_private'] as bool? ?? false;
    print('🔍 BUILD PROFILE UI:');
    print('   isPrivate = $isPrivate');
    print("   Profile: ${profile!['username']}");
    
    // ✅ SHOW PUBLIC POSTS - use FutureBuilder to compute canView fresh
    return FutureBuilder<String?>(
      future: getFollowStatusFresh(effectiveProfileId!),
      builder: (context, statusSnapshot) {
        final status = statusSnapshot.data;  // null | 'pending' | 'approved'
        
        // 🔑 KEY FIX: Always show own profile, regardless of privacy settings
        final myId = Supabase.instance.client.auth.currentUser?.id;
        final bool isOwnProfile = effectiveProfileId == myId;
        // ✅ CRITICAL: ONLY approved (not pending)
        final bool canView = isOwnProfile || !isPrivate || status == 'approved';
        
        print('🧪 PROFILE CHECK:');
        print('isOwn=$isOwnProfile');
        print('isPrivate=$isPrivate');
        print('status=$status');
        print('canView=$canView');
        print('🧪 FINAL CHECK: isPrivate=$isPrivate status=$status canView=$canView');
        
        if (!canView) {
          final username = profile!['username'] as String? ?? 'User';
          final avatarUrl = profile!['profile_photo_url'] as String? ?? '';
          return PrivateProfileView(
            username: username,
            avatarUrl: avatarUrl,
            profileUserId: effectiveProfileId!,
            onFollowStatusChanged: () {
              _loadEverything();
            },
          );
        }

        print('✅ SHOWING PUBLIC POSTS - canView is TRUE');
        final username = profile!['username'] as String? ?? 'Unknown';

        return Scaffold(
          appBar: AppBar(
            title: Text(username),
            actions: isMyProfile
                ? [
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert),
                      onSelected: (value) {
                        if (value == 'settings') {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const SettingsScreen(),
                            ),
                          );
                        } else if (value == 'logout') {
                          _logout();
                        }
                      },
                      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                        const PopupMenuItem<String>(
                          value: 'settings',
                          child: Row(
                            children: [
                              Icon(Icons.settings_outlined, size: 20),
                              SizedBox(width: 12),
                              Text('Settings'),
                            ],
                          ),
                        ),
                        const PopupMenuDivider(),
                        const PopupMenuItem<String>(
                          value: 'logout',
                          child: Row(
                            children: [
                              Icon(Icons.logout, size: 20, color: Colors.red),
                              SizedBox(width: 12),
                              Text('Logout', style: TextStyle(color: Colors.red)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ]
                : null,
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              await _loadEverything();
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProfileHeader(
                    username: profile!['username'] as String? ?? 'Unknown',
                    photo: profile!['profile_photo_url'] as String? ?? '',
                    coverPhoto: profile!['cover_photo_url'] as String? ?? '',
                    bio: profile!['bio'] as String? ?? '',
                    posts: postsCount,
                    followers: isMyProfile ? ref.watch(myProfileProvider).followers : followersCount,
                    following: isMyProfile ? ref.watch(myProfileProvider).following : followingCount,
                    isMe: isMyProfile,
                    isFollowing: _isFollowing,
                    isActionLoading: _isFollowButtonLoading,
                    isCoverUploading: _isCoverUploading,
                    onEditCover: isMyProfile ? _showCoverPhotoOptions : null,
                    onAction: () async {
                      if (isMyProfile) {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const EditProfileScreen(),
                          ),
                        );
                        if (mounted) {
                          _loadEverything();
                        }
                      } else {
                        // Toggle follow
                        final wasFollowing = _isFollowing;
                        setState(() {
                          _isFollowing = !_isFollowing;
                          _isFollowButtonLoading = true;
                        });

                        HapticFeedback.lightImpact();

                        try {
                          if (wasFollowing) {
                            await _searchService.unfollowUser(effectiveProfileId!);
                            await reloadProfile();
                          } else {
                            await _searchService.followUser(effectiveProfileId!);
                          }

                          if (!mounted) return;

                          await Future.delayed(const Duration(milliseconds: 500));
                          await _loadFollowStats();
                          await _loadFollowStatus();

                          setState(() {
                            _isFollowButtonLoading = false;
                          });

                          final action = wasFollowing ? 'Unfollowed' : 'Following';
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(action),
                              duration: const Duration(seconds: 1),
                            ),
                          );
                        } catch (e) {
                          if (!mounted) return;

                          setState(() {
                            _isFollowing = wasFollowing;
                            _isFollowButtonLoading = false;
                          });

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Error: $e'),
                            ),
                          );
                        }
                      }
                    },
                  ),
                  _buildTabs(),
                  const SizedBox(height: 80), // Bottom padding
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
