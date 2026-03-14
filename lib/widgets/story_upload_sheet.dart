import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as provider_pkg;
import 'dart:io';
import '../providers/story_controller.dart';
import '../core/theme/indiagram_theme.dart';

/// 📖 STORY UPLOAD BOTTOM SHEET
/// Allows user to capture or select a photo/video for a story
class StoryUploadSheet extends ConsumerStatefulWidget {
  const StoryUploadSheet({super.key});

  @override
  ConsumerState<StoryUploadSheet> createState() => _StoryUploadSheetState();
}

class _StoryUploadSheetState extends ConsumerState<StoryUploadSheet> {
  final ImagePicker _imagePicker = ImagePicker();
  bool _isUploading = false;

  /// Capture image from camera
  Future<void> _captureImage() async {
    try {
      final XFile? image =
          await _imagePicker.pickImage(source: ImageSource.camera);

      if (image == null) return;

      _uploadStory(File(image.path), 'image');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  /// Pick video from gallery
  Future<void> _pickVideo() async {
    try {
      final XFile? video =
          await _imagePicker.pickVideo(source: ImageSource.gallery);

      if (video == null) return;

      _uploadStory(File(video.path), 'video');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  /// Capture video from camera
  Future<void> _captureVideo() async {
    try {
      final XFile? video =
          await _imagePicker.pickVideo(source: ImageSource.camera);

      if (video == null) return;

      _uploadStory(File(video.path), 'video');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  /// Upload story to Supabase
  Future<void> _uploadStory(File file, String mediaType) async {
    if (!mounted) return;

    setState(() => _isUploading = true);

    try {
      final supabase = Supabase.instance.client;
      final currentUser = supabase.auth.currentUser;

      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      // Generate unique filename based on media type
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final extension = mediaType == 'video' ? 'mp4' : 'jpg';
      final fileName = '${currentUser.id}/$timestamp.$extension';

      debugPrint('📤 Uploading story to bucket: stories, path: $fileName, type: $mediaType');

      // Read file bytes for web compatibility
      final fileBytes = await file.readAsBytes();

      // Upload to Supabase Storage (using 'stories' bucket)
      await supabase.storage.from('stories').uploadBinary(
            fileName,
            fileBytes,
            fileOptions: FileOptions(
              contentType: mediaType == 'video' ? 'video/mp4' : 'image/jpeg',
              cacheControl: '3600',
              upsert: false,
            ),
          );

      debugPrint('✅ File uploaded successfully');

      // Get public URL
      final publicUrl =
          supabase.storage.from('stories').getPublicUrl(fileName);

      debugPrint('🔗 Public URL: $publicUrl');

      // Insert story record into database
      debugPrint('📝 Attempting to save story metadata to database...');
      await supabase.from('stories').insert({
        'user_id': currentUser.id,
        'media_url': publicUrl,
        'media_type': mediaType,
        'created_at': DateTime.now().toIso8601String(),
        'expires_at':
            DateTime.now().add(const Duration(hours: 24)).toIso8601String(),
      });
      
      debugPrint('✅ Story metadata saved to database');

      if (!mounted) return;

      // 🟢 CRITICAL: REFETCH STORIES FROM DATABASE
      // Instagram always rebuilds story rings from DB, never from memory
      debugPrint('🔄 Refetching stories from database...');
      final storyController = provider_pkg.Provider.of<StoryController>(
        context,
        listen: false,
      );
      await storyController.fetchStories();
      
      // ✅ Reload viewed story IDs after upload
      await storyController.loadViewedStoryIds();
      debugPrint('✅ Story view data updated');

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Story uploaded successfully!'),
          duration: Duration(seconds: 2),
        ),
      );

      // Close the sheet
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      if (!mounted) return;
      debugPrint('❌ Story upload error: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: IndiagramTheme.background,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Add Story',
                    style: TextStyle(
                      color: IndiagramTheme.textMain,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: const Icon(
                      Icons.close,
                      color: IndiagramTheme.textMain,
                      size: 24,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Upload Options
              _isUploading
                  ? const Center(
                      child: Column(
                        children: [
                          CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.blueAccent,
                            ),
                          ),
                          SizedBox(height: 16),
                          Text(
                            'Uploading story...',
                            style: TextStyle(
                              color: IndiagramTheme.textMain,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      children: [
                        // Camera Option
                        GestureDetector(
                          onTap: _captureImage,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: IndiagramTheme.purple.withOpacity(.4),
                                width: 1,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.camera_alt,
                                  color: Colors.blueAccent,
                                  size: 32,
                                ),
                                SizedBox(width: 16),
                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Take a Photo',
                                      style: TextStyle(
                                        color: IndiagramTheme.textMain,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Capture with camera',
                                      style: TextStyle(
                                        color: IndiagramTheme.textSoft,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Video Camera Option
                        GestureDetector(
                          onTap: _captureVideo,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: IndiagramTheme.purple.withOpacity(.4),
                                width: 1,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.videocam,
                                  color: Colors.blueAccent,
                                  size: 32,
                                ),
                                SizedBox(width: 16),
                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Record Video',
                                      style: TextStyle(
                                        color: IndiagramTheme.textMain,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Capture with camera',
                                      style: TextStyle(
                                        color: IndiagramTheme.textSoft,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Video Gallery Option
                        GestureDetector(
                          onTap: _pickVideo,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: IndiagramTheme.purple.withOpacity(.4),
                                width: 1,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.video_library,
                                  color: Colors.blueAccent,
                                  size: 32,
                                ),
                                SizedBox(width: 16),
                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Choose Video',
                                      style: TextStyle(
                                        color: IndiagramTheme.textMain,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Select from your videos',
                                      style: TextStyle(
                                        color: IndiagramTheme.textSoft,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}
