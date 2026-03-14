# 🚀 REALTIME PRIORITY CHECKLIST - What's Next

## Status: Likes ✅ DONE

### ✅ COMPLETED (Likes)
- [x] RealtimeService.listenToLikes() method
- [x] FeedController.updateLike() 
- [x] ProfileController.updateLike()
- [x] ProfileScreen wired to realtime likes
- [x] Disposal cleanup
- [x] Documentation

**How it works:**
```
User likes post → Database INSERT
  ↓
PostgreSQL broadcasts event
  ↓
listenToLikes() callback fires
  ↓
ProfileController.updateLike(postId, true)
  ↓
notifyListeners() → UI rebuilds instantly
```

---

## 🔥 NEXT PRIORITIES (Recommended Order)

### 1️⃣ COMMENTS REALTIME (Highest Priority)
**Why:** Users expect instant comment display (chat-like feel)

**Implementation:**
```dart
// In RealtimeService
void listenToComments({
  required void Function(Map<String, dynamic>) onNewComment,
}) {
  _commentsChannel = supabase.channel('comments-realtime')
    ..onPostgresChanges(
      event: PostgresChangeEvent.insert,
      table: 'comments',
      callback: (payload) {
        print('💬 New comment: ${payload.newRecord}');
        onNewComment(payload.newRecord);
      },
    )
    ..subscribe();
}

// Usage in ProfileScreen
_realtimeService.listenToComments(
  onNewComment: (data) {
    // Add comment to list
    // Increment comment count
  },
);
```

**Files to modify:**
- `lib/services/realtime_service.dart` - Add listenToComments()
- Create `lib/controllers/comment_controller.dart`
- `lib/screens/profile/profile_screen.dart` - Wire it up
- `lib/widgets/comment_bottom_sheet.dart` - Display realtime comments

**Effort:** ~2-3 hours

---

### 2️⃣ FOLLOWS REALTIME (Medium Priority)
**Why:** Users see follower counts update live

**Implementation:**
```dart
// In RealtimeService
void listenToFollows({
  required void Function(String userId, bool isFollow) onFollowChange,
}) {
  _followsChannel = supabase.channel('follows-realtime')
    ..onPostgresChanges(
      event: PostgresChangeEvent.insert,
      table: 'follows',
      callback: (payload) {
        final userId = payload.newRecord['following_id'];
        print('👥 New follow: $userId');
        onFollowChange(userId, true);
      },
    )
    ..onPostgresChanges(
      event: PostgresChangeEvent.delete,
      table: 'follows',
      callback: (payload) {
        final userId = payload.oldRecord['following_id'];
        print('👥 Unfollow: $userId');
        onFollowChange(userId, false);
      },
    )
    ..subscribe();
}

// ProfileController method
void updateFollowCount({required bool isFollow}) {
  followersCount += isFollow ? 1 : -1;
  notifyListeners();
}
```

**Files to modify:**
- `lib/services/realtime_service.dart` - Add listenToFollows()
- `lib/controllers/profile_controller.dart` - Add updateFollowCount()
- `lib/screens/profile/profile_screen.dart` - Wire it up

**Effort:** ~1-2 hours

---

### 3️⃣ NOTIFICATIONS REALTIME (Important but Complex)
**Why:** Notification bell should light up instantly

**Implementation:**
```dart
// NotificationController (new file)
class NotificationController extends ChangeNotifier {
  List<NotificationModel> notifications = [];

  void add(NotificationModel n) {
    notifications.insert(0, n);  // Newest first
    notifyListeners();
  }

  void markAsRead(String notificationId) {
    final index = notifications.indexWhere((n) => n.id == notificationId);
    if (index != -1) {
      notifications[index] = notifications[index].copyWith(isRead: true);
      notifyListeners();
    }
  }
}

// In RealtimeService
void listenToNotifications({
  required void Function(Map<String, dynamic>) onNewNotification,
}) {
  _notificationsChannel = supabase.channel('notifications-realtime')
    ..onPostgresChanges(
      event: PostgresChangeEvent.insert,
      table: 'notifications',
      callback: (payload) {
        print('🔔 New notification: ${payload.newRecord}');
        onNewNotification(payload.newRecord);
      },
    )
    ..subscribe();
}
```

**Files to modify:**
- Create `lib/controllers/notification_controller.dart`
- Create `lib/models/notification_model.dart` (if not exists)
- `lib/services/realtime_service.dart` - Add listenToNotifications()
- Create `lib/screens/notifications_screen.dart`

**Effort:** ~3-4 hours

---

## ⚠️ DO NOT MAKE REALTIME

These should use **polling or manual refresh** (Instagram pattern):

### ❌ Views Count
**Why:** Spam-proof, hard to track accurately
```dart
// Instead: Batch update every 5 minutes or on app resume
void _batchUpdateViews() async {
  // Fetch view counts once per session
}
```

### ❌ Stories
**Why:** Temporary content, ephemeral
```dart
// Instead: Poll every X seconds
Timer.periodic(Duration(seconds: 30), (_) {
  _loadStories();
});
```

### ❌ Search Results
**Why:** Too many results, expensive
```dart
// Instead: Manual search on demand
Future<List<UserModel>> search(String query) async {
  final res = await supabase.rpc('search_users', params: {'q': query});
  return UserModel.listFromJson(res);
}
```

### ❌ Profile Bio/Picture Edits
**Why:** Rare updates, not critical
```dart
// Instead: Refetch when user taps profile
Future<void> _refreshProfile() async {
  final profile = await supabase.from('profiles').select().single();
  // Update state
}
```

---

## Quick Start: Next Feature (Comments)

```bash
# 1. Add to RealtimeService
vim lib/services/realtime_service.dart
# Add listenToComments() method

# 2. Create CommentController
touch lib/controllers/comment_controller.dart

# 3. Wire in ProfileScreen
vim lib/screens/profile/profile_screen.dart
# Add: _realtimeService.listenToComments(...)

# 4. Update comment display
vim lib/widgets/comment_bottom_sheet.dart
# Use CommentController instead of FutureBuilder

# 5. Test
flutter run -d 907OPPM3057792
```

---

## Architecture Summary

```
┌─────────────────────────────────────────────┐
│         REALTIME ARCHITECTURE               │
└─────────────────────────────────────────────┘

Supabase PostgreSQL
    ↓ (LISTEN)
RealtimeService
    ├─ listenToPosts()
    ├─ listenToLikes()     ✅ DONE
    ├─ listenToComments()  🔲 NEXT
    ├─ listenToFollows()   🔲 NEXT
    └─ listenToNotifications() 🔲 FUTURE
    ↓
Controllers
    ├─ FeedController.updateLike()     ✅
    ├─ ProfileController.updateLike()  ✅
    ├─ CommentController.add()         🔲 NEXT
    ├─ ProfileController.updateFollowCount() 🔲 NEXT
    └─ NotificationController.add()    🔲 FUTURE
    ↓
Riverpod Providers
    ├─ feedControllerProvider.notifyListeners()
    ├─ profileControllerProvider.notifyListeners()
    ├─ commentControllerProvider.notifyListeners()
    ├─ notificationControllerProvider.notifyListeners()
    ↓
ConsumerWidget
    └─ Rebuilds with fresh data ✨
```

---

## Testing Checklist

### For Likes (Current)
- [ ] Like a post → count increases
- [ ] Unlike → count decreases  
- [ ] On another device → see update instantly
- [ ] Logs show: `💗 ProfileController: Like update`

### For Comments (Next)
- [ ] Post comment → appears instantly
- [ ] Comment count increases
- [ ] Other users see it immediately
- [ ] No page refresh needed

### For Follows (Next)
- [ ] Follow user → follower count +1
- [ ] Unfollow → follower count -1
- [ ] Instant on home feed profile preview
- [ ] Sync across devices

### For Notifications (Future)
- [ ] Someone likes your post → notification appears
- [ ] Someone comments → notification appears
- [ ] Someone follows → notification appears
- [ ] Badge count updates

---

## Performance Monitoring

Track realtime health:

```dart
// In RealtimeService, add metrics
int _eventCount = 0;
DateTime _lastEvent = DateTime.now();

void _trackEvent() {
  _eventCount++;
  _lastEvent = DateTime.now();
  
  if (_eventCount % 100 == 0) {
    print('📊 Realtime: $_eventCount events, last update: $_lastEvent');
  }
}
```

Check Supabase metrics:
- Database → Realtime → Connections (should see 1 per device)
- Database → Realtime → Messages sent (should see spike on like/comment)
- Network → Bandwidth → Should be minimal

---

## Summary

| Feature | Status | Effort | Next? |
|---------|--------|--------|-------|
| Likes | ✅ Done | 3h | No |
| Comments | 🔲 Planned | 2-3h | **YES** |
| Follows | 🔲 Planned | 1-2h | Later |
| Notifications | 🔲 Planned | 3-4h | Later |
| Views | ❌ No | - | Poll only |
| Stories | ❌ No | - | Poll only |

**Recommended next action:** Implement Comments realtime (highest UX impact)
