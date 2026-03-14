import 'package:flutter/material.dart';
import '../../core/widgets/app_image.dart';
import '../../core/theme/indiagram_theme.dart';

/// 🌐 Web-safe reel placeholder
/// Shows thumbnail + "Watch on mobile app" message
/// Prevents video initialization crashes on web
class ReelWebPlaceholder extends StatelessWidget {
  final String thumbnailUrl;
  final String? authorName;
  final String? caption;

  const ReelWebPlaceholder({super.key, 
    required this.thumbnailUrl,
    this.authorName,
    this.caption,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Thumbnail background
        AppImage(
          url: thumbnailUrl,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          memCacheHeight: 800, // 👈 reduce memory
          errorWidget: Container(
            color: IndiagramTheme.background,
            child: const Center(
              child: Icon(
                Icons.image_not_supported,
                color: IndiagramTheme.overlayWhite54,
                size: 48,
              ),
            ),
          ),
        ),
        // Dark overlay for better contrast
        Container(
          color: IndiagramTheme.neutralBlack.withOpacity(0.35),
        ),
        // Center content
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.play_circle_fill,
              color: IndiagramTheme.textMain,
              size: 64,
            ),
            SizedBox(height: 12),
            Text(
              'Watch on mobile app',
              style: TextStyle(
                color: IndiagramTheme.textMain,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ],
    );
  }
}
