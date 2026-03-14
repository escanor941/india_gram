import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/animation/micro_animations.dart';
import '../../models/user_model.dart';
import '../../models/profile_model.dart';
import '../../core/theme/indiagram_theme.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';
import '../../services/follow_service_v2.dart';
import '../../screens/profile/edit_profile_screen.dart';

class ProfileHeader extends ConsumerStatefulWidget {
  final UserModel user;
  final bool isCurrentUser;

  const ProfileHeader({
    super.key,
    required this.user,
    this.isCurrentUser = true,
  });

  @override
  ConsumerState<ProfileHeader> createState() => _ProfileHeaderState();
}

class _ProfileHeaderState extends ConsumerState<ProfileHeader> {
  final FollowServiceV2 _followService = FollowServiceV2();
  String? _followStatus; // null (no relation) | 'pending' (request sent) | 'approved' (following)
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (!widget.isCurrentUser) {
      _checkFollowStatus();
    }
  }

  @override
  void didUpdateWidget(ProfileHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.id != widget.user.id && !widget.isCurrentUser) {
      _checkFollowStatus();
    }
  }

  Future<void> _checkFollowStatus() async {
    try {
      final status = await _followService.getFollowStatus(widget.user.id);
      if (mounted) {
        setState(() {
          _followStatus = status;
        });
      }
    } catch (e) {
      // Handle error silently
    }
  }

  Future<void> _toggleFollow() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // If already following or pending, unfollow/cancel
      if (_followStatus != null) {
        print('🔴 UNFOLLOWING: $_followStatus → deleting row');
        await _followService.unfollowUser(widget.user.id);
        print('✅ Unfollow succeeded');
        
        print('🔄 Rechecking follow status...');
        // Refresh from DB to ensure state is correct
        await _checkFollowStatus();
        print('✅ Follow status updated: $_followStatus');
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Unfollowed ${widget.user.username}'),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } else {
        print('🔵 FOLLOWING: sending follow request');
        // Send follow request or instant follow (privacy handled internally)
        await _followService.followUser(widget.user.id);
        await _checkFollowStatus();
        print('✅ Follow status updated');
      }
    } catch (e) {
      print('❌ Error toggling follow: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// Build follow button based on follow status
  /// status: null (no relation) | 'pending' (request sent) | 'approved' (following)
  Widget _buildFollowButton() {
    switch (_followStatus) {
      case null:
        // Show "Follow" button
        return ElevatedButton(
          onPressed: _isLoading ? null : _toggleFollow,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppConstants.primaryColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(vertical: 8),
          ),
          child: _isLoading
              ? const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: IndiagramTheme.textMain,
                  ),
                )
              : const Text(
                  'Follow',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
        );

      case 'pending':
        // Show "Cancel Request" button
        return OutlinedButton(
          onPressed: _isLoading ? null : _toggleFollow,
          style: OutlinedButton.styleFrom(
            side: const BorderSide(
              color: Colors.red,
              width: 1.5,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(vertical: 8),
          ),
          child: _isLoading
              ? const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(Colors.red),
                  ),
                )
              : const Text(
                  'Cancel Request',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: Colors.red,
                  ),
                ),
        );

      case 'approved':
        // Show "Following" button with unfollow option
        return ElevatedButton(
          onPressed: _isLoading ? null : _toggleFollow,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppConstants.surfaceColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(vertical: 8),
          ),
          child: _isLoading
              ? const SizedBox(
                  height: 16,
                  width: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: IndiagramTheme.textMain,
                  ),
                )
              : const Text(
                  'Following',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
        );

      default:
        // Default: show Follow button (shouldn't reach here for non-current users)
        return ElevatedButton(
          onPressed: _isLoading ? null : _toggleFollow,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppConstants.primaryColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: const EdgeInsets.symmetric(vertical: 8),
          ),
          child: const Text(
            'Follow',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        );
    }
  }

  void _shareProfile(String username) {
    final url = 'https://indiagram.app/u/$username';
    Share.share(
      'Check out my India-Gram profile:\n$url',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppConstants.paddingMedium),
      child: Column(
        children: [
          // Profile Picture and Stats
          Row(
            children: [
              // Profile Picture
              Container(
                width: AppConstants.avatarSizeLarge,
                height: AppConstants.avatarSizeLarge,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppConstants.primaryGradient,
                  border: Border.all(
                    color: Colors.transparent,
                    width: 2,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: CircleAvatar(
                    radius: AppConstants.avatarSizeLarge / 2 - 3,
                    backgroundImage: NetworkImage(widget.user.profileImageUrl),
                    onBackgroundImageError: (_, __) {},
                    child: Container(
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppConstants.surfaceColor,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 24),

              // Stats
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    const _StatColumn(
                      label: AppStrings.posts,
                      value: 12,
                    ),
                    _StatColumn(
                      label: AppStrings.followers,
                      value: widget.user.followersCount,
                    ),
                    _StatColumn(
                      label: AppStrings.followingLabel,
                      value: widget.user.followingCount,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Name and Bio
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.max,
                children: [
                  Text(
                    widget.user.displayName,
                    textAlign: TextAlign.left,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  if (widget.user.isVerified) ...[
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.verified,
                      color: Colors.blue,
                      size: 16,
                    ),
                  ],
                ],
              ),
              if (widget.user.bio.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  widget.user.bio,
                  textAlign: TextAlign.left,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),

          // Follow/Following or Edit Profile Button
          if (widget.isCurrentUser)
            // Edit Profile + Share Profile Buttons for current user
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EditProfileScreen(),
                        ),
                      );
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
                    onPressed: () => _shareProfile(widget.user.username),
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
          else
            // Follow/Following Button for other users
            SizedBox(
              width: double.infinity,
              child: _buildFollowButton(),
            ),
        ],
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String label;
  final int value;

  const _StatColumn({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TweenAnimationBuilder<int>(
          tween: IntTween(begin: 0, end: value),
          duration: MicroAnimations.slow,
          curve: MicroAnimations.emphasizedCurve,
          builder: (context, animatedValue, _) {
            return Text(
              Helpers.formatNumber(animatedValue),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            );
          },
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: AppConstants.textSecondaryColor,
          ),
        ),
      ],
    );
  }
}

/// Profile header widget that uses the Profile model (for current user)
class ProfileHeaderFromProfile extends ConsumerWidget {
  final Profile profile;

  const ProfileHeaderFromProfile({
    super.key,
    required this.profile,
  });

  void _shareProfileFromProfile(String username) {
    final url = 'https://indiagram.app/u/$username';
    Share.share(
      'Check out my India-Gram profile:\n$url',
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.all(AppConstants.paddingMedium),
      child: Column(
        children: [
          // Profile Picture and Stats
          Row(
            children: [
              // Profile Picture
              Container(
                width: AppConstants.avatarSizeLarge,
                height: AppConstants.avatarSizeLarge,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppConstants.primaryGradient,
                  border: Border.all(
                    color: Colors.transparent,
                    width: 2,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(3),
                  child: CircleAvatar(
                    radius: AppConstants.avatarSizeLarge / 2 - 3,
                    backgroundColor: AppConstants.surfaceColor,
                    backgroundImage: profile.avatarUrl != null
                        ? NetworkImage(profile.avatarUrl!)
                        : null,
                    child: profile.avatarUrl == null
                        ? Text(
                            profile.username[0].toUpperCase(),
                            style: const TextStyle(
                              fontSize: 24,
                              color: IndiagramTheme.textMain,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        : null,
                  ),
                ),
              ),
              const SizedBox(width: 24),

              // Stats
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    const _StatColumn(
                      label: AppStrings.posts,
                      value: 12,
                    ),
                    _StatColumn(
                      label: AppStrings.followers,
                      value: profile.followersCount,
                    ),
                    _StatColumn(
                      label: AppStrings.following,
                      value: profile.followingCount,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // User Info
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Name
              if (profile.fullName != null && profile.fullName!.isNotEmpty)
                Text(
                  profile.fullName!,
                  textAlign: TextAlign.left,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),

              // Username
              Text(
                '@${profile.username}',
                textAlign: TextAlign.left,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppConstants.textSecondaryColor,
                ),
              ),
              const SizedBox(height: 8),

              // Bio
              if (profile.bio != null && profile.bio!.isNotEmpty)
                Text(
                  profile.bio!,
                  textAlign: TextAlign.left,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppConstants.textPrimaryColor,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),

          // Edit Profile + Share Profile Buttons (for current user)
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const EditProfileScreen(),
                      ),
                    );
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
                  onPressed: () => _shareProfileFromProfile(profile.username),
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
          ),
        ],
      ),
    );
  }
}
