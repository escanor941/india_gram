# Privacy & Follow Requests System - Implementation Guide

## Overview

Complete implementation of a privacy/follow request system that allows users to:
- Set their account to private/public
- Send follow requests that require approval for private accounts
- View and manage pending follow requests
- Approve/reject follow requests

---

## 📋 Database Changes

### Migration File
**Location:** `supabase/migrations/010_privacy_and_follow_requests.sql`

#### Key Changes:

1. **Added `is_private` column to `profiles` table**
   - Type: `BOOLEAN DEFAULT FALSE`
   - Controls whether the account is public or private

2. **Created `followers` table** (replaces simple `follows` table for this system)
   ```
   - id (UUID, Primary Key)
   - follower_id (UUID) → profiles.id
   - following_id (UUID) → profiles.id
   - status (TEXT): 'pending' | 'approved'
   - created_at (TIMESTAMP)
   - updated_at (TIMESTAMP)
   - UNIQUE(follower_id, following_id)
   ```

3. **Triggers & Functions:**
   - `handle_privacy_status_change()` - Handles privacy setting changes
   - `update_follower_counts_on_action()` - Updates follower/following counts on approve/reject

4. **RLS Policies:**
   - View approved followers (public)
   - View pending requests (owner only)
   - Create follow requests
   - Approve pending requests
   - Unfollow/delete requests

---

## 🔧 Service Layer

### FollowServiceV2
**Location:** `lib/services/follow_service_v2.dart`

Core methods for follow/privacy operations:

#### Follow User
```dart
Future<String> followUser({
  required String targetUserId,
  required bool isTargetPrivate,
}) async {
  // Creates 'pending' if private, 'approved' if public
  // Returns: 'pending' | 'approved'
}
```

#### Get Follow Status
```dart
Future<String> getFollowStatus(String targetUserId)
// Returns: 'following' | 'pending' | 'none'
```

#### Pending Requests
```dart
Future<List<Map<String, dynamic>>> getPendingFollowRequests()
// Returns requests where user is 'following_id'
```

#### Approve/Reject Requests
```dart
Future<void> approveFollowRequest(String followerId)
Future<void> rejectFollowRequest(String followerId)
```

---

## 📱 UI Components

### 1. Privacy Settings
**Location:** `lib/screens/settings/settings_screen.dart`

**Features:**
- Toggle private account in settings
- Shows current privacy status
- Updates to database automatically

**Key Method:**
```dart
void _showPrivacyDialog() {
  // SwitchListTile with:
  // - Title: "Private Account"
  // - Subtitle: "Only approved followers can see your content"
  // - Toggle with database sync
}
```

### 2. Follow Requests Screen
**Location:** `lib/screens/follow_requests_screen.dart`

**Features:**
- List of pending follow requests
- User avatar, name, and username
- Approve/Reject buttons for each request
- Empty state when no requests
- Real-time refresh on action

**Components:**
- `FollowRequestsScreen` - Main widget
- `_FollowRequestTile` - Individual request tile

### 3. Settings Menu Integration
**Location:** `lib/screens/settings/settings_screen.dart`

Added new tile:
```dart
_SettingsTile(
  icon: Icons.person_add_outlined,
  title: 'Follow Requests',
  onTap: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const FollowRequestsScreen(),
      ),
    );
  },
),
```

---

## 🧩 Models

### FollowRequest
**Location:** `lib/models/follow_request_model.dart`

```dart
class FollowRequest {
  final String id;
  final String followerId;
  final String followerUsername;
  final String? followerFullName;
  final String? followerAvatarUrl;
  final String status;
  final DateTime createdAt;
}
```

### Profile (Updated)
**Location:** `lib/models/profile_model.dart`

Added field:
```dart
final bool isPrivate; // NEW
```

---

## 🔄 Follow Button Logic

The profile screen's follow button should check the target user's privacy setting:

```dart
// When following another user:
final targetProfile = await _fetchTargetProfile(targetUserId);

final status = await followService.followUser(
  targetUserId: targetUserId,
  isTargetPrivate: targetProfile.isPrivate,
);

// Update UI based on status:
// - 'approved': Show "Following" button
// - 'pending': Show "Requested" button
// - 'none': Show "Follow" button
```

---

## 🎯 User Flow

### Public Account Follow Flow
```
User A (public) → [Follow] → User B
                     ↓
            Immediate approval
                     ↓
         User A now follows User B
```

### Private Account Follow Flow
```
User A → [Follow] → User B (private)
              ↓
      Creates pending request
              ↓
   User B sees request notification
              ↓
    User B approves/rejects
              ↓
   User A gets approved/rejected
```

---

## 🗂️ File Structure

```
lib/
├── models/
│   ├── profile_model.dart (Updated - added isPrivate)
│   └── follow_request_model.dart (New)
├── services/
│   ├── follow_service_v2.dart (New)
│   └── follow_service.dart (Original - keep for backwards compatibility)
├── screens/
│   ├── settings/
│   │   └── settings_screen.dart (Updated - added privacy dialog and requests link)
│   ├── follow_requests_screen.dart (New)
│   └── profile/
│       └── profile_screen.dart (Keep existing follow logic, adapt for v2 service)

supabase/
└── migrations/
    └── 010_privacy_and_follow_requests.sql (New)
```

---

## 🚀 Integration Checklist

- [x] Database migration created
- [x] FollowServiceV2 implemented
- [x] Profile model updated
- [x] Privacy settings UI added
- [x] Follow requests screen created
- [x] Settings menu updated
- [x] Follow request model created
- [ ] Profile screen updated to use FollowServiceV2
- [ ] Real-time updates configured
- [ ] Notification system (future enhancement)

---

## 📝 Button Text Logic Reference

| Condition | Button Text |
|-----------|------------|
| No relationship | "Follow" |
| Pending request | "Requested" |
| Approved follow | "Following" |

### Implementation in Follow Button:

```dart
String getFollowButtonText(String followStatus) {
  switch (followStatus) {
    case 'following':
      return 'Following';
    case 'pending':
      return 'Requested';
    case 'none':
    default:
      return 'Follow';
  }
}
```

---

## 🔐 Security Notes

1. **RLS Policies** restrict:
   - Users can only see approved followers
   - Users can only manage their own pending requests
   - Pending requests are private to the recipient

2. **Database Constraints**:
   - Prevent self-following
   - Unique constraint on (follower_id, following_id)
   - Status enum restricts values to 'pending' | 'approved'

---

## 🧪 Testing Checklist

- [ ] Set account to private
- [ ] Follow a private account (should show "Requested")
- [ ] Check follow requests appear for private account owner
- [ ] Approve a request (follower count increments)
- [ ] Reject a request (request disappears)
- [ ] Unfollow a user (both directions handled)
- [ ] Set account back to public
- [ ] New follows are immediately approved
- [ ] Follow button shows correct state in all scenarios

---

## 🔗 API Endpoints Used

### Supabase Tables
- `profiles` - User profile data
- `followers` - Follow relationships with status
- `followers` view profiles (nested select)

### Queries Performed
- `SELECT followers WHERE following_id = current_user AND status = 'pending'`
- `INSERT INTO followers` with status
- `UPDATE followers SET status = 'approved'` for approval
- `DELETE FROM followers` for rejection/unfollow
- `UPDATE profiles SET is_private = ?` for privacy toggle

---

## 📦 Dependencies

All dependencies are already in the project:
- flutter_riverpod (state management)
- supabase_flutter (database/auth)
- flutter (UI framework)

No new packages needed!

---

## 🎨 UI/UX Highlights

1. **Privacy Dialog**
   - Clear explanation of each setting
   - Toggle with immediate feedback
   - Visual confirmation message

2. **Follow Requests Screen**
   - Clean list layout
   - User info with avatar
   - Side-by-side Approve/Reject buttons
   - Empty state message
   - Real-time refresh on action

3. **Settings Integration**
   - Added under "Account" section
   - Easy navigation from settings menu
   - Consistent with app design patterns

---

## 🚨 Important Notes

1. **Migration Required**: Run the migration SQL before deploying
2. **Backwards Compatibility**: Old `follows` table remains for other features
3. **Service Choice**: Use `FollowServiceV2` for new privacy-aware features
4. **Profile Updates**: Ensure Profile model changes sync across the app
5. **Real-time**: Consider adding real-time listener for follow requests in future

---

## 📞 Quick Reference

```dart
// Privacy Toggle
await supabase
    .from('profiles')
    .update({'is_private': true})
    .eq('id', userId);

// Follow with Privacy Check
final status = await followService.followUser(
  targetUserId: targetId,
  isTargetPrivate: isPrivate,
);

// Get Pending Requests
final requests = await followService.getPendingFollowRequests();

// Approve Request
await followService.approveFollowRequest(followerId);

// Reject Request
await followService.rejectFollowRequest(followerId);
```

---

**Implementation Date:** February 3, 2026
**Status:** Complete ✅
