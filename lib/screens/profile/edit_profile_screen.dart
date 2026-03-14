import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';
import 'dart:async';
import 'package:provider/provider.dart';
import '../../providers/profile_cache.dart';
import '../../providers/current_user_provider.dart';
import '../../providers/user_state.dart';
import '../../core/theme/indiagram_theme.dart';
import '../../core/animation/micro_animations.dart';
import '../main_screen.dart' show avatarNotifier;

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _nameCtrl = TextEditingController();
  final _usernameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();

  String? avatarUrl;
  String? coverUrl;
  bool loading = true;
  bool _isSaving = false;
  bool _isCoverUploading = false;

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

  @override
  void initState() {
    super.initState();
    _loadProfile();
    reloadProfile(); // Load fresh avatar on screen open
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _usernameCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  /// Load current user's profile data from Supabase
  Future<void> _loadProfile() async {
    try {
      final user = Supabase.instance.client.auth.currentUser!;

      final data = await Supabase.instance.client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .single();

      _nameCtrl.text = data['full_name'] ?? '';
      _usernameCtrl.text = data['username'] ?? '';
      _bioCtrl.text = data['bio'] ?? '';
      avatarUrl = data['profile_photo_url'];
      coverUrl = data['cover_photo_url'];

      if (mounted) {
        setState(() => loading = false);
      }
    } catch (e) {
      debugPrint('Error loading profile: $e');
      if (mounted) {
        setState(() => loading = false);
        _showSnackBar('Error loading profile: $e');
      }
    }
  }

  /// Pick image from camera or gallery (unified)
  Future<XFile?> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    return await picker.pickImage(
      source: source,
      imageQuality: 90,
      preferredCameraDevice: CameraDevice.front, // selfie mode for camera
    );
  }

  /// Show crop screen (mobile) or just return image (web)
  /// On mobile without image_cropper, just use the image as-is
  /// ✅ Instagram-style circular crop
  /// Returns File with cropped image, or null if cancelled
  Future<File?> _cropProfileImage(XFile file) async {
    debugPrint('🔄 OPENING CROP SCREEN...');
    
    try {
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: file.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1), // Square aspect ratio
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Adjust profile photo',
            toolbarColor: IndiagramTheme.neutralBlack,
            toolbarWidgetColor: IndiagramTheme.textMain,
            hideBottomControls: true,
          ),
          IOSUiSettings(
            title: 'Adjust profile photo',
          ),
        ],
      );

      if (croppedFile == null) {
        debugPrint('❌ Crop cancelled by user');
        return null;
      }

      debugPrint('✅ Crop complete: ${croppedFile.path}');
      return File(croppedFile.path);
    } catch (e) {
      debugPrint('❌ Crop error: $e');
      return null;
    }
  }

  /// Upload avatar to Supabase (simplified correct version)
  Future<String> uploadAvatar(File file) async {
    final supabase = Supabase.instance.client;
    final userId = supabase.auth.currentUser!.id;
    final fileName = '$userId.jpg';

    debugPrint('📤 Uploading avatar: $fileName');

    // ✅ Read file as bytes
    final bytes = await file.readAsBytes();

    // Upload
    await supabase.storage
        .from('avatars')
        .uploadBinary(
          fileName,
          bytes,
          fileOptions: const FileOptions(
            upsert: true,
            contentType: 'image/jpeg',
          ),
        );

    // Get public URL (no cache busting needed if bucket is public)
    final url = supabase.storage
        .from('avatars')
        .getPublicUrl(fileName);

    debugPrint('✅ AVATAR URL = $url');

    // 🔥 CRITICAL: Save to profile_photo_url (not avatar_url) - this is what app reads
    debugPrint('💾 Saving avatar URL to database...');
    debugPrint('   User ID: $userId');
    debugPrint('   URL: $url');
    
    final updateResult = await supabase
        .from('profiles')
        .update({'profile_photo_url': url})
        .eq('id', userId)
        .select();
    
    debugPrint('✅ Database update result: $updateResult');

    await reloadProfile(); // 🔥 IMPORTANT
    
    return url;
  }

  /// Reload profile data after avatar upload
  Future<void> reloadProfile() async {
    final supabase = Supabase.instance.client;
    final userId = supabase.auth.currentUser!.id;

    final res = await supabase
        .from('profiles')
      .select('profile_photo_url, cover_photo_url, username, bio, full_name')
        .eq('id', userId)
        .maybeSingle();

    if (!mounted) return;

    final newAvatarUrl = res?['profile_photo_url'] as String?;
    final newCoverUrl = res?['cover_photo_url'] as String?;
    
    setState(() {
      avatarUrl = newAvatarUrl;
      coverUrl = newCoverUrl;
    });

    // 🌍 Update global avatar notifier (syncs bottom nav instantly)
    avatarNotifier.value = newAvatarUrl;

    debugPrint('🔄 Reloaded avatar: $newAvatarUrl');
    debugPrint('🌍 Global avatar synced: ${avatarNotifier.value}');
  }

  /// Unified avatar update flow: Pick → Crop → Upload → Update (Camera + Gallery)
  Future<void> _updateAvatarFromSource(ImageSource source) async {
    try {
      // STEP 1: Pick image (camera or gallery)
      final picked = await _pickImage(source);
      if (picked == null) return;

      if (!mounted) return;
      setState(() => _isSaving = true);

      // STEP 2: Show crop screen (Instagram-style)
      final cropped = await _cropProfileImage(picked);
      if (cropped == null) {
        setState(() => _isSaving = false);
        return;
      }

      if (!mounted) return;

      // STEP 3: Upload to Supabase (includes save to profile + reload)
      final publicUrl = await uploadAvatar(cropped);
      debugPrint('✅ Avatar uploaded and saved: $publicUrl');

      if (mounted) {
        setState(() {
          _isSaving = false;
        });

        // 🔥 CRITICAL: Update GLOBAL user providers (bottom nav updates instantly)
        context.read<CurrentUserProvider>().updateAvatar(publicUrl);
        context.read<UserState>().setAvatar(publicUrl);

        // 🔥 Also notify profile cache for profile screen refresh
        ProfileCache.instance.refresh();

        _showSnackBar(
          'Profile photo updated! ✨',
          duration: const Duration(seconds: 2),
        );
      }
    } catch (e) {
      debugPrint('❌ Error updating avatar: $e');
      if (mounted) {
        setState(() => _isSaving = false);
        _showSnackBar(
          'Error updating photo: $e',
          duration: const Duration(seconds: 3),
        );
      }
    }
  }

  /// Show Instagram-style bottom sheet with camera/gallery options
  void _showAvatarOptions() {
    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle bar
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: IndiagramTheme.overlayWhite30,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            
            // Take photo option
            ListTile(
              leading: const Icon(Icons.camera_alt, color: IndiagramTheme.textMain, size: 24),
              title: const Text(
                'Take photo',
                style: TextStyle(color: IndiagramTheme.textMain, fontSize: 16),
              ),
              onTap: () {
                Navigator.pop(context);
                _updateAvatarFromSource(ImageSource.camera);
              },
            ),

            // Choose from gallery option
            ListTile(
              leading: const Icon(Icons.photo, color: IndiagramTheme.textMain, size: 24),
              title: const Text(
                'Choose from gallery',
                style: TextStyle(color: IndiagramTheme.textMain, fontSize: 16),
              ),
              onTap: () {
                Navigator.pop(context);
                _updateAvatarFromSource(ImageSource.gallery);
              },
            ),

            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  /// OLD: Change profile avatar (now using unified flow)
  Future<void> _changeAvatar() async {
    _showAvatarOptions();
  }

  Future<void> _showCoverOptions() async {
    if (_isCoverUploading || _isSaving) return;

    showModalBottomSheet(
      context: context,
      builder: (_) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: IndiagramTheme.overlayWhite30,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: IndiagramTheme.textMain, size: 24),
              title: const Text(
                'Take cover photo',
                style: TextStyle(color: IndiagramTheme.textMain, fontSize: 16),
              ),
              onTap: () {
                Navigator.pop(context);
                _updateCoverFromSource(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo, color: IndiagramTheme.textMain, size: 24),
              title: const Text(
                'Choose cover from gallery',
                style: TextStyle(color: IndiagramTheme.textMain, fontSize: 16),
              ),
              onTap: () {
                Navigator.pop(context);
                _updateCoverFromSource(ImageSource.gallery);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _updateCoverFromSource(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        imageQuality: 88,
        maxWidth: 1920,
      );

      if (picked == null || !mounted) return;

      final cropped = await _cropCoverImage(picked);
      if (cropped == null || !mounted) return;

      setState(() => _isCoverUploading = true);

      final supabase = Supabase.instance.client;
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) throw Exception('User not authenticated');

      final bytes = await cropped.readAsBytes();
      final fileName = '${userId}_cover.jpg';

      await supabase.storage.from('avatars').uploadBinary(
            fileName,
            bytes,
            fileOptions: const FileOptions(
              upsert: true,
              contentType: 'image/jpeg',
            ),
          );

      final baseCoverUrl = supabase.storage.from('avatars').getPublicUrl(fileName);
      final version = DateTime.now().millisecondsSinceEpoch;
      final newCoverUrl = '$baseCoverUrl?v=$version';

      await supabase
          .from('profiles')
          .update({'cover_photo_url': newCoverUrl})
          .eq('id', userId);

      if (!mounted) return;

      setState(() {
        coverUrl = newCoverUrl;
      });

      ProfileCache.instance.refresh();

      _showSnackBar(
        'Cover photo updated! ✨',
        duration: const Duration(seconds: 2),
      );
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().contains('cover_photo_url')
          ? 'Please add cover_photo_url column in profiles table.'
          : 'Error updating cover: $e';
      _showSnackBar(msg);
    } finally {
      if (mounted) {
        setState(() => _isCoverUploading = false);
      }
    }
  }

  Future<XFile?> _cropCoverImage(XFile file) async {
    try {
      final cropped = await ImageCropper().cropImage(
        sourcePath: file.path,
        aspectRatio: const CropAspectRatio(ratioX: 16, ratioY: 6),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Adjust cover photo',
            toolbarColor: IndiagramTheme.neutralBlack,
            toolbarWidgetColor: IndiagramTheme.textMain,
            hideBottomControls: false,
            lockAspectRatio: false,
          ),
          IOSUiSettings(
            title: 'Adjust cover photo',
          ),
        ],
      );

      if (cropped == null) return null;
      return XFile(cropped.path);
    } catch (e) {
      debugPrint('⚠️ Cover crop skipped: $e');
      return file;
    }
  }

  /// Save profile changes to Supabase
  Future<void> _saveProfile() async {
    try {
      setState(() => _isSaving = true);

      final user = Supabase.instance.client.auth.currentUser!;

      // Validate username (required)
      if (_usernameCtrl.text.trim().isEmpty) {
        _showSnackBar(
          'Username is required',
          duration: const Duration(seconds: 2),
        );
        setState(() => _isSaving = false);
        return;
      }

      // Update profile in Supabase
      await Supabase.instance.client
          .from('profiles')
          .update({
            'full_name': _nameCtrl.text.trim(),
            'username': _usernameCtrl.text.trim(),
            'bio': _bioCtrl.text.trim(),
          })
          .eq('id', user.id);

      if (!mounted) return;

      // 🔥 IMPORTANT: Notify app state to refresh profile
      ProfileCache.instance.refresh();

      _showSnackBar(
        'Profile updated successfully!',
        duration: const Duration(seconds: 1),
      );

      // Pop back to profile screen
      Navigator.pop(context);
    } catch (e) {
      debugPrint('Error saving profile: $e');
      if (mounted) {
        _showSnackBar('Error saving profile: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit profile'),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _saveProfile,
            child: AnimatedSwitcher(
              duration: MicroAnimations.veryFast,
              child: _isSaving
                  ? const SizedBox(
                      key: ValueKey('done_loading'),
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Done', key: ValueKey('done_text')),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GestureDetector(
            onTap: (_isSaving || _isCoverUploading) ? null : _showCoverOptions,
            child: Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    height: 140,
                    width: double.infinity,
                    child: coverUrl != null && coverUrl!.isNotEmpty
                        ? Image.network(
                            coverUrl!,
                            fit: BoxFit.cover,
                          )
                        : Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Color(0xFF3B1D5A),
                                  Color(0xFF090013),
                                ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                            ),
                          ),
                  ),
                ),
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: IndiagramTheme.neutralBlack.withOpacity(0.22),
                    ),
                  ),
                ),
                Positioned(
                  right: 12,
                  bottom: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      color: IndiagramTheme.neutralBlack.withOpacity(0.55),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_isCoverUploading)
                          const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(IndiagramTheme.textMain),
                            ),
                          )
                        else
                          const Icon(
                            Icons.photo_camera_outlined,
                            size: 15,
                            color: IndiagramTheme.textMain,
                          ),
                        const SizedBox(width: 6),
                        Text(
                          (coverUrl == null || coverUrl!.isEmpty) ? 'Add Cover' : 'Edit Cover',
                          style: const TextStyle(
                            color: IndiagramTheme.textMain,
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Profile Avatar
          Center(
            child: GestureDetector(
              onTap: _isSaving ? null : _changeAvatar,
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 48,
                    backgroundImage: avatarUrl != null
                        ? NetworkImage(avatarUrl!)
                        : null,
                    child: avatarUrl == null
                        ? const Icon(Icons.person, size: 40)
                        : null,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Theme.of(context).primaryColor,
                      ),
                      padding: const EdgeInsets.all(8),
                      child: const Icon(
                        Icons.camera_alt,
                        color: IndiagramTheme.textMain,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: _isSaving ? null : _changeAvatar,
              child: const Text('Edit picture or avatar'),
            ),
          ),
          const SizedBox(height: 24),

          // Name Field
          TextField(
            controller: _nameCtrl,
            enabled: !_isSaving,
            decoration: InputDecoration(
              labelText: 'Name',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Username Field
          TextField(
            controller: _usernameCtrl,
            enabled: !_isSaving,
            decoration: InputDecoration(
              labelText: 'Username',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Bio Field
          TextField(
            controller: _bioCtrl,
            enabled: !_isSaving,
            maxLines: 4,
            decoration: InputDecoration(
              labelText: 'Bio',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
