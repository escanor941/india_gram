import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/indiagram_theme.dart';
import '../../providers/follow_provider.dart';
import '../../utils/constants.dart';

/// Follow/Unfollow button
/// 
/// Usage:
/// ```dart
/// FollowButton(userId: otherUserId)
/// ```
class FollowButton extends ConsumerWidget {
  final String userId;
  final bool isOwnProfile;
  final VoidCallback? onFollowChanged;

  const FollowButton({
    super.key,
    required this.userId,
    this.isOwnProfile = false,
    this.onFollowChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final followState = ref.watch(followProvider(userId));

    // Don't show button on own profile
    if (isOwnProfile) {
      return const SizedBox(
        width: double.infinity,
        height: 44,
        child: OutlinedButton(
          onPressed: null,
          child: Text('Your Profile'),
        ),
      );
    }

    // Loading state
    if (followState.isLoading) {
      return const SizedBox(
        width: double.infinity,
        height: 44,
        child: ElevatedButton(
          onPressed: null,
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    // Following / Not following states
    if (followState.isFollowing) {
      return SizedBox(
        width: double.infinity,
        height: 44,
        child: OutlinedButton(
          onPressed: () async {
            await ref.read(followProvider(userId).notifier).unfollow();
            onFollowChanged?.call();
          },
          style: OutlinedButton.styleFrom(
            foregroundColor: AppConstants.textPrimaryColor,
            side: const BorderSide(color: AppConstants.primaryColor),
          ),
          child: const Text('Following'),
        ),
      );
    } else {
      return SizedBox(
        width: double.infinity,
        height: 44,
        child: ElevatedButton(
          onPressed: () async {
            await ref.read(followProvider(userId).notifier).follow();
            onFollowChanged?.call();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppConstants.primaryColor,
            foregroundColor: IndiagramTheme.textMain,
          ),
          child: const Text('Follow'),
        ),
      );
    }
  }
}

/// Compact follow button (smaller, icon-based)
/// 
/// Usage:
/// ```dart
/// CompactFollowButton(userId: otherUserId)
/// ```
class CompactFollowButton extends ConsumerWidget {
  final String userId;
  final VoidCallback? onFollowChanged;

  const CompactFollowButton({
    super.key,
    required this.userId,
    this.onFollowChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final followState = ref.watch(followProvider(userId));

    if (followState.isLoading) {
      return SizedBox(
        width: 44,
        height: 44,
        child: ElevatedButton(
          onPressed: null,
          style: ElevatedButton.styleFrom(
            padding: EdgeInsets.zero,
          ),
          child: const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    if (followState.isFollowing) {
      return SizedBox(
        width: 44,
        height: 44,
        child: OutlinedButton(
          onPressed: () async {
            await ref.read(followProvider(userId).notifier).unfollow();
            onFollowChanged?.call();
          },
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
          ),
          child: const Icon(Icons.person_remove_outlined, size: 20),
        ),
      );
    } else {
      return SizedBox(
        width: 44,
        height: 44,
        child: ElevatedButton(
          onPressed: () async {
            await ref.read(followProvider(userId).notifier).follow();
            onFollowChanged?.call();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppConstants.primaryColor,
            foregroundColor: IndiagramTheme.textMain,
            padding: EdgeInsets.zero,
          ),
          child: const Icon(Icons.person_add_outlined, size: 20),
        ),
      );
    }
  }
}

/// Follow/Unfollow button with error handling
/// 
/// Shows snackbar on error
class FollowButtonWithError extends ConsumerStatefulWidget {
  final String userId;
  final bool isOwnProfile;

  const FollowButtonWithError({
    super.key,
    required this.userId,
    this.isOwnProfile = false,
  });

  @override
  ConsumerState<FollowButtonWithError> createState() =>
      _FollowButtonWithErrorState();
}

class _FollowButtonWithErrorState extends ConsumerState<FollowButtonWithError> {
  String? _lastShownError;

  @override
  Widget build(BuildContext context) {
    final followState = ref.watch(followProvider(widget.userId));

    if (followState.error != null && followState.error != _lastShownError) {
      _lastShownError = followState.error;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final messenger = ScaffoldMessenger.of(context);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
          SnackBar(
            content: Text(followState.error!),
            duration: const Duration(seconds: 2),
          ),
        );
      });
    } else if (followState.error == null) {
      _lastShownError = null;
    }

    if (widget.isOwnProfile) {
      return const SizedBox(
        width: double.infinity,
        height: 44,
        child: OutlinedButton(
          onPressed: null,
          child: Text('Your Profile'),
        ),
      );
    }

    if (followState.isLoading) {
      return const SizedBox(
        width: double.infinity,
        height: 44,
        child: ElevatedButton(
          onPressed: null,
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    if (followState.isFollowing) {
      return SizedBox(
        width: double.infinity,
        height: 44,
        child: OutlinedButton(
          onPressed: () {
            ref.read(followProvider(widget.userId).notifier).unfollow();
          },
          style: OutlinedButton.styleFrom(
            foregroundColor: AppConstants.textPrimaryColor,
            side: const BorderSide(color: AppConstants.primaryColor),
          ),
          child: const Text('Following'),
        ),
      );
    } else {
      return SizedBox(
        width: double.infinity,
        height: 44,
        child: ElevatedButton(
          onPressed: () {
            ref.read(followProvider(widget.userId).notifier).follow();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppConstants.primaryColor,
            foregroundColor: IndiagramTheme.textMain,
          ),
          child: const Text('Follow'),
        ),
      );
    }
  }
}
