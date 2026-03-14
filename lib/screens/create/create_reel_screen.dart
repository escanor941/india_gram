import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:video_player/video_player.dart';
import 'package:video_thumbnail/video_thumbnail.dart';
import '../../utils/constants.dart';
import '../../core/theme/indiagram_theme.dart';
import '../../core/animation/micro_animations.dart';
import '../../services/ai_caption_service.dart';

class CreateReelScreen extends ConsumerStatefulWidget {
  final XFile file;

  const CreateReelScreen({super.key, required this.file});

  @override
  ConsumerState<CreateReelScreen> createState() => _CreateReelScreenState();
}

class _CreateReelScreenState extends ConsumerState<CreateReelScreen> {
  VideoPlayerController? _controller;
  final _captionController = TextEditingController();
  final _hashtagsController = TextEditingController();
  final AICaptionService _aiCaptionService = AICaptionService();

  static const List<String> _moods = [
    'Casual',
    'Fun',
    'Aesthetic',
    'Motivational',
    'Minimal',
  ];

  bool _uploading = false;
  bool _isGeneratingCaptions = false;
  String _selectedLanguage = 'English';
  String? _selectedMood;
  List<String> _captionSuggestions = [];

  @override
  void initState() {
    super.initState();
    _initializePreview();
  }

  Future<void> _initializePreview() async {
    debugPrint('📹 Reel screen initialized');
    if (kIsWeb) return;

    try {
      final controller = VideoPlayerController.file(File(widget.file.path));
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
      });
      await controller.setLooping(true);
      await controller.play();
    } catch (e) {
      debugPrint('⚠️ Video preview init failed: $e');
    }
  }

  /// Note: Video playback uses networkUrl only (Web-safe)
  /// File-based preview is skipped for Web compatibility

  @override
  void dispose() {
    _controller?.dispose();
    _captionController.dispose();
    _hashtagsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('New Reel'),
          actions: [
            TextButton(
              onPressed: _uploading ? null : _shareReel,
              child: _uploading
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppConstants.primaryColor,
                        ),
                      ),
                    )
                  : const Text(
                      'Share',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
            )
          ],
        ),
        body: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Builder(
        builder: (context) {
          if (kIsWeb) return _buildWebBody();
          if (_controller == null || !_controller!.value.isInitialized) {
            return const Center(child: CircularProgressIndicator());
          }
          return _buildMobileBody();
        },
      ),
    );
  }

  Widget _buildWebBody() {
    return SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          Container(
            height: 300,
            color: IndiagramTheme.neutralBlack,
            child: const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.video_camera_back_outlined,
                    size: 64,
                    color: IndiagramTheme.overlayWhite30,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Video preview not supported on web yet',
                    style: TextStyle(
                      color: IndiagramTheme.overlayWhite70,
                      fontSize: 14,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Upload to see it on mobile',
                    style: TextStyle(
                      color: IndiagramTheme.neutralGrey,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: _buildCaptionAssistant(),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileBody() {
    return SafeArea(
      child: Column(
        children: [
          Expanded(
            flex: 3,
            child: _buildVideoPreview(),
          ),
          Expanded(
            flex: 2,
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(16.0),
              child: _buildCaptionAssistant(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVideoPreview() {
    final controller = _controller!;
    return Center(
      child: AspectRatio(
        aspectRatio: controller.value.aspectRatio,
        child: Stack(
          fit: StackFit.expand,
          children: [
            VideoPlayer(controller),
            Center(
              child: GestureDetector(
                onTap: () {
                  setState(() {
                    controller.value.isPlaying
                        ? controller.pause()
                        : controller.play();
                  });
                },
                child: Container(
                  decoration: const BoxDecoration(
                    color: IndiagramTheme.overlayBlack54,
                    shape: BoxShape.circle,
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Icon(
                    controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
                    color: IndiagramTheme.textMain,
                    size: 40,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCaptionAssistant() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildActivityBanner(),
        TextField(
          controller: _captionController,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Write a caption...',
            hintStyle: const TextStyle(
              color: AppConstants.textSecondaryColor,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppConstants.textSecondaryColor,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppConstants.textSecondaryColor,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: AppConstants.primaryColor,
                width: 2,
              ),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
          style: const TextStyle(
            color: AppConstants.textPrimaryColor,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            color: AppConstants.cardColor,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text(
                    'AI Caption Suggestions',
                    style: TextStyle(
                      color: AppConstants.textPrimaryColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: _openCaptionAssistantSheet,
                    icon: const Icon(Icons.auto_awesome, size: 16),
                    label: const Text('Open Assistant'),
                  ),
                ],
              ),
              if (_selectedMood != null ||
                  _hashtagsController.text.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Tone: ${_selectedMood ?? 'Default'} • Language: $_selectedLanguage',
                    style: const TextStyle(
                      color: AppConstants.textSecondaryColor,
                      fontSize: 12,
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed:
                      _isGeneratingCaptions ? null : _openCaptionAssistantSheet,
                  child: AnimatedSwitcher(
                    duration: MicroAnimations.veryFast,
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(scale: animation, child: child),
                    ),
                    child: _isGeneratingCaptions
                        ? const SizedBox(
                            key: ValueKey('gen_loading'),
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text(
                            'Generate / Manage Suggestions',
                            key: ValueKey('gen_text'),
                          ),
                  ),
                ),
              ),
              AnimatedSwitcher(
                duration: MicroAnimations.fast,
                switchInCurve: MicroAnimations.entranceCurve,
                switchOutCurve: Curves.easeIn,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SizeTransition(
                    sizeFactor: animation,
                    axisAlignment: -1,
                    child: child,
                  ),
                ),
                child: _captionSuggestions.isNotEmpty
                    ? Padding(
                        key: const ValueKey('suggestions_visible'),
                        padding: const EdgeInsets.only(top: 10),
                        child: Column(
                          children: _captionSuggestions.take(2).map((caption) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: AppConstants.textSecondaryColor
                                      .withValues(alpha: 0.35),
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: ListTile(
                                dense: true,
                                title: Text(
                                  caption,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13),
                                ),
                                trailing: Wrap(
                                  spacing: 4,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.copy, size: 18),
                                      onPressed: () => _copySuggestion(caption),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.check, size: 18),
                                      onPressed: () =>
                                          _applySuggestion(caption),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      )
                    : const SizedBox.shrink(
                        key: ValueKey('suggestions_hidden')),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActivityBanner() {
    final show = _uploading || _isGeneratingCaptions;
    return AnimatedSwitcher(
      duration: MicroAnimations.fast,
      switchInCurve: MicroAnimations.entranceCurve,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SizeTransition(
            sizeFactor: animation,
            axisAlignment: -1,
            child: child,
          ),
        );
      },
      child: show
          ? Padding(
              key: const ValueKey('activity_banner_visible'),
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildInlineProgress(),
            )
          : const SizedBox.shrink(key: ValueKey('activity_banner_hidden')),
    );
  }

  Widget _buildInlineProgress() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LinearProgressIndicator(minHeight: 2),
        const SizedBox(height: 6),
        Text(
          _uploading ? 'Sharing reel...' : 'Generating caption suggestions...',
          style: const TextStyle(
            fontSize: 12,
            color: AppConstants.textSecondaryColor,
          ),
        ),
      ],
    );
  }

  // ignore: unused_element
  Future<void> _generateCaptions() async {
    setState(() => _isGeneratingCaptions = true);

    try {
      final captions = await _aiCaptionService.generateCaptions(
        postType: 'reel',
        mood: _selectedMood,
        hashtags: _hashtagsController.text,
        language: _selectedLanguage,
      );

      if (!mounted) return;
      setState(() {
        _captionSuggestions = captions;
      });

      if (captions.isEmpty) {
        _showSnackBar('No suggestions generated. Try again.');
      }
    } catch (e) {
      if (!mounted) return;
      _showSnackBar('Caption generation failed: $e');
    } finally {
      if (mounted) {
        setState(() => _isGeneratingCaptions = false);
      }
    }
  }

  Future<void> _openCaptionAssistantSheet() async {
    String language = _selectedLanguage;
    String? mood = _selectedMood;
    final hashtagsController =
        TextEditingController(text: _hashtagsController.text);
    List<String> suggestions = List<String>.from(_captionSuggestions);
    bool loading = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppConstants.surfaceColor,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, modalSetState) {
            Future<void> runGenerate() async {
              modalSetState(() => loading = true);
              try {
                final generated = await _aiCaptionService.generateCaptions(
                  postType: 'reel',
                  mood: mood,
                  hashtags: hashtagsController.text,
                  language: language,
                );
                if (!mounted) return;
                modalSetState(() {
                  suggestions = generated;
                });
                setState(() {
                  _selectedLanguage = language;
                  _selectedMood = mood;
                  _hashtagsController.text = hashtagsController.text;
                  _captionSuggestions = generated;
                });
              } finally {
                if (context.mounted) {
                  modalSetState(() => loading = false);
                }
              }
            }

            return Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                16 + MediaQuery.of(context).viewInsets.bottom,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Caption Assistant',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _moods.map((item) {
                        return ChoiceChip(
                          label: Text(item),
                          selected: mood == item,
                          onSelected: (_) => modalSetState(
                            () => mood = mood == item ? null : item,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: language,
                      items: const [
                        DropdownMenuItem(
                            value: 'English', child: Text('English')),
                        DropdownMenuItem(
                            value: 'Hinglish', child: Text('Hinglish')),
                      ],
                      onChanged: (value) {
                        if (value != null) {
                          modalSetState(() => language = value);
                        }
                      },
                      decoration: const InputDecoration(
                        labelText: 'Language',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: hashtagsController,
                      decoration: const InputDecoration(
                        hintText: '#travel #viral',
                        labelText: 'Hashtags seed',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: loading ? null : runGenerate,
                            icon: loading
                                ? const SizedBox(
                                    height: 14,
                                    width: 14,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  )
                                : const Icon(Icons.auto_awesome),
                            label:
                                Text(loading ? 'Generating...' : 'Regenerate'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...suggestions.map((caption) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: AppConstants.textSecondaryColor),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(caption),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                TextButton(
                                  onPressed: () => _copySuggestion(caption),
                                  child: const Text('Copy'),
                                ),
                                TextButton(
                                  onPressed: () {
                                    _applySuggestion(caption);
                                    Navigator.pop(context);
                                  },
                                  child: const Text('Apply'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    hashtagsController.dispose();
  }

  void _applySuggestion(String caption) {
    setState(() {
      _captionController.text = caption;
      _captionController.selection =
          TextSelection.collapsed(offset: caption.length);
    });
    _showSnackBar('Caption applied');
  }

  Future<void> _copySuggestion(String caption) async {
    await Clipboard.setData(ClipboardData(text: caption));
    _showSnackBar('Caption copied');
  }

  bool _hasUnsavedChanges() {
    return _captionController.text.trim().isNotEmpty ||
        _hashtagsController.text.trim().isNotEmpty ||
        _selectedMood != null ||
        _captionSuggestions.isNotEmpty;
  }

  Future<bool> _onWillPop() async {
    if (_uploading || !_hasUnsavedChanges()) return true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard draft?'),
        content: const Text('You have unsaved changes in this reel.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep Editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return discard ?? false;
  }

  /// 📤 SHARE REEL - Simple Upload (Phase 1)
  /// ✅ Works on all platforms
  /// ✅ No Edge Functions, no CLI needed
  /// ✅ Just upload & save
  Future<void> _shareReel() async {
    if (kIsWeb) {
      _showSnackBar(
        'Reel upload available on mobile app only',
        duration: const Duration(seconds: 3),
      );
      return;
    }

    setState(() => _uploading = true);

    try {
      final supabase = Supabase.instance.client;
      final currentUserId = _requireAuthenticatedUserId(supabase);

      debugPrint('🎬 Starting simple video upload...');
      debugPrint('👤 User ID: $currentUserId');

      final metadata = await _computeSmartThumbnailMetadata(widget.file);
      final durationMs = metadata.durationMs;
      final thumbOffsetMs = metadata.thumbOffsetMs;

      debugPrint('⏱️ Video duration: ${durationMs}ms');
      debugPrint('🖼️ Smart thumbnail offset (20%): ${thumbOffsetMs}ms');

      final bytes = await _readVideoBytes();

      debugPrint(
          '📦 Video size: ${(bytes.length / 1024 / 1024).toStringAsFixed(2)} MB');

      _showSnackBar(
        'Uploading video...',
        duration: const Duration(seconds: 3),
      );

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final videoUrl = await _uploadVideoAndGetPublicUrl(
        supabase: supabase,
        userId: currentUserId,
        timestamp: timestamp,
        bytes: bytes,
      );
      debugPrint('✅ Public URL: $videoUrl');

      if (!mounted) return;
      _showSnackBar(
        'Generating smart thumbnail...',
        duration: const Duration(seconds: 2),
      );

      final thumbnailUrl = await _uploadThumbnailAndGetPublicUrl(
        supabase: supabase,
        userId: currentUserId,
        timestamp: timestamp,
        thumbOffsetMs: thumbOffsetMs,
      );
      debugPrint('✅ Thumbnail URL: $thumbnailUrl');

      final caption = _captionController.text.trim();
      debugPrint('📝 Caption: $caption');
      debugPrint('📊 Inserting into posts table...');

      final basePayload = {
        'user_id': currentUserId,
        'media_url': videoUrl,
        'caption': caption,
        'post_type': 'video',
        'thumbnail_url': thumbnailUrl,
      };

      final response = await _insertReelPost(
        supabase: supabase,
        basePayload: basePayload,
        durationMs: durationMs,
        thumbOffsetMs: thumbOffsetMs,
      );

      debugPrint('✅ Response: $response');
      debugPrint('✅ Reel saved to database');

      if (!mounted) return;

      // Posts will update via realtime subscriptions, no need to manually refresh feed

      _showSnackBar(
        '✅ Reel shared successfully!',
        duration: const Duration(milliseconds: 1500),
      );

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e, stack) {
      debugPrint('❌ Error: $e');
      debugPrint('📍 Stack: $stack');
      if (mounted) {
        _showSnackBar(
          'Failed to share reel:\n$e',
          duration: const Duration(seconds: 4),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _uploading = false);
      }
    }
  }

  Future<({int durationMs, int thumbOffsetMs})> _computeSmartThumbnailMetadata(
      XFile file) async {
    VideoPlayerController? controller;
    try {
      controller = VideoPlayerController.file(File(file.path));
      await controller.initialize();
      final durationMs = controller.value.duration.inMilliseconds;
      final safeDuration = max(durationMs, 1);
      final calculatedOffset = (safeDuration * 0.2).toInt();
      final maxOffset = max(safeDuration - 1, 0);
      final thumbOffsetMs = calculatedOffset.clamp(0, maxOffset);
      return (durationMs: safeDuration, thumbOffsetMs: thumbOffsetMs);
    } finally {
      await controller?.dispose();
    }
  }

  void _showSnackBar(
    String message, {
    Duration duration = const Duration(seconds: 2),
  }) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: duration,
        ),
      );
  }

  String _requireAuthenticatedUserId(SupabaseClient supabase) {
    final currentUser = supabase.auth.currentUser;
    if (currentUser == null) {
      throw Exception('User not authenticated');
    }
    return currentUser.id;
  }

  Future<Uint8List> _readVideoBytes() async {
    final bytes = await widget.file.readAsBytes();
    if (bytes.isEmpty) {
      throw Exception('Video file is empty');
    }
    return bytes;
  }

  Future<String> _uploadVideoAndGetPublicUrl({
    required SupabaseClient supabase,
    required String userId,
    required int timestamp,
    required Uint8List bytes,
  }) async {
    final fileName = '${userId}_$timestamp.mp4';
    final filePath = 'reels/$userId/$fileName';

    debugPrint('📤 Uploading to: $filePath');

    await supabase.storage
        .from('reels')
        .uploadBinary(
          filePath,
          bytes,
          fileOptions: const FileOptions(contentType: 'video/mp4'),
        )
        .timeout(
          const Duration(minutes: 5),
          onTimeout: () => throw TimeoutException('Upload timeout'),
        );

    debugPrint('✅ Video uploaded successfully');
    return supabase.storage.from('reels').getPublicUrl(filePath);
  }

  Future<String> _uploadThumbnailAndGetPublicUrl({
    required SupabaseClient supabase,
    required String userId,
    required int timestamp,
    required int thumbOffsetMs,
  }) async {
    final thumbFilePath = await VideoThumbnail.thumbnailFile(
      video: widget.file.path,
      imageFormat: ImageFormat.JPEG,
      maxWidth: 720,
      quality: 85,
      timeMs: thumbOffsetMs,
    );

    if (thumbFilePath == null) {
      throw Exception('Thumbnail generation failed');
    }

    final thumbBytes = await File(thumbFilePath).readAsBytes();
    if (thumbBytes.isEmpty) {
      throw Exception('Generated thumbnail is empty');
    }

    final thumbName = '${userId}_${timestamp}_thumb.jpg';
    final thumbPath = 'reels/$userId/thumbs/$thumbName';

    await supabase.storage.from('reels').uploadBinary(
          thumbPath,
          thumbBytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );

    return supabase.storage.from('reels').getPublicUrl(thumbPath);
  }

  Future<dynamic> _insertReelPost({
    required SupabaseClient supabase,
    required Map<String, Object?> basePayload,
    required int durationMs,
    required int thumbOffsetMs,
  }) async {
    final metadataPayload = {
      ...basePayload,
      'duration': durationMs ~/ 1000,
      'thumb_offset': thumbOffsetMs,
      'aspect_ratio': 9 / 16,
    };

    try {
      return await supabase.from('posts').insert(metadataPayload).select();
    } on PostgrestException catch (e) {
      final message = e.message.toLowerCase();
      final missingMetadataColumn = message.contains('duration') ||
          message.contains('thumb_offset') ||
          message.contains('aspect_ratio');

      if (!missingMetadataColumn) rethrow;

      debugPrint(
        '⚠️ Reel metadata columns missing, inserting with base payload only',
      );
      return await supabase.from('posts').insert(basePayload).select();
    }
  }
}
