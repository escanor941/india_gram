# 🎬 VIDEO PLAYER QUICK REFERENCE - Copy-Paste Safe Templates

## ✅ Template 1: Basic Video Widget (Feed/Profile)

```dart
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class VideoPostWidget extends StatefulWidget {
  final String videoUrl;

  const VideoPostWidget({super.key, required this.videoUrl});

  @override
  State<VideoPostWidget> createState() => _VideoPostWidgetState();
}

class _VideoPostWidgetState extends State<VideoPostWidget> {
  late VideoPlayerController _controller;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(
      Uri.parse(videoUrl),
    )..initialize().then((_) {
      if (!mounted) return;
      setState(() {
        _initialized = true;
      });
      _controller.setLooping(true);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return AspectRatio(
        aspectRatio: 1,
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return GestureDetector(
      onTap: () {
        setState(() {
          _controller.value.isPlaying
              ? _controller.pause()
              : _controller.play();
        });
      },
      child: AspectRatio(
        aspectRatio: _controller.value.aspectRatio,
        child: VideoPlayer(_controller),
      ),
    );
  }
}
```

---

## ✅ Template 2: Full-Screen Reel Widget

```dart
class ReelItem extends StatefulWidget {
  final String videoUrl;

  const ReelItem({super.key, required this.videoUrl});

  @override
  State<ReelItem> createState() => _ReelItemState();
}

class _ReelItemState extends State<ReelItem> {
  late VideoPlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.networkUrl(
      Uri.parse(videoUrl),
    )..initialize().then((_) {
      if (!mounted) return;
      setState(() {});
      _controller
        ..setLooping(true)
        ..play();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_controller.value.isInitialized) {
      return Center(child: CircularProgressIndicator());
    }

    return SizedBox.expand(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: _controller.value.size.width,
          height: _controller.value.size.height,
          child: VideoPlayer(_controller),
        ),
      ),
    );
  }
}
```

---

## ✅ Template 3: Conditional Rendering (Image OR Video)

```dart
// In build method of parent widget
if (postType == 'video') {
  VideoPostWidget(videoUrl: post.mediaUrl)
} else {
  Image.network(post.mediaUrl, fit: BoxFit.cover)
}
```

---

## ✅ Template 4: Complete Feed Item with Image and Video

```dart
class FeedPostItem extends StatelessWidget {
  final Map<String, dynamic> post;

  @override
  Widget build(BuildContext context) {
    final postType = post['post_type'] as String?;
    final mediaUrl = post['media_url'] as String?;

    return Column(
      children: [
        // Header...
        
        // Media
        if (mediaUrl != null)
          GestureDetector(
            onTap: () => Navigator.push(...),
            child: postType == 'video'
                ? VideoPostWidget(videoUrl: mediaUrl)
                : Image.network(mediaUrl, fit: BoxFit.cover),
          ),
        
        // Actions, captions...
      ],
    );
  }
}
```

---

## ✅ Template 5: Profile Grid with Separate Tiles

```dart
GridView.builder(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 3,
  ),
  itemBuilder: (context, index) {
    final post = posts[index];
    final postType = post['post_type'] as String?;

    if (postType == 'video') {
      return _VideoTile(videoUrl: post['media_url']);
    } else {
      return _ImageTile(imageUrl: post['media_url']);
    }
  },
);

class _VideoTile extends StatelessWidget {
  final String videoUrl;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        VideoPostWidget(videoUrl: videoUrl),
        Positioned(
          bottom: 4,
          right: 4,
          child: Icon(Icons.play_arrow, color: Colors.white),
        ),
      ],
    );
  }
}

class _ImageTile extends StatelessWidget {
  final String imageUrl;

  @override
  Widget build(BuildContext context) {
    return Image.network(imageUrl, fit: BoxFit.cover);
  }
}
```

---

## 🚫 WRONG PATTERNS (DO NOT USE)

### ❌ Wrong 1: Controller in build()
```dart
@override
Widget build(BuildContext context) {
  // ❌ WRONG - Creates new controller on every build
  _controller = VideoPlayerController.networkUrl(Uri.parse(url))
    ..initialize();
}
```

### ❌ Wrong 2: Using init() instead of initState()
```dart
void init() {  // ❌ WRONG
  _initializeVideo();
}
```

### ❌ Wrong 3: Not checking mounted
```dart
_controller.initialize().then((_) {
  // ❌ WRONG - Widget might be disposed
  setState(() { _initialized = true; });
});
```

### ❌ Wrong 4: Reusing same widget for image and video
```dart
// ❌ WRONG
class PostTile extends StatefulWidget {
  // Tries to use VideoPlayerController for images too
}
```

### ❌ Wrong 5: Not disposing
```dart
@override
void dispose() {
  // ❌ WRONG - Memory leak
  super.dispose();
  // Missing: _controller.dispose();
}
```

---

## ✅ RIGHT PATTERNS (ALWAYS USE)

### ✅ Right 1: Controller initialization flow
```dart
@override
void initState() {
  super.initState();
  
  _controller = VideoPlayerController.networkUrl(Uri.parse(url))
    ..initialize().then((_) {
      // Step 1: Check if widget is still mounted
      if (!mounted) return;
      
      // Step 2: Update state
      setState(() {
        _initialized = true;
      });
      
      // Step 3: Configure playback
      _controller.setLooping(true);
      // Optionally auto-play
      // _controller.play();
    }).catchError((e) {
      debugPrint('Error: $e');
    });
}
```

### ✅ Right 2: Proper disposal
```dart
@override
void dispose() {
  _controller.dispose();
  super.dispose();
}
```

### ✅ Right 3: Separate widgets
```dart
if (postType == 'video') {
  return VideoPostWidget(videoUrl: mediaUrl);
} else {
  return ImageWidget(imageUrl: mediaUrl);
}
```

### ✅ Right 4: Correct API usage
```dart
// ✅ NEW API (use this)
VideoPlayerController.networkUrl(Uri.parse(url))

// ❌ OLD API (deprecated)
VideoPlayerController.network(url)
```

---

## 📱 Android Permissions (AndroidManifest.xml)

```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
<uses-permission android:name="android.permission.READ_MEDIA_VIDEO" />
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" />
```

---

## 🍎 iOS Permissions (Info.plist)

```xml
<key>NSCameraUsageDescription</key>
<string>Camera access required</string>

<key>NSMicrophoneUsageDescription</key>
<string>Microphone access required</string>

<key>NSPhotoLibraryUsageDescription</key>
<string>Photo library access required</string>
```

---

## 🧪 Testing Checklist

- [ ] Feed videos load and play
- [ ] Profile grid videos show play icon
- [ ] Reels swipe and autoplay
- [ ] Detail view videos play
- [ ] Tap to play/pause works
- [ ] No black screens
- [ ] No memory leaks on navigation
- [ ] Tested on **real device** (not emulator)
- [ ] Camera works (real device only)
- [ ] Microphone works (real device only)

---

## 🎯 Key Takeaways

1. **Always use StatefulWidget** for video playback
2. **Initialize in initState()** only, never in build()
3. **Check mounted** before setState in async callbacks
4. **Dispose properly** to avoid memory leaks
5. **Separate image and video** rendering logic
6. **Use networkUrl()** not deprecated network()
7. **Test on real device** for camera/microphone
8. **Add all permissions** in AndroidManifest + Info.plist
