import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/indiagram_theme.dart';

/// India-Gram Stories Bar
class IndiaGramStoriesBar extends ConsumerWidget {
  final List<String> stories;
  final VoidCallback onAddStoryPressed;

  const IndiaGramStoriesBar({
    super.key,
    required this.stories,
    required this.onAddStoryPressed,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      color: IndiagramTheme.background,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            // Add Story Button
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: GestureDetector(
                onTap: onAddStoryPressed,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: IndiagramTheme.textSoft, width: 2),
                      ),
                      child: const Icon(
                        Icons.add,
                        color: IndiagramTheme.textMain,
                        size: 28,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Your story',
                      style: TextStyle(
                        color: IndiagramTheme.textMain,
                        fontSize: 11,
                      ),
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ),
            // Story Items
            ...List.generate(
              stories.length,
              (index) => Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: IndiagramTheme.purple,
                          width: 2,
                        ),
                        image: DecorationImage(
                          image: NetworkImage(stories[index]),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    SizedBox(
                      width: 60,
                      child: Text(
                        'User ${index + 1}',
                        style: const TextStyle(
                          color: IndiagramTheme.textMain,
                          fontSize: 11,
                        ),
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
