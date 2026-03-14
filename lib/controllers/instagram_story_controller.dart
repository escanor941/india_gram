import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/story.dart';

/// Instagram-style story controller
/// Handles: auto-progress, current index, marking as viewed
class InstagramStoryController extends ChangeNotifier {
  final List<Story> stories;
  int currentIndex = 0;

  Timer? _timer;
  double progress = 0.0;
  static const Duration _storyDuration = Duration(seconds: 5);
  static const Duration _updateInterval = Duration(milliseconds: 50);

  InstagramStoryController(this.stories);

  /// Start auto-advance timer
  void start() {
    _timer?.cancel();
    progress = 0.0;

    _timer = Timer.periodic(_updateInterval, (_) {
      progress += _updateInterval.inMilliseconds / _storyDuration.inMilliseconds;
      
      if (progress >= 1.0) {
        next();
      } else {
        notifyListeners();
      }
    });

    debugPrint('▶️ Story timer started (story ${currentIndex + 1}/${stories.length})');
  }

  /// Go to next story
  void next() {
    if (currentIndex < stories.length - 1) {
      currentIndex++;
      start();
      debugPrint('⏭️ Next story: ${currentIndex + 1}/${stories.length}');
      notifyListeners();
    } else {
      _timer?.cancel();
      debugPrint('✅ Story viewer: All stories finished');
    }
  }

  /// Go to previous story
  void previous() {
    if (currentIndex > 0) {
      currentIndex--;
      start();
      debugPrint('⏮️ Previous story: ${currentIndex + 1}/${stories.length}');
      notifyListeners();
    }
  }

  /// Get current story
  Story get currentStory => stories[currentIndex];

  /// Pause auto-advance (on long press)
  void pause() {
    _timer?.cancel();
    debugPrint('⏸️ Story paused');
  }

  /// Resume auto-advance
  void resume() {
    if (_timer == null) {
      start();
      debugPrint('▶️ Story resumed');
    }
  }

  /// Cleanup
  void disposeController() {
    _timer?.cancel();
    debugPrint('🗑️ Story controller disposed');
  }

  @override
  void dispose() {
    disposeController();
    super.dispose();
  }
}
