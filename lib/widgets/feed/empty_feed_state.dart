import 'package:flutter/material.dart';
import '../../utils/constants.dart';

/// Empty feed state widget - shown when user has no posts to view
/// 
/// Displays when:
/// - User doesn't follow anyone yet
/// - Followed users have no posts
/// - This is a brand new account
class EmptyFeedState extends StatelessWidget {
  final VoidCallback onExplorePressed;
  final VoidCallback onCreatePressed;

  const EmptyFeedState({
    super.key,
    required this.onExplorePressed,
    required this.onCreatePressed,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.paddingMedium),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Icon
              Container(
                width: 100,
                height: 100,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppConstants.surfaceColor,
                ),
                child: const Icon(
                  Icons.person_add_outlined,
                  size: 48,
                  color: AppConstants.textSecondaryColor,
                ),
              ),
              const SizedBox(height: 24),

              // Title
              const Text(
                'Welcome to India-Gram!',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppConstants.textPrimaryColor,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),

              // Subtitle
              const Text(
                'Your feed is empty because you haven\'t followed anyone yet.',
                style: TextStyle(
                  fontSize: 14,
                  color: AppConstants.textSecondaryColor,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),

              const Text(
                'Follow creators to see their posts, or create your own!',
                style: TextStyle(
                  fontSize: 14,
                  color: AppConstants.textSecondaryColor,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),

              // Explore Users Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: onExplorePressed,
                  icon: const Icon(Icons.explore_outlined),
                  label: const Text('Explore Users'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppConstants.primaryColor,
                    foregroundColor: AppConstants.textPrimaryColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Create Post Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: onCreatePressed,
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: const Text('Create Your First Post'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppConstants.primaryColor,
                    side: const BorderSide(
                      color: AppConstants.primaryColor,
                      width: 1.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),

              // Tip
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppConstants.surfaceColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppConstants.dividerColor,
                    width: 1,
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.lightbulb_outline,
                      color: Colors.amber,
                      size: 20,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Pro tip: Follow accounts in the Explore tab to discover content you love.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppConstants.textSecondaryColor,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
