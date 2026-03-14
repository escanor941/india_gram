import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/post_model.dart';
import '../../providers/discover_provider.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/post_provider.dart';
import '../../utils/constants.dart';
import '../search_screen.dart';
import '../post_detail_screen.dart';
import '../../core/theme/indiagram_theme.dart';

class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final remaining = _scrollController.position.maxScrollExtent -
        _scrollController.position.pixels;
    if (remaining < 700) {
      ref.read(discoverProvider.notifier).loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ref = this.ref;
    final discoverState = ref.watch(discoverProvider);
    final posts = discoverState.posts;

    Future<void> handleRefresh() async {
      await ref.read(discoverProvider.notifier).refresh();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Discover'),
        actions: [
          IconButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Search (UI only)'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
            icon: const Icon(Icons.search),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: IndiagramTheme.saffron,
        backgroundColor: IndiagramTheme.surface,
        onRefresh: handleRefresh,
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(AppConstants.paddingMedium),
                child: GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const SearchScreen(),
                      ),
                    );
                  },
                  child: TextField(
                    enabled: false,
                    decoration: InputDecoration(
                      hintText: AppStrings.searchPlaceholder,
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: AppConstants.surfaceColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: Row(
                  children: [
                    const Icon(
                      Icons.public,
                      color: IndiagramTheme.saffron,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      discoverState.rankingMode == DiscoverRankingMode.smart
                          ? 'Public Discovery · Smart'
                          : 'Public Discovery · Trending',
                      style: const TextStyle(
                        color: IndiagramTheme.textSoft,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Smart'),
                      selected: discoverState.rankingMode ==
                          DiscoverRankingMode.smart,
                      onSelected: (_) {
                        ref
                            .read(discoverProvider.notifier)
                            .setRankingMode(DiscoverRankingMode.smart);
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Trending'),
                      selected: discoverState.rankingMode ==
                          DiscoverRankingMode.trending,
                      onSelected: (_) {
                        ref
                            .read(discoverProvider.notifier)
                            .setRankingMode(DiscoverRankingMode.trending);
                      },
                    ),
                    ChoiceChip(
                      label: const Text('All'),
                      selected: discoverState.selectedHashtag == null,
                      onSelected: (_) {
                        ref.read(discoverProvider.notifier).selectHashtag(null);
                      },
                    ),
                    ...discoverState.availableHashtags.map(
                      (tag) => ChoiceChip(
                        label: Text('#$tag'),
                        selected: discoverState.selectedHashtag == tag,
                        onSelected: (_) {
                          ref
                              .read(discoverProvider.notifier)
                              .selectHashtag(tag);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (discoverState.isLoading && posts.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: CircularProgressIndicator(
                    color: IndiagramTheme.saffron,
                  ),
                ),
              )
            else if (discoverState.error != null && posts.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _ErrorState(
                  message: discoverState.error!,
                  onRetry: () =>
                      ref.read(discoverProvider.notifier).loadInitial(),
                ),
              )
            else if (posts.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyState(),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(2, 0, 2, 90),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      return _DiscoverTile(post: posts[index]);
                    },
                    childCount: posts.length,
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 2,
                    mainAxisSpacing: 2,
                    childAspectRatio: 1,
                  ),
                ),
              ),
            if (discoverState.isLoadingMore)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 20),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: IndiagramTheme.saffron,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DiscoverTile extends StatelessWidget {
  final PostModel post;

  const _DiscoverTile({required this.post});

  @override
  Widget build(BuildContext context) {
    final container = ProviderScope.containerOf(context, listen: false);
    final discoverNotifier = container.read(discoverProvider.notifier);
    final postsNotifier = container.read(postsProvider.notifier);
    final navNotifier = container.read(navigationIndexProvider.notifier);
    final discoverReelNotifier =
        container.read(selectedDiscoverReelIdProvider.notifier);

    final isVideo = post.type == PostType.video;
    final mediaPreview = isVideo
        ? (post.thumbnailUrl.isNotEmpty ? post.thumbnailUrl : post.mediaUrl)
        : post.mediaUrl;

    return InkWell(
      onTap: () {
        discoverNotifier.incrementViewCount(post.id);

        // Ensure post detail/reels always has this post in central state.
        postsNotifier.upsertPosts([post]);

        if (isVideo) {
          discoverReelNotifier.state = post.id;
          navNotifier.state = 3;
          return;
        }

        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PostDetailScreen(postId: post.id),
          ),
        );
      },
      child: Container(
        color: AppConstants.surfaceColor,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              mediaPreview,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  color: AppConstants.cardColor,
                  child: Icon(
                    isVideo ? Icons.videocam : Icons.image,
                    color: AppConstants.textSecondaryColor,
                  ),
                );
              },
            ),
            Positioned(
              bottom: 6,
              left: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: IndiagramTheme.neutralBlack.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '${post.viewsCount}',
                  style: const TextStyle(
                    color: IndiagramTheme.textMain,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            if (isVideo)
              Positioned(
                top: 6,
                right: 6,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  decoration: BoxDecoration(
                    color: IndiagramTheme.neutralBlack.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Icon(
                    Icons.play_arrow,
                    size: 14,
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

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.error_outline,
              color: AppConstants.textSecondaryColor,
              size: 48,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: IndiagramTheme.textSoft),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: IndiagramTheme.saffron,
                foregroundColor: IndiagramTheme.neutralBlack,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.public_off,
            color: AppConstants.textSecondaryColor,
            size: 48,
          ),
          SizedBox(height: 10),
          Text(
            'No public posts yet',
            style: TextStyle(
              color: IndiagramTheme.textSoft,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
