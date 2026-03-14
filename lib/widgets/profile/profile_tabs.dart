import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/post_model.dart';
import '../../providers/navigation_provider.dart';
import '../../providers/post_provider.dart';
import '../../core/theme/indiagram_theme.dart';
import '../../utils/constants.dart';
import '../../utils/helpers.dart';

class ProfileTabs extends ConsumerStatefulWidget {
  final List<PostModel> posts;

  const ProfileTabs({
    super.key,
    required this.posts,
  });

  @override
  ConsumerState<ProfileTabs> createState() => _ProfileTabsState();
}

class _ProfileTabsState extends ConsumerState<ProfileTabs>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Tab Bar
        Container(
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: AppConstants.dividerColor,
                width: 1,
              ),
            ),
          ),
          child: TabBar(
            controller: _tabController,
            indicatorColor: AppConstants.textPrimaryColor,
            indicatorWeight: 1,
            tabs: const [
              Tab(
                icon: Icon(Icons.grid_on),
              ),
              Tab(
                icon: Icon(Icons.play_circle_outline),
              ),
            ],
          ),
        ),

        // Tab Views
        SizedBox(
          height: 400,
          child: TabBarView(
            controller: _tabController,
            children: [
              // Posts Grid Tab
              _PostsGrid(posts: widget.posts),
              // Videos Tab
              _VideosGrid(posts: widget.posts),
            ],
          ),
        ),
      ],
    );
  }
}

class _PostsGrid extends ConsumerWidget {
  final List<PostModel> posts;

  const _PostsGrid({required this.posts});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (posts.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.grid_on,
              size: 64,
              color: AppConstants.textSecondaryColor,
            ),
            SizedBox(height: 16),
            Text(
              AppStrings.noPosts,
              style: TextStyle(
                color: AppConstants.textSecondaryColor,
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(2),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
        childAspectRatio: 1,
      ),
      itemCount: posts.length,
      itemBuilder: (context, index) {
        final post = posts[index];
        return GestureDetector(
          onTap: () {
            final allPosts = ref.read(postsProvider);
            final postIndex = allPosts.indexWhere((p) => p.id == post.id);
            if (postIndex != -1) {
              ref.read(selectedPostIndexProvider.notifier).state = postIndex;
              ref.read(navigationIndexProvider.notifier).state = 0;
            }
          },
          child: Container(
            color: AppConstants.surfaceColor,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // For videos without thumbnail, show placeholder; otherwise show image
                if (post.type == PostType.video && post.thumbnailUrl.isEmpty)
                  const Center(
                    child: Icon(
                      Icons.videocam,
                      color: AppConstants.textSecondaryColor,
                      size: 40,
                    ),
                  )
                else
                  Image.network(
                    post.type == PostType.video 
                        ? post.thumbnailUrl 
                        : (post.thumbnailUrl.isNotEmpty ? post.thumbnailUrl : post.mediaUrl),
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: AppConstants.cardColor,
                        child: Icon(
                          post.type == PostType.video ? Icons.videocam : Icons.image,
                          color: AppConstants.textSecondaryColor,
                        ),
                      );
                    },
                  ),
                // Views Overlay
                Positioned(
                  bottom: 4,
                  right: 4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: IndiagramTheme.neutralBlack.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.play_arrow,
                          color: IndiagramTheme.textMain,
                          size: 12,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          Helpers.formatNumber(post.viewsCount),
                          style: const TextStyle(
                            color: IndiagramTheme.textMain,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _VideosGrid extends ConsumerWidget {
  final List<PostModel> posts;

  const _VideosGrid({required this.posts});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final videoPosts = posts.where((p) => p.type == PostType.video).toList();

    if (videoPosts.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.play_circle_outline,
              size: 64,
              color: AppConstants.textSecondaryColor,
            ),
            SizedBox(height: 16),
            Text(
              'No videos yet',
              style: TextStyle(
                color: AppConstants.textSecondaryColor,
                fontSize: 16,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(AppConstants.paddingMedium),
      itemCount: videoPosts.length,
      itemBuilder: (context, index) {
        final post = videoPosts[index];
        return GestureDetector(
          onTap: () {
            final allPosts = ref.read(postsProvider);
            final postIndex = allPosts.indexWhere((p) => p.id == post.id);
            if (postIndex != -1) {
              ref.read(selectedPostIndexProvider.notifier).state = postIndex;
              ref.read(navigationIndexProvider.notifier).state = 0;
            }
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: AppConstants.surfaceColor,
              borderRadius: BorderRadius.circular(AppConstants.borderRadius),
            ),
            child: Row(
              children: [
                // Thumbnail
                ClipRRect(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(AppConstants.borderRadius),
                    bottomLeft: Radius.circular(AppConstants.borderRadius),
                  ),
                  child: Container(
                    width: 100,
                    height: 140,
                    color: AppConstants.cardColor,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        // For videos without thumbnail, show placeholder
                        if (post.thumbnailUrl.isEmpty)
                          const Center(
                            child: Icon(
                              Icons.videocam,
                              color: AppConstants.textSecondaryColor,
                              size: 40,
                            ),
                          )
                        else
                          Image.network(
                            post.thumbnailUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                color: AppConstants.cardColor,
                                child: const Icon(
                                  Icons.play_circle_outline,
                                  size: 48,
                                  color: AppConstants.textSecondaryColor,
                                ),
                              );
                            },
                          ),
                        Center(
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: IndiagramTheme.neutralBlack.withOpacity(0.5),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.play_arrow,
                              color: IndiagramTheme.textMain,
                              size: 32,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Info
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          post.caption,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.3,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(
                              Icons.play_arrow,
                              size: 16,
                              color: AppConstants.textSecondaryColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              Helpers.formatNumber(post.viewsCount),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppConstants.textSecondaryColor,
                              ),
                            ),
                            const SizedBox(width: 16),
                            const Icon(
                              Icons.favorite,
                              size: 16,
                              color: AppConstants.textSecondaryColor,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              Helpers.formatNumber(post.likesCount),
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppConstants.textSecondaryColor,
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
          ),
        );
      },
    );
  }
}
