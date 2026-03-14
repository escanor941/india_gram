import 'package:flutter/material.dart';
import '../../../core/theme/indiagram_theme.dart';
import '../../../core/widgets/app_image.dart';

class ProfileHeader extends StatelessWidget {
  final String username;
  final String photo;
  final String coverPhoto;
  final String bio;
  final int posts;
  final int followers;
  final int following;
  final bool isMe;
  final bool isFollowing;
  final bool isActionLoading;
  final bool isCoverUploading;
  final VoidCallback onAction;
  final VoidCallback? onEditCover;

  const ProfileHeader({
    super.key,
    required this.username,
    required this.photo,
    required this.coverPhoto,
    required this.bio,
    required this.posts,
    required this.followers,
    required this.following,
    required this.isMe,
    this.isFollowing = false,
    this.isActionLoading = false,
    this.isCoverUploading = false,
    required this.onAction,
    this.onEditCover,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Top Cover Area (custom image or gradient fallback)
        SizedBox(
          height: 140,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (coverPhoto.trim().isNotEmpty)
                AppImage(
                  url: coverPhoto,
                  fit: BoxFit.cover,
                )
              else
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFF3B1D5A),
                        Color(0xFF090013),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              Container(
                color: IndiagramTheme.neutralBlack.withOpacity(0.25),
              ),
              if (isMe && onEditCover != null)
                Positioned(
                  right: 12,
                  bottom: 10,
                  child: InkWell(
                    onTap: onEditCover,
                    borderRadius: BorderRadius.circular(22),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: IndiagramTheme.neutralBlack.withOpacity(0.55),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: IndiagramTheme.overlayWhite30,
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (isCoverUploading)
                            const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation<Color>(IndiagramTheme.textMain),
                              ),
                            )
                          else
                            const Icon(
                              Icons.photo_camera_outlined,
                              size: 16,
                              color: IndiagramTheme.textMain,
                            ),
                          const SizedBox(width: 6),
                          Text(
                            coverPhoto.trim().isEmpty ? 'Add Cover' : 'Edit Cover',
                            style: const TextStyle(
                              color: IndiagramTheme.textMain,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),

        Transform.translate(
          offset: const Offset(0, -56),
          child: Column(
            children: [
              // Avatar Ring
              _Avatar(photo: photo),

              const SizedBox(height: 8),

              Text(
                username,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                bio,
                style: const TextStyle(
                  color: IndiagramTheme.textSoft,
                  fontSize: 13,
                ),
              ),

              const SizedBox(height: 16),

              _Stats(
                posts: posts,
                followers: followers,
                following: following,
              ),

              const SizedBox(height: 16),

              _ActionButton(
                isMe: isMe,
                isFollowing: isFollowing,
                isLoading: isActionLoading,
                onTap: onAction,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// Avatar Ring (Royal Style)
class _Avatar extends StatelessWidget {
  final String photo;

  const _Avatar({required this.photo});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            Color(0xFF3B1D5A), // purple
            Color(0xFFFFB703), // saffron
            Color(0xFF2EC4B6), // teal
          ],
        ),
      ),
      child: AppImage(
        url: photo,
        width: 90,
        height: 90,
        borderRadius: BorderRadius.circular(45),
      ),
    );
  }
}

// Stats Row
class _Stats extends StatelessWidget {
  final int posts;
  final int followers;
  final int following;

  const _Stats({
    required this.posts,
    required this.followers,
    required this.following,
  });

  Widget _item(String label, int value) {
    return Column(
      children: [
        Text(
          value.toString(),
          style: const TextStyle(
            color: IndiagramTheme.saffron,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            color: IndiagramTheme.textSoft,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _item('Posts', posts),
        _item('Followers', followers),
        _item('Following', following),
      ],
    );
  }
}

// Follow / Edit Button
class _ActionButton extends StatelessWidget {
  final bool isMe;
  final bool isFollowing;
  final bool isLoading;
  final VoidCallback onTap;

  const _ActionButton({
    required this.isMe,
    required this.isFollowing,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: isLoading ? null : onTap,
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(160, 40),
      ),
      child: isLoading
          ? const SizedBox(
              height: 18,
              width: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Text(
              isMe ? 'Edit Profile' : (isFollowing ? 'Unfollow' : 'Follow'),
            ),
    );
  }
}
