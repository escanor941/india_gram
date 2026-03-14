import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../utils/constants.dart';
import '../providers/people_to_follow_provider.dart';

class PeopleToFollowScreen extends ConsumerWidget {
  const PeopleToFollowScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final peopleAsync = ref.watch(peopleToFollowProvider);

    return Scaffold(
      backgroundColor: AppConstants.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppConstants.backgroundColor,
        elevation: 0,
        title: const Text(
          'People to Follow',
          style: TextStyle(
            color: AppConstants.textPrimaryColor,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
      ),
      body: peopleAsync.when(
        // ✅ LOADING STATE
        loading: () => const Center(
          child: CircularProgressIndicator(),
        ),

        // ✅ ERROR STATE
        error: (error, stackTrace) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: Colors.red,
              ),
              const SizedBox(height: 16),
              const Text(
                'Failed to load people',
                style: TextStyle(
                  color: AppConstants.textPrimaryColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  error.toString(),
                  style: const TextStyle(
                    color: AppConstants.textSecondaryColor,
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () {
                  ref.invalidate(peopleToFollowProvider);
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppConstants.primaryColor,
                ),
              ),
            ],
          ),
        ),

        // ✅ SUCCESS STATE
        data: (people) {
          // Empty state
          if (people.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.person_off,
                    size: 48,
                    color: AppConstants.textSecondaryColor,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'No more people to follow',
                    style: TextStyle(
                      color: AppConstants.textPrimaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'You\'re following everyone or no one is available',
                    style: TextStyle(
                      color: AppConstants.textSecondaryColor,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            );
          }

          // List of people
          return ListView.builder(
            itemCount: people.length,
            itemBuilder: (context, index) {
              final person = people[index];
              final userId = person['id'] as String;
              final username = person['username'] as String? ?? 'Unknown';
              final fullName = person['full_name'] as String?;
              final bio = person['bio'] as String?;
              final followersCount = person['followers_count'] as int? ?? 0;

              return _PersonCard(
                userId: userId,
                username: username,
                fullName: fullName,
                bio: bio,
                followersCount: followersCount,
              );
            },
          );
        },
      ),
    );
  }
}

/// Individual person card with follow button
class _PersonCard extends ConsumerStatefulWidget {
  final String userId;
  final String username;
  final String? fullName;
  final String? bio;
  final int followersCount;

  const _PersonCard({
    required this.userId,
    required this.username,
    required this.fullName,
    required this.bio,
    required this.followersCount,
  });

  @override
  ConsumerState<_PersonCard> createState() => _PersonCardState();
}

class _PersonCardState extends ConsumerState<_PersonCard> {
  late bool _isFollowing = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _checkFollowStatus();
  }

  Future<void> _checkFollowStatus() async {
    final service = ref.read(peopleToFollowServiceProvider);
    final isFollowing = await service.isFollowing(widget.userId);
    if (mounted) {
      setState(() {
        _isFollowing = isFollowing;
      });
    }
  }

  Future<void> _toggleFollow() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final service = ref.read(peopleToFollowServiceProvider);

      if (_isFollowing) {
        await service.unfollowUser(widget.userId);
      } else {
        await service.followUser(widget.userId);
      }

      if (mounted) {
        setState(() {
          _isFollowing = !_isFollowing;
          _isLoading = false;
        });

        // Show confirmation
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isFollowing
                  ? 'Now following ${widget.username}'
                  : 'Unfollowed ${widget.username}',
            ),
            duration: const Duration(seconds: 1),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${e.toString()}'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: AppConstants.surfaceColor,
            ),
            child: const Center(
              child: Icon(
                Icons.person,
                color: AppConstants.textSecondaryColor,
                size: 28,
              ),
            ),
          ),
          const SizedBox(width: 12),

          // User info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Username
                Text(
                  widget.username,
                  style: const TextStyle(
                    color: AppConstants.textPrimaryColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),

                // Full name
                if (widget.fullName != null && widget.fullName!.isNotEmpty)
                  Text(
                    widget.fullName!,
                    style: const TextStyle(
                      color: AppConstants.textSecondaryColor,
                      fontSize: 13,
                    ),
                  ),

                // Bio
                if (widget.bio != null && widget.bio!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      widget.bio!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppConstants.textSecondaryColor,
                        fontSize: 12,
                      ),
                    ),
                  ),

                // Followers count
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '${widget.followersCount} followers',
                    style: const TextStyle(
                      color: AppConstants.textSecondaryColor,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          // Follow/Unfollow button
          SizedBox(
            width: 90,
            height: 36,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _toggleFollow,
              style: ElevatedButton.styleFrom(
                backgroundColor: _isFollowing
                    ? AppConstants.surfaceColor
                    : AppConstants.primaryColor,
                disabledBackgroundColor: AppConstants.surfaceColor,
                padding: EdgeInsets.zero,
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppConstants.textPrimaryColor,
                        ),
                      ),
                    )
                  : Text(
                      _isFollowing ? 'Following' : 'Follow',
                      style: const TextStyle(
                        color: AppConstants.textPrimaryColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
