# 🔵 HOW TO USE IN STORIES BAR (NEXT STEP)

## Current State
The story marking system is now complete. To show the correct ring colors, update the stories bar.

## Step 1: Update Stories Bar to Check Ring Status

File: `lib/widgets/feed/india_gram_stories_bar.dart`

Replace the current ring color logic:
```dart
// 🔵 Determine ring color: pink (has unseen) or blue (all seen)
final hasUnseenStory = !userStories.every(
  (story) => story.seenBy.contains(currentUserId),
);
final ringColor = hasUnseenStory ? Colors.pink : Colors.blue;
```

With the exact implementation:
```dart
// 🔵 EXACT IMPLEMENTATION: Determine ring color using SQL
// Pink = has unseen stories, Blue = all viewed
final storyService = StoryService();
final hasUnseen = await storyService.hasUnseenStories(userId);
final ringColor = hasUnseen ? Colors.pink : Colors.blue;
```

## Step 2: If Using FutureBuilder

```dart
FutureBuilder<bool>(
  future: StoryService().hasUnseenStories(userId),
  builder: (context, snapshot) {
    final hasUnseen = snapshot.data ?? true;
    final ringColor = hasUnseen ? Colors.pink : Colors.blue;
    
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: ringColor,
          width: 2,
        ),
      ),
      child: // ... avatar
    );
  },
)
```

## Step 3: If Using Provider/StateNotifier

```dart
// In your story provider
final ringColorProvider = FutureProvider.family<Color, String>((ref, userId) async {
  final storyService = StoryService();
  final hasUnseen = await storyService.hasUnseenStories(userId);
  return hasUnseen ? Colors.pink : Colors.blue;
});

// In UI
Consumer(
  builder: (context, ref, _) {
    final ringColor = ref.watch(ringColorProvider(userId));
    // Use ringColor...
  },
)
```

## Key Points

✅ Call `hasUnseenStories(profileUserId)` to check ring status  
✅ Pink = user has unseen stories from that person  
✅ Blue = user has viewed ALL active stories  
✅ Checks active stories only (expires_at > NOW)  
✅ Uses SQL for accuracy (no stale data)  

## Example Integration

```dart
// In stories bar, for each user's ring:
for (final userId in userIds) {
  final hasUnseen = await storyService.hasUnseenStories(userId);
  
  Container(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(
        color: hasUnseen ? Colors.pink : Colors.blue,
        width: 2,
      ),
    ),
    // ... rest of ring UI
  )
}
```

## Testing

1. View all stories of a user → ring turns BLUE ✅
2. Wait for new story to be uploaded → ring turns PINK ✅
3. Logout/Login → ring shows correct status ✅
4. Close and reopen app → ring persists correctly ✅

## Files Ready for Integration

- [x] Story viewer marks stories: `lib/screens/story/story_viewer_screen.dart`
- [x] SQL functions: `supabase/migrations/008_story_functions.sql`
- [x] Service methods: `lib/services/story_service.dart`
- [ ] Stories bar ring color: `lib/widgets/feed/india_gram_stories_bar.dart` (NEXT)

Ready to implement? Update the stories bar with the ring color logic above! 🚀
