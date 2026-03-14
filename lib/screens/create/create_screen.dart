import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../utils/constants.dart';
import 'media_selection_screen.dart';

class CreateScreen extends ConsumerStatefulWidget {
  const CreateScreen({super.key});

  @override
  ConsumerState<CreateScreen> createState() => _CreateScreenState();
}

class _CreateScreenState extends ConsumerState<CreateScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Camera Icon
            Container(
              padding: const EdgeInsets.all(32),
              decoration: const BoxDecoration(
                gradient: AppConstants.primaryGradient,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.videocam,
                size: 64,
                color: AppConstants.textPrimaryColor,
              ),
            ),
            const SizedBox(height: 32),

            // Title
            Text(
              'Create Your Reel',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 16),

            // Description
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 48),
              child: Text(
                'Share your moments with the world',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppConstants.textSecondaryColor,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(height: 48),

            // Create Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 48),
              child: ElevatedButton(
                onPressed: () => _startCreating(context),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.borderRadius),
                  ),
                ),
                child: const Text(
                  'Start Creating',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Tips
            TextButton.icon(
              onPressed: () {
                _showTipsDialog(context);
              },
              icon: const Icon(Icons.lightbulb_outline),
              label: const Text('View Tips'),
            ),
          ],
        ),
      ),
    );
  }

  /// 🎯 START CREATING - Navigate to media selection
  Future<void> _startCreating(BuildContext context) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (context) => const MediaSelectionScreen(),
      ),
    );
    // When user returns, PostStore is already updated!
    // No need to do anything here.
  }

  void _showTipsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppConstants.surfaceColor,
          title: const Text('Content Tips'),
          content: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _TipItem(
                icon: Icons.videocam,
                text: 'Keep videos under 60 seconds',
              ),
              _TipItem(
                icon: Icons.aspect_ratio,
                text: 'Use vertical format (9:16)',
              ),
              _TipItem(
                icon: Icons.music_note,
                text: 'Add trending audio',
              ),
              _TipItem(
                icon: Icons.tag,
                text: 'Use relevant hashtags',
              ),
              _TipItem(
                icon: Icons.light_mode,
                text: 'Good lighting is key',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Got it!'),
            ),
          ],
        );
      },
    );
  }
}

class _TipItem extends StatelessWidget {
  final IconData icon;
  final String text;

  const _TipItem({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: AppConstants.primaryColor,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
