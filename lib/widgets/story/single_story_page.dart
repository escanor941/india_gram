import 'package:flutter/material.dart';
import '../../models/story.dart';
import '../../core/widgets/app_image.dart';
import '../../core/theme/indiagram_theme.dart';

/// Displays a single story with header, image/video, and progress bar
class SingleStoryPage extends StatelessWidget {
  final Story story;
  final bool isActive;

  const SingleStoryPage({
    super.key,
    required this.story,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Media (Image or Video)
        Center(
          child: AppImage(
            url: story.mediaUrl,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            memCacheHeight: 1200, // Full-screen story optimization
            errorWidget: Container(
              color: IndiagramTheme.neutralBlack,
              child: const Center(
                child: Icon(
                  Icons.broken_image,
                  color: IndiagramTheme.neutralGrey,
                  size: 48,
                ),
              ),
            ),
          ),
        ),

        // Top gradient overlay
        Container(
          height: 120,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [IndiagramTheme.overlayBlack54, Colors.transparent],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
        ),

        // Header (Avatar + Username)
        Positioned(
          top: 40,
          left: 16,
          right: 16,
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundImage: story.avatarUrl != null && story.avatarUrl!.isNotEmpty
                    ? NetworkImage(story.avatarUrl!)
                    : null,
                backgroundColor: IndiagramTheme.surface,
                child: story.avatarUrl == null || story.avatarUrl!.isEmpty
                    ? const Icon(Icons.person, color: IndiagramTheme.textMain)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      story.username ?? 'Unknown User',
                      style: const TextStyle(
                        color: IndiagramTheme.textMain,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      story.mediaType == 'video' ? '🎬 Video' : '📷 Image',
                      style: const TextStyle(
                        color: IndiagramTheme.overlayWhite70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Progress bar (top)
        Positioned(
          top: 16,
          left: 8,
          right: 8,
          child: LinearProgressIndicator(
            value: isActive ? null : 1.0,
            backgroundColor: IndiagramTheme.overlayWhite24,
            valueColor: const AlwaysStoppedAnimation<Color>(IndiagramTheme.textMain),
            minHeight: 3,
          ),
        ),

        // Tap hint (optional)
        if (isActive)
          Positioned(
            bottom: 20,
            left: 0,
            right: 0,
            child: Center(
              child: Text(
                'Tap left/right • Swipe down to close',
                style: TextStyle(
                  color: IndiagramTheme.textMain.withOpacity(0.6),
                  fontSize: 12,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
