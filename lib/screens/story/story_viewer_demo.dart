import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../models/story.dart';
import '../../screens/story/story_viewer_screen.dart';
import '../../core/theme/indiagram_theme.dart';

/// Demo screen to test the story viewer functionality
class StoryViewerDemo extends StatelessWidget {
  // Sample stories for testing
  static final List<Story> sampleStories = [
    Story(
      id: '1',
      userId: 'user1',
      mediaUrl:
          'https://images.unsplash.com/photo-1495521821757-a1efb6729352?w=800&h=800&fit=crop',
      mediaType: 'image',
      username: 'sarah_adventure',
      avatarUrl:
          'https://api.dicebear.com/7.x/avataaars/svg?seed=sarah_adventure',
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(hours: 24)),
      seenBy: [],
    ),
    Story(
      id: '2',
      userId: 'user2',
      mediaUrl:
          'https://images.unsplash.com/photo-1506905925346-21bda4d32df4?w=800&h=800&fit=crop',
      mediaType: 'image',
      username: 'john_photography',
      avatarUrl: 'https://api.dicebear.com/7.x/avataaars/svg?seed=john_photo',
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(hours: 24)),
      seenBy: [],
    ),
    Story(
      id: '3',
      userId: 'user3',
      mediaUrl:
          'https://images.unsplash.com/photo-1469854523086-cc02fe5d8800?w=800&h=800&fit=crop',
      mediaType: 'image',
      username: 'emily_travels',
      avatarUrl: 'https://api.dicebear.com/7.x/avataaars/svg?seed=emily_travel',
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(hours: 24)),
      seenBy: [],
    ),
    Story(
      id: '4',
      userId: 'user4',
      mediaUrl:
          'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?w=800&h=800&fit=crop',
      mediaType: 'image',
      username: 'mike_lifestyle',
      avatarUrl: 'https://api.dicebear.com/7.x/avataaars/svg?seed=mike_life',
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(hours: 24)),
      seenBy: [],
    ),
    Story(
      id: '5',
      userId: 'user5',
      mediaUrl:
          'https://images.unsplash.com/photo-1438761681033-6461ffad8d80?w=800&h=800&fit=crop',
      mediaType: 'image',
      username: 'alex_creative',
      avatarUrl: 'https://api.dicebear.com/7.x/avataaars/svg?seed=alex_creative',
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(hours: 24)),
      seenBy: [],
    ),
  ];

  const StoryViewerDemo({super.key});

  void _openStories(BuildContext context, int startIndex) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StoryViewerScreen(
          stories: sampleStories,
          initialIndex: startIndex,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: IndiagramTheme.background,
      appBar: AppBar(
        title: const Text('Story Viewer Demo'),
        backgroundColor: IndiagramTheme.background,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Tap any story to test the viewer:',
              style: TextStyle(
                color: IndiagramTheme.textSoft,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 16),
            // Horizontal scroll of story circles
            SizedBox(
              height: 100,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: sampleStories.length,
                itemBuilder: (context, index) {
                  final story = sampleStories[index];
                  
                  // 🔵 STORY RING LOGIC: Pink = unseen, Blue = all seen
                  final currentUserId = Supabase.instance.client.auth.currentUser?.id ?? '';
                  final hasUnseenStory = story.seenBy.contains(currentUserId) == false;
                  final storyRingColor = hasUnseenStory ? Colors.pink : Colors.blue;
                  
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: GestureDetector(
                      onTap: () => _openStories(context, index),
                      child: Column(
                        children: [
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: storyRingColor,
                                width: 2,
                              ),
                              image: story.avatarUrl != null && story.avatarUrl!.isNotEmpty
                                  ? DecorationImage(
                                      image: NetworkImage(story.avatarUrl!),
                                      fit: BoxFit.cover,
                                    )
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: 80,
                            child: Text(
                              story.username ?? 'Unknown',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: IndiagramTheme.textMain,
                                fontSize: 12,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'Features to Test:',
              style: TextStyle(
                color: IndiagramTheme.textMain,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _buildFeatureItem(
              '✅ Full-screen immersive UI',
              'Story takes up entire screen with black background',
            ),
            _buildFeatureItem(
              '✅ Tap Left / Right Navigation',
              'Tap left side to go previous, right side for next',
            ),
            _buildFeatureItem(
              '✅ Auto-Advance',
              'Each story auto-advances after 5 seconds',
            ),
            _buildFeatureItem(
              '✅ Swipe Down to Close',
              'Swipe down vertically to return to this demo',
            ),
            _buildFeatureItem(
              '✅ Progress Bar',
              'Shows current story progress at top',
            ),
            _buildFeatureItem(
              '✅ Avatar + Username Header',
              'Each story displays creator info',
            ),
            const SizedBox(height: 32),
            const Text(
              'Test Checklist:',
              style: TextStyle(
                color: IndiagramTheme.textMain,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _buildChecklistItem(
              '[ ] Tap story circle to open viewer',
            ),
            _buildChecklistItem(
              '[ ] Progress bar animates at top',
            ),
            _buildChecklistItem(
              '[ ] Auto-advances to next story after 5 seconds',
            ),
            _buildChecklistItem(
              '[ ] Tap right side to go to next story',
            ),
            _buildChecklistItem(
              '[ ] Tap left side to go to previous story',
            ),
            _buildChecklistItem(
              '[ ] Last story auto-closes when done',
            ),
            _buildChecklistItem(
              '[ ] Swipe down closes the viewer',
            ),
            _buildChecklistItem(
              '[ ] Avatar and username display correctly',
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureItem(String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: IndiagramTheme.surface,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: IndiagramTheme.textMain,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: const TextStyle(
                color: IndiagramTheme.textSoft,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChecklistItem(String item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        item,
        style: const TextStyle(
          color: IndiagramTheme.textSoft,
          fontSize: 12,
        ),
      ),
    );
  }
}
