# Privacy & Follow Requests - Visual Implementation Guide

## System Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                      User Interface Layer                    │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  Settings Screen          Profile Screen          Discover    │
│  ┌────────────────┐      ┌───────────────┐      ┌──────────┐│
│  │ Privacy Dialog │      │ Follow Button │      │ Follow   ││
│  │ ┌────────────┐ │      │ (smart status)│      │ Suggested││
│  │ │ ☑ Private  │ │      └───────────────┘      │ Users    ││
│  │ └────────────┘ │                             └──────────┘│
│  └────────────────┘                                          │
│                                                               │
│  ┌──────────────────────────────────────────────────────┐   │
│  │  Follow Requests Screen                              │   │
│  │  ┌──────────────────────────────────────────────┐    │   │
│  │  │ User Avatar │ @username    [Reject] [✓]      │    │   │
│  │  │ User Avatar │ @username    [Reject] [✓]      │    │   │
│  │  └──────────────────────────────────────────────┘    │   │
│  └──────────────────────────────────────────────────────┘   │
│                                                               │
└─────────────────────────────────────────────────────────────┘
                           ↓
┌─────────────────────────────────────────────────────────────┐
│                    Service Layer (Dart)                      │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  FollowServiceV2                                             │
│  ├─ followUser(userId, isPrivate)                            │
│  ├─ getFollowStatus(userId)                                  │
│  ├─ getPendingFollowRequests()                               │
│  ├─ approveFollowRequest(userId)                             │
│  ├─ rejectFollowRequest(userId)                              │
│  └─ Helper methods...                                        │
│                                                               │
└─────────────────────────────────────────────────────────────┘
                           ↓
┌─────────────────────────────────────────────────────────────┐
│                   Database Layer (SQL)                       │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  profiles                  followers                          │
│  ├─ id                     ├─ id                              │
│  ├─ username               ├─ follower_id ──┐                │
│  ├─ is_private ◄──────────┤  │                │                │
│  └─ ...                   ├─ following_id ─┼─ references      │
│                           ├─ status         │  (profiles.id)   │
│                           │  ('pending'/'approved')            │
│                           └─ created_at                        │
│                                                               │
│  Triggers: update_follower_counts_on_action()               │
│  RLS Policies: 5 security policies                           │
│                                                               │
└─────────────────────────────────────────────────────────────┘
```

---

## User Flow Diagrams

### Flow 1: Set Account to Private

```
User Opens Settings
        ↓
Clicks "Privacy"
        ↓
Privacy Dialog Shows
  ☐ Private Account
        ↓
User Toggles ON (☑)
        ↓
Service Layer
  _togglePrivacy(true)
        ↓
Supabase Update
  UPDATE profiles SET is_private=true
        ↓
RLS Check ✓
        ↓
Database Update ✓
        ↓
UI Updates
  setState() called
  SnackBar shows "Account set to Private"
        ↓
Dialog Closes
```

### Flow 2: Follow Private Account

```
User B Visits User A Profile
(User A has is_private=true)
        ↓
Sees "Follow" Button
        ↓
Clicks Follow Button
        ↓
FollowServiceV2.followUser()
  ├─ Check User A.isPrivate
  ├─ Since true, set status='pending'
  └─ INSERT into followers
        ↓
Database Insert
followers row:
  follower_id: User B
  following_id: User A
  status: 'pending'  ◄─── KEY
        ↓
RLS Check ✓
        ↓
Trigger fires but NO count update
(pending doesn't increment followers_count)
        ↓
UI Updates
  Button changes to "Requested"
  SnackBar shows "Follow request sent"
```

### Flow 3: View & Approve Follow Request

```
User A (private) Opens Settings
        ↓
Clicks "Follow Requests"
        ↓
FollowRequestsScreen Loads
        ↓
Fetches pending requests
SELECT * FROM followers
WHERE following_id=User_A.id
AND status='pending'
        ↓
Joins with profiles for user info
        ↓
UI Displays
  List of users with:
  - Avatar
  - Name & Username
  - [Reject] [Approve] buttons
        ↓
User A clicks [Approve]
        ↓
FollowServiceV2.approveFollowRequest()
  UPDATE followers
  SET status='approved'
  WHERE follower_id=User_B
  AND following_id=User_A
        ↓
Trigger: update_follower_counts_on_action()
  ├─ OLD.status='pending'
  ├─ NEW.status='approved'
  ├─ UPDATE profiles SET followers_count++
  └─ UPDATE profiles SET following_count++
        ↓
Database Updates
  ✓ followers.status='approved'
  ✓ profiles[A].followers_count+1
  ✓ profiles[B].following_count+1
        ↓
UI Refreshes
  Request removed from list
  SnackBar: "Follow request approved"
        ↓
User B's View Updates
  Button changes to "Following"
  Can see User A's content now
```

---

## State Machine: Follow Status

```
        ┌──────────────────────┐
        │      NO FOLLOW       │
        │  (no row exists)     │
        └──────────────────────┘
              ▲  │
              │  │  follow()
              │  │  (public)
              │  ▼
        ┌──────────────────────┐      follow()
        │    APPROVED FOLLOW   │◄─────(private)
        │ (status='approved')  │
        └──────────────────────┘
              ▲  │
         appr │  │ reject()
        ove() │  │
              │  ▼
        ┌──────────────────────┐
        │  PENDING REQUEST     │
        │ (status='pending')   │
        └──────────────────────┘
              ▲     │
              │     │ follow()
              │     │ (private)
              └─────┘
```

**Transitions:**
- NO FOLLOW → PENDING REQUEST: User follows private account
- NO FOLLOW → APPROVED FOLLOW: User follows public account
- PENDING REQUEST → APPROVED FOLLOW: Owner approves request
- PENDING REQUEST/APPROVED FOLLOW → NO FOLLOW: User/owner unfollows
- APPROVED FOLLOW → NO FOLLOW: User unfollows

---

## Button Text State

```
┌─────────────────────────────────────────┐
│      Database Check: getFollowStatus()   │
│                                         │
│  Is there a row with (follower, following)?
│         YES          │          NO      │
│          ▼           │           ▼      │
│  Check status        │    [Follow]      │
│    │      │          │                  │
│ pending  approved     │                  │
│    │      │          │                  │
│    ▼      ▼          │                  │
│ [Requested] [Following]                 │
│                                         │
└─────────────────────────────────────────┘
```

---

## Database State Transitions

### Scenario: Follow Private Account

```
Initial State:
┌─────────────────────┐
│ followers (empty)   │
└─────────────────────┘
│ profiles[A]         │
│ followers_count: 0  │
│ is_private: true    │
└─────────────────────┘

After: User B follows User A
┌──────────────────────────────┐
│ followers INSERT              │
│ ├─ id: UUID1                 │
│ ├─ follower_id: User B       │
│ ├─ following_id: User A      │
│ ├─ status: 'pending'         │  ◄─── PENDING!
│ └─ created_at: now           │
└──────────────────────────────┘
│ profiles[A]                   │
│ followers_count: 0  ◄───── NO INCREMENT (pending!)
│ is_private: true              │
└──────────────────────────────┘
│ profiles[B]                   │
│ following_count: 0  ◄───── NO INCREMENT (pending!)
└──────────────────────────────┘

After: User A approves
┌──────────────────────────────┐
│ followers UPDATE              │
│ ├─ status: 'pending' →        │
│ └─ status: 'approved' ◄──────┤─ TRIGGER FIRES!
└──────────────────────────────┘
│ Trigger updates counts:       │
│ UPDATE profiles[A]            │
│ followers_count: 0 → 1 ✓      │
│ UPDATE profiles[B]            │
│ following_count: 0 → 1 ✓      │
└──────────────────────────────┘
```

---

## RLS Policy Visualization

```
┌──────────────────────────────────────────┐
│       followers table RLS Policies        │
├──────────────────────────────────────────┤
│                                          │
│ Policy 1: View Approved Followers        │
│ SELECT * FROM followers                  │
│ WHERE status='approved'                  │
│ ✓ Anyone can see approved follows        │
│                                          │
│ Policy 2: View Own Pending Requests      │
│ SELECT * FROM followers                  │
│ WHERE following_id=auth.uid()            │
│ AND status='pending'                     │
│ ✓ User can see requests to themselves    │
│                                          │
│ Policy 3: Create Follow (Anyone)         │
│ INSERT * FROM followers                  │
│ WHERE follower_id=auth.uid()             │
│ ✓ User can create follow requests        │
│                                          │
│ Policy 4: Approve Own Requests           │
│ UPDATE followers SET status='approved'   │
│ WHERE following_id=auth.uid()            │
│ AND status='pending'                     │
│ ✓ User can approve requests to self      │
│                                          │
│ Policy 5: Delete Own/Targets             │
│ DELETE FROM followers                    │
│ WHERE follower_id=auth.uid()             │
│ OR following_id=auth.uid()               │
│ ✓ Either party can unfollow              │
│                                          │
└──────────────────────────────────────────┘
```

---

## File Dependency Graph

```
Settings Screen
    │
    ├─→ FollowRequestsScreen
    │      └─→ FollowServiceV2
    │      └─→ FollowRequest Model
    │
    └─→ _showPrivacyDialog()
           └─→ FollowServiceV2

Profile Screen (Future Update)
    │
    └─→ FollowServiceV2
           │
           └─→ follows database
           └─→ followers database

FollowServiceV2
    │
    └─→ Supabase Client
           │
           ├─→ profiles table
           ├─→ followers table
           └─→ RLS Policies

Database
    │
    ├─→ profiles (is_private column)
    ├─→ followers (new table)
    │
    └─→ Triggers & Functions
           ├─→ update_follower_counts_on_action()
           └─→ handle_privacy_status_change()
```

---

## UI Component Tree

```
SettingsScreen
├─ ListView
│  ├─ _SectionHeader("Account")
│  ├─ _SettingsTile("Edit Profile")
│  ├─ _SettingsTile("Change Password")
│  ├─ _SettingsTile("Privacy") ──────────┐
│  │  onTap → _showPrivacyDialog()      │
│  │                                   │
│  ├─ _SettingsTile("Follow Requests") ─┼──┐
│  │  onTap → Navigator.push()         │  │
│  │                                   │  │
│  └─ ... rest of settings             │  │
│                                      │  │
└─────────────────────────────────────┘  │
                                         │
Privacy Dialog                           │
├─ AlertDialog                          │
│  ├─ Title: "Privacy Settings"         │
│  ├─ Content:                          │
│  │  ├─ SwitchListTile(               │
│  │  │  title: "Private Account"      │
│  │  │  value: _isPrivate             │
│  │  │  onChanged: _togglePrivacy()   │
│  │  └─ )                             │
│  │  └─ Info Box                      │
│  └─ Actions: [Close]                 │
│                                      │
└──────────────────────────────────────┘

FollowRequestsScreen ◄─────────────────┘
├─ Scaffold
│  ├─ AppBar("Follow Requests")
│  └─ FutureBuilder
│     └─ ListView
│        └─ _FollowRequestTile ×N
│           ├─ CircleAvatar (user)
│           ├─ Column (name, username)
│           ├─ OutlinedButton([Reject])
│           └─ ElevatedButton([Approve])
│
│  OR Empty State
│     ├─ Icon(person_add_disabled)
│     ├─ Text("No follow requests")
│     └─ Subtext explanation
```

---

## Data Flow: Follow Request Lifecycle

```
┌──────────┐
│ START    │
└─────┬────┘
      │
      ▼
┌──────────────────────┐
│ User A (private)     │
│ Receives follow      │
│ from User B          │
└─────┬────────────────┘
      │
      ▼
┌──────────────────────┐
│ Database: INSERT     │
│ followers            │
│ status='pending'     │
└─────┬────────────────┘
      │
      ▼
┌──────────────────────┐
│ User A: Notification │
│ (future feature)     │
└─────┬────────────────┘
      │
      ▼
┌──────────────────────┐
│ User A: Opens        │
│ Settings → Requests  │
└─────┬────────────────┘
      │
      ▼
┌──────────────────────┐
│ Screen: Shows list   │
│ with User B          │
└─────┬────────────────┘
      │
      ├─ [Approve]         │  [Reject]
      │    ▼               │    ▼
      │  ┌──────────┐     │  ┌──────────┐
      │  │ UPDATE   │     │  │ DELETE   │
      │  │ status=  │     │  │ followers│
      │  │ approved │     │  └──────────┘
      │  └──┬───────┘     │    │
      │     │             │    ▼
      │     ▼             │  End: No follow
      │  Trigger fires    │
      │     │             │
      │     ▼             │
      │  Count++          │
      │     │             │
      │     ▼             │
      └──► End: Following
```

---

## Performance Considerations

```
Queries & Indexes:

1. Fetch pending requests
   SELECT * FROM followers
   WHERE following_id=X AND status='pending'
   ✓ Index: idx_followers_following_status
   
2. Check follow status
   SELECT status FROM followers
   WHERE follower_id=X AND following_id=Y
   ✓ Unique constraint covers this
   
3. Count followers (for display)
   SELECT followers_count FROM profiles
   WHERE id=X
   ✓ Denormalized count (no JOIN)
   
4. Get follower list (if needed)
   SELECT * FROM followers
   WHERE following_id=X AND status='approved'
   ✓ Index: idx_followers_following_status
```

---

## Error Handling Flow

```
User Action: Toggle Privacy
        ↓
Try Block
  setState(loading=true)
  Call service
        ↓
Supabase Request
  Success ──→ setState(loading=false)
              SnackBar success
        ↓
  Error ────→ setState(privacy=reverted)
              setState(loading=false)
              SnackBar error
```

---

## Summary

This visual guide shows:
✓ System architecture (UI → Services → DB)
✓ User flows (what happens when buttons clicked)
✓ State machine (follow status transitions)
✓ Database changes (what gets inserted/updated)
✓ RLS security (who can access what)
✓ UI component hierarchy
✓ Data flow for lifecycle
✓ Performance with indexes
✓ Error handling

All integrated into a seamless privacy and follow request system!
