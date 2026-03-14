
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import '../../utils/constants.dart';
import 'create_post_screen.dart';
import 'create_reel_screen.dart';

// Platform detection for mobile-only features
const bool _isMobile = !kIsWeb;

class MediaSelectionScreen extends StatelessWidget {
  const MediaSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppConstants.backgroundColor,
      appBar: AppBar(
        title: const Text('Select Media'),
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close),
        ),
      ),
      body: Column(
        children: [
          // Preview Area
          Expanded(
            flex: 3,
            child: Container(
              color: AppConstants.surfaceColor,
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.photo_library,
                      size: 80,
                      color: AppConstants.textSecondaryColor,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Choose Media',
                      style: TextStyle(
                        color: AppConstants.textSecondaryColor,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Pick a photo or video below',
                      style: TextStyle(
                        color: AppConstants.textSecondaryColor,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Action Buttons
          Container(
            padding: const EdgeInsets.all(AppConstants.paddingLarge),
            child: Column(
              children: [
                // PHOTO SECTION
                Text(
                  'Photo',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _pickMedia(context, isVideo: false, isCamera: true),
                        icon: const Icon(Icons.camera_alt),
                        label: const Text('Camera'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickMedia(context, isVideo: false, isCamera: false),
                        icon: const Icon(Icons.photo_library),
                        label: const Text('Gallery'),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                            color: AppConstants.primaryColor,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                // VIDEO SECTION
                Text(
                  'Reel',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _pickVideo(context, isCamera: true),
                        icon: const Icon(Icons.videocam),
                        label: const Text('Camera'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          backgroundColor: Colors.green,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickVideo(context, isCamera: false),
                        icon: const Icon(Icons.video_library),
                        label: const Text('Gallery'),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                            color: Colors.green,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Gallery Grid (Mock)
          Expanded(
            flex: 2,
            child: Container(
              color: AppConstants.surfaceColor,
              child: GridView.builder(
                padding: const EdgeInsets.all(2),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 2,
                  mainAxisSpacing: 2,
                ),
                itemCount: 12,
                itemBuilder: (context, index) {
                  return GestureDetector(
                    onTap: () {
                      _pickMedia(context, isVideo: false, isCamera: false);
                    },
                    child: Container(
                      color: AppConstants.cardColor,
                      child: const Center(
                        child: Icon(
                          Icons.image,
                          color: AppConstants.textSecondaryColor,
                          size: 32,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 📸 PICK PHOTO FROM CAMERA OR GALLERY
  Future<void> _pickMedia(
    BuildContext context, {
    required bool isVideo,
    required bool isCamera,
  }) async {
    try {
      // 🔒 PLATFORM GUARD: Block camera on web/desktop
      if (isCamera && !_isMobile) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Camera not supported on this platform')),
          );
        }
        return;
      }

      final picker = ImagePicker();
      final file = isCamera
          ? await picker.pickImage(source: ImageSource.camera)
          : await picker.pickImage(source: ImageSource.gallery);

      // 🔒 NULL GUARD: File must exist
      if (file == null) {
        debugPrint('📸 Photo pick cancelled by user');
        return;
      }

      if (context.mounted) {
        // Just navigate and push (PostStore will handle the update automatically)
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => CreatePostScreen(file: file),
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ Photo pick error: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking photo: $e')),
        );
      }
    }
  }

  /// 🎬 PICK VIDEO FROM CAMERA OR GALLERY
  Future<void> _pickVideo(
    BuildContext context, {
    required bool isCamera,
  }) async {
    try {
      // 🔒 PLATFORM GUARD: Block camera on web/desktop
      if (isCamera && !_isMobile) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Camera not supported on this platform')),
          );
        }
        return;
      }

      final picker = ImagePicker();
      final file = await picker.pickVideo(
        source: isCamera ? ImageSource.camera : ImageSource.gallery,
        maxDuration: const Duration(seconds: 60),
      );

      // 🔒 NULL GUARD: Must have video file before opening screen
      if (file == null) {
        debugPrint('🎬 Video pick cancelled by user');
        return;
      }

      if (context.mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => CreateReelScreen(file: file),
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ Video pick error: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error picking video: $e')),
        );
      }
    }
  }
}
