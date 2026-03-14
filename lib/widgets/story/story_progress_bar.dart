import 'package:flutter/material.dart';
import '../../core/theme/indiagram_theme.dart';

/// Instagram-style story progress bars (top of screen)
class StoryProgressBar extends StatelessWidget {
  final int count;
  final int current;
  final double progress;

  const StoryProgressBar({
    super.key,
    required this.count,
    required this.current,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(count, (index) {
        double value = 0;
        if (index < current) {
          value = 1; // Completed
        } else if (index == current) {
          value = progress; // Current
        }

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: value,
                minHeight: 2,
                backgroundColor: IndiagramTheme.textSoft.withOpacity(.35),
                valueColor: const AlwaysStoppedAnimation(IndiagramTheme.textMain),
              ),
            ),
          ),
        );
      }),
    );
  }
}
