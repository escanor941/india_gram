import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../utils/constants.dart';
import '../../core/animation/micro_animations.dart';

import '../../models/post_model.dart';
import '../../models/user_model.dart';
import '../../providers/profile_controller_provider.dart';
import '../../services/ai_caption_service.dart';

class CreatePostScreen extends ConsumerStatefulWidget {
  final XFile file;

  const CreatePostScreen({super.key, required this.file});

  @override
  ConsumerState<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends ConsumerState<CreatePostScreen> {
  final _captionController = TextEditingController();
  final _hashtagsController = TextEditingController();
  final AICaptionService _aiCaptionService = AICaptionService();
  late final Future<Uint8List> _imageBytesFuture;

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
    _imageBytesFuture = widget.file.readAsBytes();
  }

  @override
  void dispose() {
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
          title: const Text('New Post'),
          actions: [
            TextButton(
              onPressed: _uploading ? null : _sharePost,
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
            ),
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
      child: Column(
        children: [
          _buildImagePreview(),
          Expanded(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  12,
                  12,
                  12,
                  12 + MediaQuery.of(context).viewInsets.bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildActivityBanner(),
                    _buildCaptionInput(),
                    const SizedBox(height: 12),
                    _buildCaptionAssistant(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagePreview() {
    return AspectRatio(
      aspectRatio: 1,
      child: FutureBuilder<Uint8List>(
        future: _imageBytesFuture,
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            return Image.memory(
              snapshot.data!,
              fit: BoxFit.cover,
              width: double.infinity,
            );
          }
          return const Center(
            child: CircularProgressIndicator(),
          );
        },
      ),
    );
  }

  Widget _buildInlineProgress() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LinearProgressIndicator(minHeight: 2),
        const SizedBox(height: 6),
        Text(
          _uploading ? 'Sharing post...' : 'Generating caption suggestions...',
          style: const TextStyle(
            fontSize: 12,
            color: AppConstants.textSecondaryColor,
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

  Widget _buildCaptionInput() {
    return TextField(
      controller: _captionController,
      maxLines: 3,
      decoration: const InputDecoration(
        hintText: 'Write a caption...',
        hintStyle: TextStyle(
          color: AppConstants.textSecondaryColor,
        ),
        border: InputBorder.none,
      ),
      style: const TextStyle(
        color: AppConstants.textPrimaryColor,
      ),
    );
  }

  Widget _buildCaptionAssistant() {
    return Container(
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
                                  onPressed: () => _applySuggestion(caption),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  )
                : const SizedBox.shrink(key: ValueKey('suggestions_hidden')),
          ),
        ],
      ),
    );
  }

  // ignore: unused_element
  Future<void> _generateCaptions() async {
    setState(() => _isGeneratingCaptions = true);

    try {
      final captions = await _aiCaptionService.generateCaptions(
        postType: 'photo',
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
                  postType: 'photo',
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
                        hintText: '#travel #sunset',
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
        content: const Text('You have unsaved changes in this post.'),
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

  /// 📤 SHARE POST (UPLOAD + CREATE)
  Future<void> _sharePost() async {
    setState(() => _uploading = true);

    try {
      final supabase = Supabase.instance.client;
      final currentUserId = _requireAuthenticatedUserId(supabase);

      final imageUrl = await _uploadImageAndGetPublicUrl(
        supabase: supabase,
        userId: currentUserId,
      );

      debugPrint('✅ Image uploaded: $imageUrl');

      final response = await _createPostRecord(
        supabase: supabase,
        userId: currentUserId,
        imageUrl: imageUrl,
      );

      debugPrint('📋 FULL RESPONSE: ${response.toString()}');
      if (response.isNotEmpty) {
        debugPrint('📊 RESPONSE[0]: ${response[0].toString()}');
        response[0].forEach((key, value) {
          debugPrint('   $key: $value (${value.runtimeType})');
        });
      }

      if (response.isEmpty) {
        throw Exception('Failed to create post');
      }

      final postId = response[0]['id'] as String;
      debugPrint('✅ Post created successfully: $postId');

      final userProfile = await _fetchCurrentUserProfile(
          supabase: supabase, userId: currentUserId);

      debugPrint('👤 USER PROFILE: ${userProfile.toString()}');
      userProfile.forEach((key, value) {
        debugPrint('   $key: $value (${value.runtimeType})');
      });

      if (!mounted) return;

      final newPostModel = _buildPostModel(
        postId: postId,
        currentUserId: currentUserId,
        userProfile: userProfile,
        imageUrl: imageUrl,
        response: response,
      );

      ref.read(profileControllerProvider).addPost(newPostModel);

      debugPrint(
          '⚡ Post added to profile controller, realtime listener will update feed');

      _showSnackBar(
        '✅ Post shared successfully!',
        duration: const Duration(milliseconds: 1500),
      );

      Navigator.pop(context);
    } catch (e) {
      debugPrint('❌ Error sharing post: $e');
      if (mounted) {
        _showSnackBar('Failed to post: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _uploading = false);
      }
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

  Future<String> _uploadImageAndGetPublicUrl({
    required SupabaseClient supabase,
    required String userId,
  }) async {
    final bytes = await widget.file.readAsBytes();
    final fileName = '${userId}_${DateTime.now().millisecondsSinceEpoch}.jpg';

    await supabase.storage.from('posts').uploadBinary(
          fileName,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg'),
        );

    return supabase.storage.from('posts').getPublicUrl(fileName);
  }

  Future<List<Map<String, dynamic>>> _createPostRecord({
    required SupabaseClient supabase,
    required String userId,
    required String imageUrl,
  }) async {
    final response = await supabase.from('posts').insert({
      'user_id': userId,
      'media_url': imageUrl,
      'caption': _captionController.text.trim(),
      'post_type': 'image',
    }).select('id, created_at, user_id, media_url, caption, post_type');

    return (response as List).cast<Map<String, dynamic>>();
  }

  Future<Map<String, dynamic>> _fetchCurrentUserProfile({
    required SupabaseClient supabase,
    required String userId,
  }) async {
    final userProfile = await supabase
        .from('profiles')
        .select('id, username, avatar_url')
        .eq('id', userId)
        .single();

    return Map<String, dynamic>.from(userProfile as Map);
  }

  PostModel _buildPostModel({
    required String postId,
    required String currentUserId,
    required Map<String, dynamic> userProfile,
    required String imageUrl,
    required List<Map<String, dynamic>> response,
  }) {
    return PostModel(
      id: postId,
      user: UserModel(
        id: currentUserId,
        username: userProfile['username'] as String? ?? 'Unknown',
        displayName: userProfile['full_name'] as String? ?? 'Unknown',
        profileImageUrl: userProfile['avatar_url'] as String? ?? '',
      ),
      mediaUrl: imageUrl,
      caption: _captionController.text.trim(),
      createdAt: DateTime.parse(response[0]['created_at'] as String),
      type: PostType.image,
      thumbnailUrl: imageUrl,
      isLiked: false,
      likesCount: 0,
      commentsCount: 0,
    );
  }
}
