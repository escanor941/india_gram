import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/user_model.dart';
import '../../providers/user_provider.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';

class CreatorCard extends ConsumerWidget {
  final UserModel user;

  const CreatorCard({
    super.key,
    required this.user,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFollowing = ref.watch(followProvider.notifier).isFollowing(user.id);

    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingMedium,
        vertical: 8,
      ),
      padding: const EdgeInsets.all(AppConstants.paddingMedium),
      decoration: BoxDecoration(
        color: AppConstants.surfaceColor,
        borderRadius: BorderRadius.circular(AppConstants.borderRadius),
      ),
      child: Row(
        children: [
          // Profile Image
          GestureDetector(
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Navigate to ${user.username}\'s profile'),
                  duration: const Duration(seconds: 1),
                ),
              );
            },
            child: CircleAvatar(
              radius: 28,
              backgroundImage: NetworkImage(user.profileImageUrl),
              onBackgroundImageError: (_, __) {},
              child: Container(
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppConstants.cardColor,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // User Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        user.username,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (user.isVerified) ...[
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.verified,
                        color: Colors.blue,
                        size: 16,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  user.displayName,
                  style: const TextStyle(
                    color: AppConstants.textSecondaryColor,
                    fontSize: 13,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${Helpers.formatNumber(user.followersCount)} followers',
                  style: const TextStyle(
                    color: AppConstants.textSecondaryColor,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          // Follow Button
          ElevatedButton(
            onPressed: () {
              ref.read(followProvider.notifier).toggleFollow(user.id);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: isFollowing
                  ? AppConstants.surfaceColor
                  : AppConstants.primaryColor,
                foregroundColor: AppConstants.textPrimaryColor,
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 8,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: isFollowing
                    ? const BorderSide(
                        color: AppConstants.dividerColor,
                        width: 1,
                      )
                    : BorderSide.none,
              ),
              elevation: 0,
            ),
            child: Text(
              isFollowing ? AppStrings.following : AppStrings.follow,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
