import 'package:flutter/material.dart';
import '../core/theme/indiagram_theme.dart';
import '../utils/constants.dart';
import '../services/user_search_service.dart';
import './profile/profile_screen.dart' show ProfileScreen;

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _searchController = TextEditingController();
  final _searchService = UserSearchService();
  
  // State variables
  List<Map<String, dynamic>> _searchResults = [];
  bool _isSearching = false;  // True when user has typed something
  bool _isLoading = false;    // True while fetching from Supabase
  String? _errorMessage;
  String? _currentUserId;     // Current user's ID
  final Map<String, bool> _followingLoading = {}; // Track loading state per follow button

  @override
  void initState() {
    super.initState();
    _initializeCurrentUser();
  }

  Future<void> _initializeCurrentUser() async {
    try {
      final session = _searchService.client.auth.currentSession;
      if (session != null) {
        setState(() {
          _currentUserId = session.user.id;
        });
      }
    } catch (e) {
      // Silent fail - user will see errors in UI
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _isSearching = false;
        _searchResults = [];
        _errorMessage = null;
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await _searchService.searchUsers(query);

      // Enrich results with follow status from current user -> target user
      // follow_status: null | 'pending' | 'approved'
      if (_currentUserId != null && results.isNotEmpty) {
        final ids = results
            .map((u) => u['id'])
            .whereType<String>()
            .where((id) => id != _currentUserId)
            .toList();

        if (ids.isNotEmpty) {
          final follows = await _searchService.client
              .from('followers')
              .select('following_id, status')
              .eq('follower_id', _currentUserId!)
              .inFilter('following_id', ids);

          final statusById = <String, String>{};
          for (final row in (follows as List)) {
            final followingId = row['following_id'] as String?;
            final status = row['status'] as String?;
            if (followingId != null && status != null) {
              statusById[followingId] = status;
            }
          }

          for (final user in results) {
            final id = user['id'] as String?;
            final status = id == null ? null : statusById[id];
            user['follow_status'] = status;
            user['is_following'] = status == 'approved';
          }
        }
      }
      
      if (!mounted) return;
      
      setState(() {
        _searchResults = results;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString();
        _searchResults = [];
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppConstants.backgroundColor,
        elevation: 0,
        title: const Text(
          'Explore',
          style: TextStyle(
            color: AppConstants.textPrimaryColor,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          // ✅ MINIMAL TEXTFIELD - No blockers, fully interactive
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              onChanged: _performSearch,
              // NO: enabled, readOnly, obscureText flags
              // NO: IgnorePointer, AbsorbPointer wrappers
              decoration: InputDecoration(
                hintText: 'Search username',
                hintStyle: const TextStyle(color: AppConstants.textSecondaryColor),
                filled: true,
                fillColor: AppConstants.surfaceColor,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppConstants.primaryColor, width: 2),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                prefixIcon: const Icon(Icons.search, color: AppConstants.textSecondaryColor),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: AppConstants.textSecondaryColor),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _isSearching = false;
                            _searchResults = [];
                            _errorMessage = null;
                          });
                        },
                      )
                    : null,
              ),
              style: const TextStyle(
                color: AppConstants.textPrimaryColor,
                fontSize: 16,
              ),
              cursorColor: AppConstants.primaryColor,
            ),
          ),

          // Main content area - Shows browse or search results
          Expanded(
            child: _isSearching ? _buildSearchResults() : _buildBrowseContent(),
          ),
        ],
      ),
    );
  }

  // ✅ SEARCH RESULTS VIEW - Real Supabase data
  Widget _buildSearchResults() {
    // Loading state
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    // Error state
    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 16),
            const Text(
              'Search error',
              style: TextStyle(
                color: AppConstants.textPrimaryColor,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage!,
              style: const TextStyle(
                color: AppConstants.textSecondaryColor,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    // No results
    if (_searchResults.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_off, size: 48, color: AppConstants.textSecondaryColor),
            SizedBox(height: 16),
            Text(
              'No users found',
              style: TextStyle(
                color: AppConstants.textPrimaryColor,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Try searching for a different username',
              style: TextStyle(
                color: AppConstants.textSecondaryColor,
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    // ✅ REAL RESULTS - From Supabase
    return ListView.builder(
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final user = _searchResults[index];
        final userId = user['id'] as String;
        final username = user['username'] as String? ?? 'Unknown';
        final fullName = user['full_name'] as String?;
        final followersCount = user['followers_count'] as int? ?? 0;
        final isPrivate = user['is_private'] as bool? ?? false;

        // Check if this is current user
        final isOwnProfile = userId == _currentUserId;
        final followStatus = user['follow_status'] as String?; // null | pending | approved
        final isFollowButtonLoading = _followingLoading[userId] ?? false;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: AppConstants.dividerColor,
                width: 0.5,
              ),
            ),
          ),
          child: Row(
            children: [
              // Avatar placeholder
              Container(
                width: 50,
                height: 50,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppConstants.surfaceColor,
                ),
                child: const Center(
                  child: Icon(
                    Icons.person,
                    color: AppConstants.textSecondaryColor,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // User info - clickable to open profile
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ProfileScreen(profileId: userId),
                      ),
                    );
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Username with lock icon for private accounts
                      Row(
                        children: [
                          Text(
                            username,
                            style: const TextStyle(
                              color: AppConstants.textPrimaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (isPrivate)
                            const Padding(
                              padding: EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.lock,
                                size: 14,
                                color: AppConstants.textSecondaryColor,
                              ),
                            ),
                        ],
                      ),
                      if (fullName != null && fullName.isNotEmpty)
                        Text(
                          fullName,
                          style: const TextStyle(
                            color: AppConstants.textSecondaryColor,
                            fontSize: 12,
                          ),
                        ),
                      Text(
                        '$followersCount followers',
                        style: const TextStyle(
                          color: AppConstants.textSecondaryColor,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Action button - View for own profile, Follow/Unfollow for others
              _buildActionButton(user, isOwnProfile, followStatus, isFollowButtonLoading),
            ],
          ),
        );
      },
    );
  }

  /// Builds the action button based on profile type
  /// Own profile → "View"
  /// Different user + not following → "Follow"
  /// Different user + following → "Unfollow"
  Widget _buildActionButton(Map<String, dynamic> user, bool isOwnProfile, String? followStatus, bool isLoading) {
    final userId = user['id'] as String;

    if (isOwnProfile) {
      // Own profile - show View button
      return ElevatedButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ProfileScreen(profileId: userId),
            ),
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: AppConstants.primaryColor,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
        child: const Text(
          'View',
          style: TextStyle(
            color: IndiagramTheme.textMain,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    }

    final isApproved = followStatus == 'approved';
    final isPending = followStatus == 'pending';

    // Other users - show Follow/Unfollow with toggle logic
    return ElevatedButton(
      onPressed: isLoading
          ? null
          : () async {
              setState(() {
                _followingLoading[userId] = true;
              });

              try {
                if (followStatus != null) {
                  // UNFOLLOW
                  await _searchService.unfollowUser(userId);
                } else {
                  // FOLLOW
                  await _searchService.followUser(userId);
                }

                if (!mounted) return;

                final currentUserId = _currentUserId;
                if (currentUserId == null) {
                  throw Exception('No active session');
                }

                // Refresh follow status from DB (supports pending/approved)
                final statusRow = await _searchService.client
                    .from('followers')
                    .select('status')
                    .eq('follower_id', currentUserId)
                    .eq('following_id', userId)
                    .maybeSingle();

                final newStatus = statusRow?['status'] as String?;

                // Update the state in user object and UI
                setState(() {
                  user['follow_status'] = newStatus;
                  user['is_following'] = newStatus == 'approved';
                  _followingLoading[userId] = false;
                });

                // Show feedback
                final action = followStatus != null
                    ? 'Unfollowed'
                    : (newStatus == 'pending' ? 'Request sent' : 'Following');
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(action),
                    duration: const Duration(seconds: 1),
                  ),
                );
              } catch (e) {
                if (!mounted) return;

                setState(() {
                  _followingLoading[userId] = false;
                });

                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error: $e'),
                  ),
                );
              }
            },
      style: ElevatedButton.styleFrom(
        backgroundColor: (isApproved || isPending) ? IndiagramTheme.neutralGrey : AppConstants.primaryColor,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      child: SizedBox(
        width: 60,
        height: 16,
        child: isLoading
            ? const SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(IndiagramTheme.textMain),
                ),
              )
            : Text(
                isApproved
                    ? 'Unfollow'
                    : isPending
                        ? 'Requested'
                        : 'Follow',
                style: const TextStyle(
                  color: IndiagramTheme.textMain,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }

  // ✅ BROWSE VIEW - Shown when search is empty
  Widget _buildBrowseContent() {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Trending Now',
                  style: TextStyle(
                    color: AppConstants.textPrimaryColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppConstants.surfaceColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(
                        Icons.trending_up,
                        color: AppConstants.primaryColor,
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '#IndiaGramCommunity',
                              style: TextStyle(
                                color: AppConstants.textPrimaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              '2.4K posts today',
                              style: TextStyle(
                                color: AppConstants.textSecondaryColor,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Suggested Creators',
                  style: TextStyle(
                    color: AppConstants.textPrimaryColor,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppConstants.surfaceColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Column(
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.person_add,
                            color: AppConstants.primaryColor,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Discover creators from India Gram community',
                              style: TextStyle(
                                color: AppConstants.textPrimaryColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Search for creators by username above or explore trending hashtags',
                        style: TextStyle(
                          color: AppConstants.textSecondaryColor,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
