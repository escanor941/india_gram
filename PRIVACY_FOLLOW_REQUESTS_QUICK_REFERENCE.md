# Privacy & Follow Requests - Quick Reference Card

## 🎯 What Was Implemented

A complete privacy and follow request system allowing users to:
- Toggle private/public account status
- Send follow requests that require approval for private accounts  
- View and manage pending follow requests
- Approve or reject follow requests

---

## 📁 Files Created

| File | Purpose |
|------|---------|
| `supabase/migrations/010_privacy_and_follow_requests.sql` | Database schema changes |
| `lib/services/follow_service_v2.dart` | Privacy-aware follow logic |
| `lib/models/follow_request_model.dart` | Follow request data model |
| `lib/screens/follow_requests_screen.dart` | Follow requests management UI |
| `PRIVACY_FOLLOW_REQUESTS_IMPLEMENTATION.md` | Full implementation guide |

---

## 📝 Files Modified

| File | Changes |
|------|---------|
| `lib/models/profile_model.dart` | Added `isPrivate` field |
| `lib/screens/settings/settings_screen.dart` | Added privacy dialog & follow requests link |

---

## 🔑 Key Features

### 1. Privacy Settings (Settings Screen)
```dart
// UI Location: Settings → Privacy
_showPrivacyDialog()
  → SwitchListTile with "Private Account" toggle
  → Saves to database
  → Shows status explanation
```

### 2. Follow Requests Screen
```dart
// Access: Settings → Follow Requests
FollowRequestsScreen()
  → Fetches pending requests
  → Shows requester info with avatar
  → Approve/Reject buttons
  → Real-time refresh
```

### 3. Follow Logic (Privacy-Aware)
```dart
// In profile/suggest screens:
await followService.followUser(
  targetUserId: id,
  isTargetPrivate: targetUser.isPrivate,  // Key!
)
// Returns: 'pending' (private) or 'approved' (public)
```

---

## 🗃️ Database Schema

### followers table
```sql
CREATE TABLE followers (
  id UUID PRIMARY KEY,
  follower_id UUID → profiles.id,
  following_id UUID → profiles.id,
  status TEXT ('pending' | 'approved'),
  created_at TIMESTAMP,
  updated_at TIMESTAMP,
  UNIQUE(follower_id, following_id)
);
```

### profiles table (updated)
```sql
ALTER TABLE profiles ADD COLUMN is_private BOOLEAN DEFAULT FALSE;
```

---

## 💡 Usage Examples

### Check Privacy Status
```dart
final profile = await supabase
    .from('profiles')
    .select('is_private')
    .eq('id', userId)
    .single();

bool isPrivate = profile['is_private'] ?? false;
```

### Follow Someone
```dart
final status = await FollowServiceV2().followUser(
  targetUserId: 'user-123',
  isTargetPrivate: true,  // Private account
);
// status = 'pending'
```

### Get Pending Requests
```dart
final requests = await FollowServiceV2().getPendingFollowRequests();
for (var req in requests) {
  print('${req.followerUsername} requested to follow');
}
```

### Approve Request
```dart
await FollowServiceV2().approveFollowRequest('follower-id');
// Follower count increments, follow becomes active
```

---

## 🎨 UI Preview

### Privacy Dialog
```
┌─ Settings ─────────────────┐
│ Privacy Settings          │
│                           │
│ ☑ Private Account         │
│ "Only approved..."        │
│                           │
│ ℹ️ "Your account is..."  │
│                           │
│ [Close]                   │
└───────────────────────────┘
```

### Follow Requests Screen
```
┌─ Follow Requests ──────────┐
│                           │
│ 👤 John Doe              │
│    @johndoe               │
│              [Reject] [✓] │
│                           │
│ 👤 Jane Smith             │
│    @janesmith             │
│              [Reject] [✓] │
│                           │
│ No more requests...       │
└───────────────────────────┘
```

---

## 🔄 User Journey

### For Private Account Owner
1. Set account private in settings
2. Receive follow requests
3. View requests: Settings → Follow Requests
4. Approve/Reject each request
5. Approved followers can see content

### For Public Account Owner
1. Account public by default
2. Follow button shows "Follow"
3. Followers get instant approval
4. No follow requests needed

### For Follower (Private Account)
1. Click "Follow" on private profile
2. Button changes to "Requested"
3. Wait for owner approval
4. When approved, shows "Following"
5. Can access owner's content

---

## 🧪 Testing Scenarios

### Scenario 1: Private → Public Follow
```
A (public) follow B (private)
→ A's request marked as 'pending'
→ B receives notification (in requests)
→ B approves
→ A.status = 'approved', counts update
```

### Scenario 2: Public → Public Follow
```
A (public) follow B (public)
→ A.status = 'approved' immediately
→ No request needed
→ A now following B
```

### Scenario 3: Change Privacy Status
```
A (following B, both public)
→ B sets to private
→ A's follow remains 'approved' (existing followers stay)
→ New followers must be approved
```

---

## 🚀 Integration Steps

1. **Run Migration**
   ```bash
   # Upload 010_privacy_and_follow_requests.sql to Supabase
   ```

2. **Update Profile Model** ✅
   - Added `isPrivate` field

3. **Add Services** ✅
   - Implemented `FollowServiceV2`

4. **Update Settings** ✅
   - Privacy dialog added
   - Follow requests link added

5. **Create Follow Requests Screen** ✅
   - Full UI with approve/reject

6. **Next: Update Profile Screen**
   - Modify follow button to use `FollowServiceV2`
   - Check target user's `isPrivate` before following
   - Update button text based on follow status

---

## 🔗 Related Screens

- **Settings Screen** - Privacy toggle & requests access
- **Profile Screen** - Follow button with privacy awareness
- **Suggest Users Screen** - Follow requests for suggestions
- **Followers List Screen** - View approved followers only

---

## 📊 Status Codes

| Status | Meaning | Counts Updated |
|--------|---------|---|
| `pending` | Awaiting approval | No |
| `approved` | Active follow | Yes |
| `none` | No relationship | - |

---

## ⚠️ Common Pitfalls

1. **Forget isTargetPrivate** - Always check privacy status before following
2. **Mixed services** - Use FollowServiceV2 for privacy features, old FollowService for backwards compat
3. **Stale UI** - Refresh states after approve/reject operations
4. **RLS issues** - Ensure RLS policies are applied before testing

---

## 📞 Quick Snippets

```dart
// Toggle Privacy
await supabase.from('profiles')
    .update({'is_private': val})
    .eq('id', userId);

// Follow with Privacy Support
final service = FollowServiceV2();
final status = await service.followUser(
  targetUserId: id,
  isTargetPrivate: isPrivate,
);

// Get Button Text
String text = status == 'following' ? 'Following'
    : status == 'pending' ? 'Requested'
    : 'Follow';

// Check Requests
final requests = await service.getPendingFollowRequests();

// Approve
await service.approveFollowRequest(followerId);

// Reject  
await service.rejectFollowRequest(followerId);
```

---

**Created:** February 3, 2026  
**Status:** Complete ✅  
**Dependencies:** None new (uses existing packages)
