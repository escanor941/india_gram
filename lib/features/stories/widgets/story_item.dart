import 'package:flutter/material.dart';
import '../../../core/theme/indiagram_theme.dart';
import '../../../core/widgets/app_image.dart';

class StoryItem extends StatelessWidget {
  final String image;
  final String name;
  final bool seen;
  final VoidCallback onTap;

  const StoryItem({
    super.key,
    required this.image,
    required this.name,
    required this.seen,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Ring(
              image: image,
              seen: seen,
            ),
            const SizedBox(height: 4),
            SizedBox(
              width: 60,
              child: Text(
                name,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.1,
                  color: IndiagramTheme.textSoft,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Story Ring with Gradient
class _Ring extends StatelessWidget {
  final String image;
  final bool seen;

  const _Ring({
    required this.image,
    required this.seen,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: seen
            ? null
            : const LinearGradient(
                colors: [
                  Color(0xFF3B1D5A), // purple
                  Color(0xFFFFB703), // saffron
                  Color(0xFF2EC4B6), // teal
                ],
              ),
        color: seen ? IndiagramTheme.surface : null,
      ),
      child: AppImage(
        url: image,
        width: 62,
        height: 62,
        borderRadius: BorderRadius.circular(31),
      ),
    );
  }
}
