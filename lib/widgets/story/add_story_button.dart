import 'package:flutter/material.dart';
import '../../config/supabase_config.dart';
import '../../services/story_service.dart';
import '../../core/theme/indiagram_theme.dart';

/// Instagram-style "Add Story" button
/// Shows user's avatar with "+" overlay
/// Tap to pick and upload a story
class AddStoryButton extends StatefulWidget {
  final String userAvatarUrl;
  final VoidCallback? onStoryAdded;

  const AddStoryButton({
    super.key,
    required this.userAvatarUrl,
    this.onStoryAdded,
  });

  @override
  State<AddStoryButton> createState() => _AddStoryButtonState();
}

class _AddStoryButtonState extends State<AddStoryButton> {
  bool _isLoading = false;
  final _storyService = StoryService();

  void _showUploadSnackBar(String message, bool isSuccess) {
    if (!mounted) return;
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isSuccess ? Colors.green : Colors.red,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _pickAndUploadStory() async {
    try {
      setState(() => _isLoading = true);

      // Check authentication
      final user = SupabaseConfig.client.auth.currentUser;
      if (user == null) {
        _showUploadSnackBar('❌ Please login first', false);
        return;
      }

      // Pick media
      final file = await _storyService.pickStoryMedia();
      if (file == null) {
        setState(() => _isLoading = false);
        return; // User cancelled
      }

      _showUploadSnackBar('📤 Uploading story...', true);

      // Upload story
      final success = await _storyService.uploadStory(file);

      if (!mounted) return;

      if (success) {
        _showUploadSnackBar('✅ Story uploaded!', true);
        widget.onStoryAdded?.call();
      } else {
        _showUploadSnackBar('❌ Failed to upload story', false);
      }
    } catch (e) {
      _showUploadSnackBar('❌ Error: ${e.toString()}', false);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _isLoading ? null : _pickAndUploadStory,
      child: Opacity(
        opacity: _isLoading ? 0.6 : 1.0,
        child: Stack(
          children: [
            // User avatar
            CircleAvatar(
              radius: 32,
              backgroundColor: IndiagramTheme.surface,
              backgroundImage: NetworkImage(widget.userAvatarUrl),
              onBackgroundImageError: (exception, stackTrace) {},
              child: _isLoading
                  ? SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor:
                            AlwaysStoppedAnimation(Colors.blue[400]),
                      ),
                    )
                  : null,
            ),
            // "+" badge at bottom-right
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.blue,
                  border: Border.all(
                    color: IndiagramTheme.overlayBlack87,
                    width: 2,
                  ),
                ),
                child: const Icon(
                  Icons.add,
                  size: 16,
                  color: IndiagramTheme.textMain,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
