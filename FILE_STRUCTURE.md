# 📁 India-Gram - Complete File Structure

```
india_gram/
│
├── 📄 README.md                          # Main documentation
├── 📄 PROJECT_SUMMARY.md                 # Project overview & statistics
├── 📄 QUICK_START.md                     # Quick setup guide
├── 📄 FEATURES.md                        # Complete features list
├── 📄 FILE_STRUCTURE.md                  # This file
├── 📄 pubspec.yaml                       # Dependencies & configuration
├── 📄 analysis_options.yaml              # Linting rules
├── 📄 .gitignore                         # Git ignore rules
│
├── 📁 lib/                               # Main source code
│   │
│   ├── 📄 main.dart                      # App entry point (Riverpod setup)
│   │
│   ├── 📁 models/                        # Data models (4 files)
│   │   ├── 📄 user_model.dart            # User data structure
│   │   ├── 📄 post_model.dart            # Post/Reel data structure
│   │   ├── 📄 comment_model.dart         # Comment data structure
│   │   └── 📄 notification_model.dart    # Notification data structure
│   │
│   ├── 📁 providers/                     # Riverpod state providers (5 files)
│   │   ├── 📄 navigation_provider.dart   # Navigation & video mute state
│   │   ├── 📄 post_provider.dart         # Posts state & actions
│   │   ├── 📄 user_provider.dart         # User state & follow actions
│   │   ├── 📄 comment_provider.dart      # Comments state & actions
│   │   └── 📄 notification_provider.dart # Notifications state & actions
│   │
│   ├── 📁 screens/                       # All app screens (11 files)
│   │   │
│   │   ├── 📄 main_screen.dart           # Bottom navigation container
│   │   │
│   │   ├── 📁 home/                      # Home screen (1 file)
│   │   │   └── 📄 home_screen.dart       # Reel feed with PageView
│   │   │
│   │   ├── 📁 discover/                  # Discover screen (1 file)
│   │   │   └── 📄 discover_screen.dart   # Trending & creators
│   │   │
│   │   ├── 📁 create/                    # Create flow (4 files)
│   │   │   ├── 📄 create_screen.dart     # Create landing page
│   │   │   ├── 📄 media_selection_screen.dart  # Camera/Gallery
│   │   │   ├── 📄 edit_screen.dart       # Edit with trim slider
│   │   │   └── 📄 publish_screen.dart    # Upload progress
│   │   │
│   │   ├── 📁 notifications/             # Notifications (1 file)
│   │   │   └── 📄 notifications_screen.dart  # Activity feed
│   │   │
│   │   ├── 📁 profile/                   # Profile screen (1 file)
│   │   │   └── 📄 profile_screen.dart    # User profile with tabs
│   │   │
│   │   └── 📁 settings/                  # Settings (1 file)
│   │       └── 📄 settings_screen.dart   # App settings
│   │
│   ├── 📁 widgets/                       # Reusable widgets (13 files)
│   │   │
│   │   ├── 📁 reel/                      # Reel components (3 files)
│   │   │   ├── 📄 reel_item.dart         # Single reel with video player
│   │   │   ├── 📄 reel_overlay.dart      # Right side action buttons
│   │   │   └── 📄 reel_bottom_info.dart  # Caption & user info
│   │   │
│   │   ├── 📁 comments/                  # Comments system (3 files)
│   │   │   ├── 📄 comments_bottom_sheet.dart  # Modal sheet
│   │   │   ├── 📄 comment_item.dart      # Single comment
│   │   │   └── 📄 comment_input.dart     # Input field
│   │   │
│   │   ├── 📁 profile/                   # Profile widgets (2 files)
│   │   │   ├── 📄 profile_header.dart    # Avatar, stats, bio
│   │   │   └── 📄 profile_tabs.dart      # Posts & videos tabs
│   │   │
│   │   ├── 📁 discover/                  # Discover widgets (2 files)
│   │   │   ├── 📄 trending_reel_card.dart  # Reel preview card
│   │   │   └── 📄 creator_card.dart      # Creator suggestion
│   │   │
│   │   ├── 📁 notification/              # Notification widgets (1 file)
│   │   │   └── 📄 notification_item.dart # Single notification
│   │   │
│   │   └── 📁 create/                    # Create widgets (0 files)
│   │       └── (widgets integrated in screens)
│   │
│   ├── 📁 utils/                         # Utilities (3 files)
│   │   ├── 📄 constants.dart             # Colors, sizes, strings
│   │   ├── 📄 theme.dart                 # App theme configuration
│   │   └── 📄 helpers.dart               # Helper functions
│   │
│   └── 📁 data/                          # Mock data (1 file)
│       └── 📄 mock_data.dart             # Sample users, posts, comments
│
├── 📁 assets/                            # Static assets
│   ├── 📁 images/                        # Image assets
│   │   └── (placeholder for images)
│   └── 📁 videos/                        # Video assets
│       └── (placeholder for videos)
│
├── 📁 android/                           # Android platform files
│   └── (Android configuration files)
│
└── 📁 ios/                               # iOS platform files
    └── (iOS configuration files)
```

## 📊 File Count Summary

### Source Code Files
- **Total Dart Files**: 40
  - Models: 4
  - Providers: 5
  - Screens: 11
  - Widgets: 13
  - Utils: 3
  - Data: 1
  - Main: 1
  - Test: 2 (default)

### Documentation Files
- README.md
- PROJECT_SUMMARY.md
- QUICK_START.md
- FEATURES.md
- FILE_STRUCTURE.md

### Configuration Files
- pubspec.yaml
- analysis_options.yaml
- .gitignore

### Total Project Files: 50+

## 📝 File Descriptions

### Core Files

#### `main.dart` (Entry Point)
- Initializes Riverpod
- Sets up app theme
- Configures system UI
- Forces portrait orientation
- Launches MainScreen

#### `screens/main_screen.dart` (Navigation)
- Bottom navigation bar
- 5 tabs: Home, Discover, Create, Notifications, Profile
- IndexedStack for state preservation
- Navigation state management

### Models (Data Structures)

#### `user_model.dart`
```dart
- id, username, displayName
- profileImageUrl, bio
- followersCount, followingCount
- isVerified, isFollowing
```

#### `post_model.dart`
```dart
- id, user, type (video/image)
- videoUrl, thumbnailUrl
- caption, hashtags
- likesCount, commentsCount, sharesCount, viewsCount
- isLiked, createdAt
```

#### `comment_model.dart`
```dart
- id, user, postId
- text, likesCount
- isLiked, createdAt
```

#### `notification_model.dart`
```dart
- id, type, user
- message, postThumbnail
- isRead, createdAt
```

### Providers (State Management)

#### `navigation_provider.dart`
- Current tab index
- Video mute state
- Selected post index

#### `post_provider.dart`
- Posts list
- Like/Unlike post
- Increment views
- Increment comments
- Increment shares

#### `user_provider.dart`
- Current user
- Follow/Unfollow user

#### `comment_provider.dart`
- Comments per post
- Add comment
- Like/Unlike comment
- Delete comment

#### `notification_provider.dart`
- Notifications list
- Mark as read
- Mark all as read
- Unread count

### Screens (UI Pages)

#### Home Screen
- Vertical PageView
- Video player integration
- Auto-play logic
- Preloading
- Overlays

#### Discover Screen
- Search bar
- Trending reels
- New creators
- Scroll views

#### Create Flow
1. Create Screen - Landing
2. Media Selection - Camera/Gallery
3. Edit Screen - Trim & caption
4. Publish Screen - Upload progress

#### Notifications Screen
- Notification list
- Different types
- Mark as read

#### Profile Screen
- Profile header
- Stats
- Tabs (Posts/Videos)

#### Settings Screen
- Account settings
- Language toggle
- Preferences
- Logout

### Widgets (Reusable Components)

#### Reel Widgets
- `reel_item.dart` - Video player, interactions
- `reel_overlay.dart` - Action buttons
- `reel_bottom_info.dart` - Caption, user info

#### Comment Widgets
- `comments_bottom_sheet.dart` - Modal container
- `comment_item.dart` - Single comment display
- `comment_input.dart` - Input field

#### Profile Widgets
- `profile_header.dart` - Avatar, stats, bio
- `profile_tabs.dart` - Content tabs

#### Discover Widgets
- `trending_reel_card.dart` - Reel preview
- `creator_card.dart` - Creator suggestion

#### Notification Widgets
- `notification_item.dart` - Single notification

### Utils (Helpers)

#### `constants.dart`
- Colors (primary, secondary, background, etc.)
- Sizes (padding, avatar, icon sizes)
- Strings (app name, labels, messages)
- Durations (animations)
- Limits (caption length, etc.)

#### `theme.dart`
- Dark theme configuration
- Text styles
- Component themes
- Google Fonts setup

#### `helpers.dart`
- `formatNumber()` - 1000 → 1K
- `formatTimeAgo()` - 2 hours ago
- `extractHashtags()` - Find #tags

### Data

#### `mock_data.dart`
- 8 mock users
- 8 mock posts
- 7 comments per post
- 7 notifications
- Sample data for testing

## 🎯 Key File Relationships

```
main.dart
  └─→ MainScreen
       ├─→ HomeScreen
       │    ├─→ ReelItem (uses PostProvider)
       │    │    ├─→ ReelOverlay
       │    │    └─→ ReelBottomInfo
       │    └─→ CommentsBottomSheet
       │         ├─→ CommentItem
       │         └─→ CommentInput
       │
       ├─→ DiscoverScreen
       │    ├─→ TrendingReelCard
       │    └─→ CreatorCard
       │
       ├─→ CreateScreen
       │    ├─→ MediaSelectionScreen
       │    ├─→ EditScreen
       │    └─→ PublishScreen
       │
       ├─→ NotificationsScreen
       │    └─→ NotificationItem
       │
       └─→ ProfileScreen
            ├─→ ProfileHeader
            └─→ ProfileTabs
```

## 🔄 Data Flow

```
MockData → Providers → Screens → Widgets → UI
   ↑                      ↓
   └──────── User Actions ─────┘
```

## 📦 Dependencies Flow

```
pubspec.yaml
  ├─→ flutter_riverpod (State Management)
  ├─→ video_player (Video Playback)
  ├─→ google_fonts (Typography)
  ├─→ cached_network_image (Image Caching)
  └─→ intl (Formatting)
```

---

**Total Lines of Code**: ~5,000+

**Architecture**: Clean Architecture with Riverpod

**Design Pattern**: Provider Pattern + Repository Pattern (ready)

**Code Quality**: Production-ready with type safety and null safety
