import 'package:flutter/material.dart';
import '../config/supabase_config.dart';
import '../widgets/follow/follow_button.dart';
import 'profile/profile_screen.dart' show ProfileScreen;
import '../core/theme/indiagram_theme.dart';

class FollowersScreen extends StatefulWidget {
  final String profileId;
  final bool isFollowers; // true = followers, false = following

  const FollowersScreen({
    super.key,
    required this.profileId,
    required this.isFollowers,
  });

  @override
  State<FollowersScreen> createState() => _FollowersScreenState();
}

class _FollowersScreenState extends State<FollowersScreen> {
  late Future<List<Map<String, dynamic>>> _future;

  @override
  void initState() {
    super.initState();
    _future = fetchUsers();
  }

  Future<List<Map<String, dynamic>>> fetchUsers() async {
    try {
      debugPrint('📍 FETCH START: ${widget.isFollowers ? "followers" : "following"}');
      final supabase = SupabaseConfig.client;
      
      final response = await supabase
          .from('followers')
          .select(
            widget.isFollowers
                ? 'follower:profiles!followers_follower_id_fkey(id, username, profile_photo_url, full_name)'
                : 'following:profiles!followers_following_id_fkey(id, username, profile_photo_url, full_name)',
          )
          .eq(
            widget.isFollowers ? 'following_id' : 'follower_id',
            widget.profileId,
          );

      // Extract the nested profile data
      final result = response
          .map<Map<String, dynamic>>((e) {
            final profileKey = widget.isFollowers ? 'follower' : 'following';
            return e[profileKey] as Map<String, dynamic>;
          })
          .toList();
      
      debugPrint('✅ FETCH DONE: ${result.length} users');
      return result;
    } catch (e) {
      debugPrint('❌ FETCH ERROR: $e');
      throw Exception('Failed to fetch users: $e');
    }
  }

  Future<void> _retry() async {
    setState(() {
      _future = fetchUsers();
    });
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('🔨 FOLLOWERS BUILD - ${widget.isFollowers ? "followers" : "following"}');
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isFollowers ? 'Followers' : 'Following'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _future,
        builder: (context, snapshot) {
          debugPrint('📊 SNAPSHOT: state=${snapshot.connectionState}, hasData=${snapshot.hasData}, hasError=${snapshot.hasError}');
          
          // 🟡 LOADING STATE (Instagram-style skeleton)
          if (snapshot.connectionState == ConnectionState.waiting) {
            debugPrint('⏳ LOADING');
            return ListView.builder(
              itemCount: 8,
              itemBuilder: (_, __) => const _SkeletonTile(),
            );
          }

          // 🔴 ERROR STATE (USER CAN RECOVER)
          if (snapshot.hasError) {
            debugPrint('❌ ERROR: ${snapshot.error}');
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 16),
                  const Text(
                    'Could not load users',
                    style: TextStyle(
                      color: IndiagramTheme.textMain,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _retry,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          // 📭 EMPTY STATE (NO MORE BLACK SCREEN)
          final users = snapshot.data ?? [];

          if (users.isEmpty) {
            debugPrint('📭 EMPTY');
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.people_outline,
                    size: 48,
                    color: IndiagramTheme.textSoft,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.isFollowers
                        ? 'No followers yet'
                        : 'Not following anyone',
                    style: const TextStyle(
                      color: IndiagramTheme.textSoft,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            );
          }

          // ✅ DATA STATE (INSTAGRAM-LIKE LIST)
          debugPrint('✅ DATA: ${users.length} users');
          return ListView.separated(
            itemCount: users.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final user = users[index];
              final userId = user['id'] as String;
              final username = user['username'] as String;
              final avatarUrl = user['profile_photo_url'] as String?;
              final displayName = user['full_name'] as String? ?? '';

              return ListTile(
                leading: CircleAvatar(
                  radius: 22,
                  backgroundColor: IndiagramTheme.surface,
                  backgroundImage: avatarUrl != null && avatarUrl.isNotEmpty
                      ? NetworkImage(avatarUrl)
                      : null,
                  child: avatarUrl == null || avatarUrl.isEmpty
                      ? const Icon(Icons.person)
                      : null,
                ),
                title: Text(
                  username,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle:
                    displayName.isNotEmpty ? Text(displayName) : null,
                trailing: FollowButton(
                  userId: userId,
                  isOwnProfile: false,
                ),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ProfileScreen(profileId: userId),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

// 4️⃣ SKELETON TILE (THIS IS WHAT MAKES IT FEEL PREMIUM)
class _SkeletonTile extends StatelessWidget {
  const _SkeletonTile();

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: const CircleAvatar(
        radius: 22,
        backgroundColor: IndiagramTheme.surface,
      ),
      title: Container(
        height: 12,
        width: 120,
        decoration: BoxDecoration(
          color: IndiagramTheme.surface,
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      trailing: Container(
        height: 28,
        width: 72,
        decoration: BoxDecoration(
          color: IndiagramTheme.surface,
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
  }
}

// For backwards compatibility, keep old name as alias
class FollowersListScreen extends FollowersScreen {
  const FollowersListScreen({
    super.key,
    required String userId,
    required String type,
    String? title,
  }) : super(
    profileId: userId,
    isFollowers: type == 'followers',
  );


}
