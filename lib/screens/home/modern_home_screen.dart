import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:provider/provider.dart' as provider_pkg;

import '../../providers/post_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/story_controller.dart';
import '../../widgets/feed/india_gram_stories_bar.dart';
import '../../widgets/feed/empty_feed_state.dart';
import '../../features/feed/widgets/feed_card.dart';
import '../../widgets/story_upload_sheet.dart';
import '../messages/inbox_screen.dart';
import '../notifications/notifications_screen.dart';
import '../../core/theme/indiagram_theme.dart';

/// Modern India-Gram Feed
/// Shows stories bar followed by feed posts in a scrollable list
class ModernHomeScreen extends ConsumerStatefulWidget {
  const ModernHomeScreen({super.key});

  @override
  ConsumerState<ModernHomeScreen> createState() => _ModernHomeScreenState();
}

class _ModernHomeScreenState extends ConsumerState<ModernHomeScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _isLoadingMore = false;
  bool _isInitialLoading = true;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    debugPrint('🏠 ModernHomeScreen.initState() called');
    _scrollController.addListener(_onScroll);

    // Prime initial content so first paint is a polished loading state.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _primeInitialContent();
    });
  }

  Future<void> _primeInitialContent() async {
    try {
      await Future.wait([
        _loadStoriesFromDatabase(),
        ref.read(postsProvider.notifier).refresh(),
      ]);
    } catch (_) {
      // Keep UI resilient even if one source fails.
    } finally {
      if (mounted) {
        setState(() => _isInitialLoading = false);
      }
    }
  }

  /// 🟢 CRITICAL: Fetch stories and rings from database
  /// This is the ONLY source for story ring colors
  Future<void> _loadStoriesFromDatabase() async {
    try {
      debugPrint('📊🎬 ModernHomeScreen._loadStoriesFromDatabase() CALLED');
      final storyController = provider_pkg.Provider.of<StoryController>(
        context,
        listen: false,
      );
      debugPrint('📊🎬 Got StoryController, about to call fetchStories()');
      await storyController.fetchStories();
      debugPrint('📊🎬 fetchStories() completed');

      // ✅ Load viewed story IDs for ring color logic
      debugPrint('📊🎬 Loading viewed story IDs...');
      await storyController.loadViewedStoryIds();
      debugPrint('📊🎬 loadViewedStoryIds() completed');
      debugPrint('✅ Stories and view data loaded from database');
    } catch (e) {
      debugPrint('❌ Error loading stories: $e');
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// Load more posts when scrolling near bottom
  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 500) {
      if (!_isLoadingMore) {
        _loadMorePosts();
      }
    }
  }

  Future<void> _loadMorePosts() async {
    if (!mounted) return;
    setState(() => _isLoadingMore = true);

    try {
      await ref.read(postsProvider.notifier).loadMore();
    } finally {
      if (mounted) {
        setState(() => _isLoadingMore = false);
      }
    }
  }

  Future<void> _scrollToTop() async {
    if (!_scrollController.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.jumpTo(0);
        }
      });
      return;
    }

    await _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  void _onAddStoryPressed() {
    // Show story upload sheet
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => const StoryUploadSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(homeScrollToTopSignalProvider, (previous, next) {
      if (previous == next) return;
      _scrollToTop();
    });

    final posts = ref.watch(postsProvider);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: IndiagramTheme.background,
        elevation: 0,
        title: const Text(
          'India-Gram',
          style: TextStyle(
            color: IndiagramTheme.textMain,
            fontSize: 28,
            fontWeight: FontWeight.bold,
            fontStyle: FontStyle.italic,
          ),
        ),
        centerTitle: false,
        actions: [
          // Like/Heart icon for notifications
          IconButton(
            icon: const Icon(Icons.favorite_border,
                color: IndiagramTheme.textMain),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              );
            },
          ),
          // Message icon
          IconButton(
            icon: const Icon(Icons.send, color: IndiagramTheme.textMain),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const InboxScreen()),
              );
            },
          ),
        ],
      ),
      body: _isInitialLoading && posts.isEmpty
          ? _buildFeedSkeleton()
          : posts.isEmpty
              ? EmptyFeedState(
                  onExplorePressed: () {
                    ref.read(navigationIndexProvider.notifier).state = 1;
                  },
                  onCreatePressed: () {
                    ref.read(navigationIndexProvider.notifier).state = 2;
                  },
                )
              : RefreshIndicator(
                  color: IndiagramTheme.saffron,
                  backgroundColor: IndiagramTheme.surface,
                  strokeWidth: 3,
                  displacement: 56,
                  onRefresh: () async {
                    debugPrint('🔄 [ModernHome] Manual refresh triggered');
                    if (mounted) {
                      setState(() => _isRefreshing = true);
                    }
                    try {
                      await ref.read(postsProvider.notifier).refresh();
                    } finally {
                      if (mounted) {
                        setState(() => _isRefreshing = false);
                      }
                    }
                  },
                  child: ListView.builder(
                    controller: _scrollController,
                    itemCount: posts.length + 2,
                    itemBuilder: (context, index) {
                      // Stories at top
                      if (index == 0) {
                        return Column(
                          children: [
                            if (_isRefreshing)
                              const LinearProgressIndicator(minHeight: 2),
                            IndiaGramStoriesBar(
                              onAddStoryPressed: _onAddStoryPressed,
                            ),
                            const Divider(height: 1),
                          ],
                        );
                      }

                      if (index == posts.length + 1) {
                        if (_isLoadingMore) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Center(
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              ),
                            ),
                          );
                        }
                        return const SizedBox(height: 12);
                      }

                      final postId = posts[index - 1].id;

                      print('🏠 FEED POST ID = $postId');

                      return FeedCard(postId: postId);
                    },
                  ),
                ),
    );
  }

  Widget _buildFeedSkeleton() {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      children: [
        const SizedBox(height: 8),
        const LinearProgressIndicator(minHeight: 2),
        const SizedBox(height: 14),
        ...List.generate(3, (_) => _buildSkeletonCard()),
      ],
    );
  }

  Widget _buildSkeletonCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Container(
        decoration: BoxDecoration(
          color: IndiagramTheme.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: IndiagramTheme.purple,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    width: 120,
                    height: 10,
                    decoration: BoxDecoration(
                      color: IndiagramTheme.purple,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              height: 220,
              color: IndiagramTheme.neutralBlack,
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Container(
                width: double.infinity,
                height: 10,
                decoration: BoxDecoration(
                  color: IndiagramTheme.purple,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
