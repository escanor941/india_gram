import 'package:flutter_riverpod/flutter_riverpod.dart';

// Navigation state provider
final navigationIndexProvider = StateProvider<int>((ref) => 0);

// Selected post index for reel feed
final selectedPostIndexProvider = StateProvider<int>((ref) => 0);

// Selected discover reel post id for opening in vertical reels mode
final selectedDiscoverReelIdProvider = StateProvider<String?>((ref) => null);

// Incrementing signal used to request Home feed scroll-to-top.
final homeScrollToTopSignalProvider = StateProvider<int>((ref) => 0);

// Video mute state
final videoMuteProvider = StateProvider<bool>((ref) => false);
