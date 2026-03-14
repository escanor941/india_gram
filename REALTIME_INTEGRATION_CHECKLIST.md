# ✅ Real-Time Features Integration Checklist

## Pre-Integration

- [ ] Supabase Realtime enabled on project
  - Go to Supabase dashboard → Settings → Realtime
  - Enable for `likes` table
  - Enable for `post_comments` table

- [ ] RLS policies allow SELECT
  - [ ] `likes` table: Users can SELECT all rows
  - [ ] `post_comments` table: Users can SELECT all rows
  - [ ] `profiles` table: Users can SELECT all rows

- [ ] Test basic SELECT queries work
  ```bash
  # In Supabase console, run:
  SELECT COUNT(*) FROM likes;
  SELECT COUNT(*) FROM post_comments;
  ```

---

## Phase 1: Install Widgets

- [ ] `lib/widgets/like_count_listener.dart` exists
  ```bash
  # Verify with:
  ls lib/widgets/like_count_listener.dart
  ```

- [ ] `lib/widgets/comments_realtime_list.dart` exists
  ```bash
  # Verify with:
  ls lib/widgets/comments_realtime_list.dart
  ```

- [ ] Both files compile without errors
  ```bash
  flutter pub get
  flutter analyze
  ```

---

## Phase 2: Update ReelOverlay

- [ ] Add import
  ```dart
  import 'package:india_gram/widgets/like_count_listener.dart';
  ```

- [ ] Add parameter to constructor
  ```dart
  final bool useRealtimeLikes;
  
  ReelOverlay({
    required this.useRealtimeLikes,
  });
  ```

- [ ] Update build() to conditionally use widget
  ```dart
  if (useRealtimeLikes) {
    return LikeCountListener(postId: post.id);
  } else {
    return Text(Helpers.formatNumber(likeCount));
  }
  ```

- [ ] Refactor _ActionButton to accept dynamic count
  ```dart
  class _ActionButton {
    final dynamic count;  // String | Widget
  }
  ```

- [ ] File compiles without errors
  ```bash
  flutter analyze lib/widgets/reel/reel_overlay.dart
  ```

---

## Phase 3: Update ReelItem

- [ ] Pass `useRealtimeLikes: true` to ReelOverlay
  ```dart
  ReelOverlay(
    // ... other params
    useRealtimeLikes: true,
  )
  ```

- [ ] Test single reel opens without crashes

---

## Phase 4: Update Comment UI

- [ ] Replace comment loading code with CommentsRealtimeList
  
**Before:**
```dart
final comments = await fetchComments(postId);
ListView.builder(
  itemCount: comments.length,
  itemBuilder: (_, i) => CommentItem(comments[i]),
)
```

**After:**
```dart
CommentsRealtimeList(postId: postId)
```

- [ ] Verify build without errors

---

## Phase 5: Testing

### Manual Testing

- [ ] **Test 1: Like Count Updates**
  - [ ] Open reel in 2 browser tabs
  - [ ] Like in tab 1
  - [ ] Tab 2 count updates instantly (no refresh)
  - [ ] Count shows correct number

- [ ] **Test 2: Unlike Updates**
  - [ ] Tab 1: Unlike the post
  - [ ] Tab 2: Count decreases instantly

- [ ] **Test 3: Comments Stream**
  - [ ] Open comments modal in 2 tabs
  - [ ] Add comment in tab 1
  - [ ] Tab 2: Comment appears instantly
  - [ ] No page refresh needed

- [ ] **Test 4: New Comment Profile**
  - [ ] Check commenter's avatar displays
  - [ ] Check username displays correctly

- [ ] **Test 5: No Duplicates**
  - [ ] Like in tab 1
  - [ ] Tab 2 shows +1 (not +2, +3, etc.)

### Performance Testing

- [ ] **Test 6: Memory Usage**
  - [ ] Open realtime likes screen
  - [ ] Open DevTools → Memory
  - [ ] Memory should be stable (not growing)
  - [ ] Close screen
  - [ ] Memory should decrease (subscriptions cleaned up)

- [ ] **Test 7: Network Usage**
  - [ ] Open DevTools → Network
  - [ ] Like a post
  - [ ] Should see WebSocket frame (not HTTP requests)
  - [ ] Size < 1KB per update

- [ ] **Test 8: Concurrent Reels**
  - [ ] Open 3 reels simultaneously
  - [ ] Like on all 3
  - [ ] All should update smoothly (60fps)
  - [ ] No UI jank or stuttering

### Error Testing

- [ ] **Test 9: Offline Handling**
  - [ ] Disable network
  - [ ] Realtime shows spinner
  - [ ] Like/comment still works (optimistic UI)
  - [ ] Enable network
  - [ ] Updates reflect when online

- [ ] **Test 10: Stale Data**
  - [ ] Add comment via SQL directly
  - [ ] Refresh realtime list
  - [ ] Comment appears in UI

---

## Phase 6: Documentation

- [ ] Create REALTIME_LIKES_COMMENTS_GUIDE.md
  - [ ] Best practices documented
  - [ ] Common mistakes documented
  - [ ] Troubleshooting section complete

- [ ] Create REALTIME_QUICK_START.md
  - [ ] Quick reference provided
  - [ ] Code snippets included
  - [ ] 5-minute setup documented

- [ ] Update existing documentation
  - [ ] Link to realtime guide from README
  - [ ] Update integration guide with realtime section

---

## Phase 7: Deployment

- [ ] Code review
  - [ ] No memory leaks
  - [ ] Proper subscription cleanup
  - [ ] Error handling complete

- [ ] Performance review
  - [ ] No N+1 queries
  - [ ] No refetching on realtime events
  - [ ] WebSocket subscription only (no polling)

- [ ] Security review
  - [ ] RLS policies enforced
  - [ ] No sensitive data exposed
  - [ ] User can only see allowed comments

- [ ] Staging deployment
  - [ ] Deploy to staging
  - [ ] Test all scenarios in staging
  - [ ] Verify realtime works with actual network

- [ ] Production deployment
  - [ ] Merge to main
  - [ ] Build APK/IPA
  - [ ] Test on real devices
  - [ ] Monitor crashes for 24 hours

---

## Phase 8: Monitoring

- [ ] Set up error logging
  ```dart
  callback: (payload) {
    print('Realtime update: ${payload.eventType}');
  },
  onError: (error) {
    logError('Realtime error', error);  // Log to backend
  },
  ```

- [ ] Monitor Supabase logs
  - [ ] Check for PostgreSQL errors
  - [ ] Check for realtime subscription errors
  - [ ] Monitor database load

- [ ] Monitor app metrics
  - [ ] Crash reports
  - [ ] Performance metrics
  - [ ] User feedback

---

## Rollback Plan

If issues found:

- [ ] Set `useRealtimeLikes: false` in ReelOverlay
- [ ] Use static comment loading instead of CommentsRealtimeList
- [ ] Revert to previous version
- [ ] File bug report
- [ ] Fix and re-test before re-deploying

---

## Sign-Off

- [ ] **Developer:** _____________________ Date: _______
- [ ] **Tester:** _____________________ Date: _______
- [ ] **PM:** _____________________ Date: _______

---

## Notes

```
Integration Date: _______________
Issues Found: _______________
Resolution: _______________
Deployment Date: _______________
```

---

**Status:** 📋 Ready to Integrate  
**Estimated Time:** 2-3 hours  
**Complexity:** Medium  
**Risk:** Low (backward compatible)
