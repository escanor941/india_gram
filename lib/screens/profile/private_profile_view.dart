import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/follow_service_v2.dart';
import '../../core/theme/indiagram_theme.dart';
import '../../core/animation/micro_animations.dart';

class PrivateProfileView extends ConsumerStatefulWidget {
  final String username;
  final String avatarUrl;
  final String profileUserId;
  final VoidCallback? onFollowStatusChanged; // Notify parent to reload

  const PrivateProfileView({
    required this.username,
    required this.avatarUrl,
    required this.profileUserId,
    this.onFollowStatusChanged,
    super.key,
  });

  @override
  ConsumerState<PrivateProfileView> createState() =>
      _PrivateProfileViewState();
}

class _PrivateProfileViewState extends ConsumerState<PrivateProfileView> {
  late FollowServiceV2 _followService;
  String? _followStatus; // null (no relation) | 'pending' (request sent) | 'approved' (following)
  bool _isLoading = false;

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
    _followService = FollowServiceV2();
    _loadFollowStatus();
  }

  Future<void> _loadFollowStatus() async {
    try {
      final status = await _followService.getFollowStatus(widget.profileUserId);
      if (mounted) {
        setState(() {
          _followStatus = status;
        });
        debugPrint('🔍 PRIVATE VIEW: Loaded follow status = $status for user ${widget.profileUserId}');
      }
    } catch (e) {
      debugPrint('Error loading follow status: $e');
    }
  }

  Future<void> _handleFollowRequest() async {
    setState(() => _isLoading = true);

    try {
      await _followService.followUser(widget.profileUserId);

      await _loadFollowStatus();
      widget.onFollowStatusChanged?.call();

      if (mounted) {
        _showSnackBar(
          'Follow request sent!',
          duration: const Duration(seconds: 2),
        );
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Error: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleCancelRequest() async {
    setState(() => _isLoading = true);

    try {
      debugPrint('🔴 CANCELING follow request...');
      await _followService.unfollowUser(widget.profileUserId);
      debugPrint('✅ Unfollow succeeded');

      debugPrint('🔄 RELOADING follow status...');
      await _loadFollowStatus();
      debugPrint('✅ Follow status reloaded');
      
      widget.onFollowStatusChanged?.call();

      if (mounted) {
        _showSnackBar(
          'Follow request cancelled',
          duration: const Duration(seconds: 2),
        );
      }
    } catch (e) {
      debugPrint('❌ Error canceling: $e');
      if (mounted) {
        _showSnackBar('Error: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    debugPrint('🔍 PRIVATE VIEW BUILD: username=${widget.username}, followStatus=$_followStatus');
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            floating: true,
            snap: true,
            title: Text(widget.username),
            centerTitle: true,
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              children: [
                const SizedBox(height: 60),
                // Avatar
                Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    image: widget.avatarUrl.isNotEmpty
                        ? DecorationImage(
                            image: NetworkImage(widget.avatarUrl),
                            fit: BoxFit.cover,
                          )
                        : null,
                    color: IndiagramTheme.surface,
                  ),
                  child: widget.avatarUrl.isEmpty
                      ? const Icon(
                          Icons.person,
                          size: 50,
                          color: IndiagramTheme.textSoft,
                        )
                      : null,
                ),
                const SizedBox(height: 24),
                // Username
                Text(
                  widget.username,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 40),
                // Lock icon
                const Icon(
                  Icons.lock,
                  size: 56,
                  color: IndiagramTheme.textSoft,
                ),
                const SizedBox(height: 20),
                // Title
                const Text(
                  'This Account is Private',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                // Description
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    'Follow this account to see their photos and videos.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color: IndiagramTheme.textSoft,
                    ),
                  ),
                ),
                const Spacer(),
                // Follow or Cancel Request button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: SizedBox(
                    width: double.infinity,
                    child: _buildFollowButton(),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Build follow button based on follow status
  /// status: null (no relation) | 'pending' (request sent) | 'approved' (following)
  Widget _buildFollowButton() {
    debugPrint('🔍 _buildFollowButton: followStatus=$_followStatus');
    switch (_followStatus) {
      case null:
        // Show "Follow" button
        return _PressScale(
          enabled: !_isLoading,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _handleFollowRequest,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: IndiagramTheme.textMain,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: _isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(IndiagramTheme.textMain),
                    ),
                  )
                : const Text(
                    'Follow',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        );

      case 'pending':
        // Show "Cancel Request" button
        return _PressScale(
          enabled: !_isLoading,
          child: OutlinedButton(
            onPressed: _isLoading ? null : _handleCancelRequest,
            style: OutlinedButton.styleFrom(
              side: const BorderSide(
                color: Colors.red,
                width: 1.5,
              ),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: _isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.red),
                    ),
                  )
                : const Text(
                    'Cancel Request',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.red,
                    ),
                  ),
          ),
        );

      case 'approved':
        // User approved to follow, show unfollow option
        return _PressScale(
          enabled: !_isLoading,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _handleCancelRequest,
            style: ElevatedButton.styleFrom(
              backgroundColor: IndiagramTheme.surface,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: _isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(IndiagramTheme.textMain),
                    ),
                  )
                : const Text(
                    'Unfollow',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: IndiagramTheme.textMain,
                    ),
                  ),
          ),
        );

      default:
        // Default: show Follow button (shouldn't reach here)
        return _PressScale(
          enabled: !_isLoading,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _handleFollowRequest,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: IndiagramTheme.textMain,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text(
              'Follow',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
    }
  }
}

class _PressScale extends StatefulWidget {
  final Widget child;
  final bool enabled;

  const _PressScale({
    required this.child,
    this.enabled = true,
  });

  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: widget.enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: widget.enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: widget.enabled ? () => setState(() => _pressed = false) : null,
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1,
        duration: MicroAnimations.veryFast,
        curve: MicroAnimations.pulseCurve,
        child: widget.child,
      ),
    );
  }
}
