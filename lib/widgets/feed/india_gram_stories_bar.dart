import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:developer' as developer;
import '../../models/story.dart';
import '../../screens/story/story_viewer_screen.dart';
import '../../providers/story_controller.dart';
import '../../core/theme/indiagram_theme.dart';
import '../../features/stories/widgets/story_item.dart';

/// ✅ PART 4 — DECIDE RING COLOR
/// Helper function to determine if stories have unseen content
bool hasUnviewedStories(int total, int viewed) {
  return total > 0 && viewed < total;
}

/// India-Gram Stories Bar
/// 🟢 Reads directly from StoryController (database source of truth)
class IndiaGramStoriesBar extends StatelessWidget {
  final VoidCallback onAddStoryPressed;

  const IndiaGramStoriesBar({
    super.key,
    required this.onAddStoryPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Consumer<StoryController>(
      builder: (context, storyController, _) {
        final allStories = storyController.stories;
        final currentUserId = Supabase.instance.client.auth.currentUser?.id ?? '';
        final viewedStoryIds = storyController.viewedStoryIds;
        final myProfileAvatarUrl = storyController.currentUserAvatarUrl;
        
        developer.log('📊 StoriesBar BUILD: '
            'viewedStoryIds.length=${viewedStoryIds.length}, '
            'allStories.length=${allStories.length}');

        if (storyController.isLoading) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: SizedBox(
                height: 100,
                child: Center(
                  child: CircularProgressIndicator(
                    valueColor:
                        AlwaysStoppedAnimation(Colors.pink.withValues(alpha: 0.6)),
                  ),
                ),
              ),
            ),
          );
        }

        // 🟢 Group stories by user_id
        Map<String, List<Story>> storiesByUser = {};
        for (var story in allStories) {
          storiesByUser.putIfAbsent(story.userId, () => []).add(story);
        }

        final myStories = storiesByUser[currentUserId] ?? const <Story>[];
        final otherStoryEntries = storiesByUser.entries
            .where((entry) => entry.key != currentUserId)
            .toList();
        
        developer.log('📊 StoriesBar grouped: ${storiesByUser.length} users have stories');

        return Container(
          height: 108,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: 1 + otherStoryEntries.length,
            itemBuilder: (context, index) {
              // 🔵 YOUR STORY SECTION (always visible with + button)
              if (index == 0) {
                final hasMyStory = myStories.isNotEmpty;
                final myFirstStory = hasMyStory ? myStories.first : null;
                final myAvatarUrl =
                  (myFirstStory?.avatarUrl != null && myFirstStory!.avatarUrl!.isNotEmpty)
                    ? myFirstStory.avatarUrl!
                    : (myProfileAvatarUrl ?? '');
                final myAllViewed = hasMyStory
                    ? myStories.every((story) => viewedStoryIds.contains(story.id))
                    : true;

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: GestureDetector(
                    onTap: () {
                      if (!hasMyStory) {
                        onAddStoryPressed();
                        return;
                      }

                      Navigator.of(context).push(
                        PageRouteBuilder(
                          opaque: true,
                          barrierColor: Colors.transparent,
                          pageBuilder: (context, animation, secondaryAnimation) =>
                              StoryViewerScreen(
                                stories: myStories,
                                initialIndex: 0,
                              ),
                          transitionsBuilder: (context, animation,
                              secondaryAnimation, child) {
                            return FadeTransition(
                              opacity: animation,
                              child: child,
                            );
                          },
                        ),
                      );
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 62,
                          height: 62,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: hasMyStory && !myAllViewed
                                ? const LinearGradient(
                                    colors: [
                                      Color(0xFF3B1D5A),
                                      Color(0xFFFFB703),
                                      Color(0xFF2EC4B6),
                                    ],
                                  )
                                : null,
                            border: (hasMyStory && !myAllViewed)
                                ? null
                                : Border.all(
                                    color: IndiagramTheme.textSoft,
                                    width: 2,
                                  ),
                          ),
                          child: Stack(
                            children: [
                              Center(
                                child: myAvatarUrl.isNotEmpty
                                    ? ClipOval(
                                        child: Image.network(
                                          myAvatarUrl,
                                          width: hasMyStory && !myAllViewed ? 54 : 56,
                                          height: hasMyStory && !myAllViewed ? 54 : 56,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) => const Icon(
                                            Icons.person,
                                            color: IndiagramTheme.textMain,
                                            size: 28,
                                          ),
                                        ),
                                      )
                                    : const Icon(
                                        Icons.person,
                                        color: IndiagramTheme.textMain,
                                        size: 28,
                                      ),
                              ),
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: GestureDetector(
                                  onTap: onAddStoryPressed,
                                  child: Container(
                                    width: 20,
                                    height: 20,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: myAllViewed
                                          ? IndiagramTheme.saffron
                                          : IndiagramTheme.teal,
                                      border: Border.all(
                                        color: IndiagramTheme.neutralBlack,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.add,
                                      size: 14,
                                      color: IndiagramTheme.textMain,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Your story',
                          style: TextStyle(
                            color: IndiagramTheme.textSoft,
                            fontSize: 11,
                          ),
                          textAlign: TextAlign.center,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                );
              }

              final adjustedIndex = index - 1;
              if (adjustedIndex >= otherStoryEntries.length) return const SizedBox();

              final entry = otherStoryEntries[adjustedIndex];
              final userId = entry.key;
              final userStories = entry.value;
              final firstStory = userStories.first;
              
              // Check if all stories are viewed
              final allViewed = userStories.every((story) => viewedStoryIds.contains(story.id));
              final isYourStory = userId == currentUserId;
              
              developer.log(
                '${isYourStory ? "🔵 Your" : "👥 User"} story ${userId.substring(0, 8)}: '
                'stories=${userStories.length}, '
                'allViewed=$allViewed'
              );

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: StoryItem(
                  image: firstStory.avatarUrl ?? '',
                  name: isYourStory ? 'Your story' : (firstStory.username ?? 'Unknown'),
                  seen: allViewed,
                  onTap: () {
                    Navigator.of(context).push(
                      PageRouteBuilder(
                        opaque: true,
                        barrierColor: Colors.transparent,
                        pageBuilder: (context, animation, secondaryAnimation) =>
                            StoryViewerScreen(
                              stories: userStories,
                              initialIndex: 0,
                            ),
                        transitionsBuilder: (context, animation,
                            secondaryAnimation, child) {
                          return FadeTransition(
                            opacity: animation,
                            child: child,
                          );
                        },
                      ),
                    );
                  },
                ),
              );
            },
          ),
        );
      },
    );
  }
}
