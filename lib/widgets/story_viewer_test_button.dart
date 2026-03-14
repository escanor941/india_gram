import 'package:flutter/material.dart';
import '../screens/story/story_viewer_demo.dart';

/// Quick access button to test story viewer
/// Add this to any screen temporarily for testing
class StoryViewerTestButton extends StatelessWidget {
  const StoryViewerTestButton({super.key});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      mini: true,
      backgroundColor: Colors.purple,
      onPressed: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => const StoryViewerDemo(),
          ),
        );
      },
      child: const Icon(Icons.auto_stories),
    );
  }
}
