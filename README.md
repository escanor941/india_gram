# India-Gram - Social Media Flutter App

A beautiful social media Flutter application with a reel-style vertical feed, built with clean architecture and smooth animations.

## Quick Setup (Current)

### Prerequisites

- Flutter 3.38+
- Dart 3.10+
- Android Studio or VS Code
- For iOS: macOS + Xcode (iOS builds do not run on Windows)

### 1) Install dependencies

```bash
flutter pub get
```

### 2) Run on Android / Windows / Web

```bash
flutter devices
flutter run -d <device_id>
```

Common examples:

```bash
flutter run -d android
flutter run -d windows
flutter run -d chrome
```

### 3) Run on iOS (macOS only)

```bash
flutter create --platforms=ios .
cd ios && pod install && cd ..
flutter run -d ios
```

### 4) Release builds

```bash
flutter build apk --release
flutter build appbundle --release
flutter build web --release
```

For iOS release, use Xcode on macOS to sign and archive.

## 🎯 Features

### Core Features
- **Reel-Style Vertical Feed**: Full-screen vertical scrolling with auto-play videos
- **Bottom Navigation**: 5 tabs (Home, Discover, Create, Notifications, Profile)
- **Comments System**: Slide-up modal with scrollable comments
- **Create Post Flow**: Media selection, editing, and publishing with progress animation
- **Discover Screen**: Trending reels and new creators
- **Profile Screen**: User stats, bio, and post grid/list views
- **Notifications**: Chronological list with different notification types
- **Settings**: Language toggle (English/Hindi), account settings

### UI/UX Highlights
- ✨ Smooth animations and transitions
- 🎨 Modern dark theme with gradient accents
- 📱 Responsive design for Android and iOS
- 🎥 Video player with auto-play and preloading
- ❤️ Double-tap to like with heart animation
- 🔇 Tap to mute/unmute videos
- ⏸️ Long-press to pause videos
- 📊 Real-time view count simulation

## 🛠️ Tech Stack

- **Framework**: Flutter 3.0+
- **State Management**: Riverpod 2.4+
- **Video Player**: video_player 2.8+
- **UI Components**: Material Design 3
- **Fonts**: Google Fonts (Poppins, Inter)
- **Architecture**: Clean Architecture with providers

## 📁 Project Structure

```
lib/
├── main.dart                 # App entry point
├── models/                   # Data models
│   ├── user_model.dart
│   ├── post_model.dart
│   ├── comment_model.dart
│   └── notification_model.dart
├── providers/                # Riverpod providers
│   ├── navigation_provider.dart
│   ├── post_provider.dart
│   ├── user_provider.dart
│   ├── comment_provider.dart
│   └── notification_provider.dart
├── screens/                  # All screens
│   ├── main_screen.dart
│   ├── home/
│   ├── discover/
│   ├── create/
│   ├── notifications/
│   ├── profile/
│   └── settings/
├── widgets/                  # Reusable widgets
│   ├── reel/
│   ├── comments/
│   ├── profile/
│   ├── discover/
│   ├── create/
│   └── notification/
├── utils/                    # Constants and helpers
│   ├── constants.dart
│   ├── theme.dart
│   └── helpers.dart
└── data/                     # Mock data
    └── mock_data.dart
```

## 🚀 Getting Started

### Prerequisites

- Flutter SDK (3.0.0 or higher)
- Dart SDK (2.17.0 or higher)
- Android Studio / VS Code
- iOS Simulator / Android Emulator

### Installation

1. **Clone or navigate to the project directory**
   ```bash
   cd india_gram
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Run the app**
   ```bash
   # For Android
   flutter run

   # For iOS
   flutter run -d ios

   # For specific device
   flutter devices
   flutter run -d <device_id>
   ```

### Build for Production

```bash
# Android APK
flutter build apk --release

# Android App Bundle
flutter build appbundle --release

# iOS
flutter build ios --release
```

## 📱 Screens Overview

### 1. Home Screen (Reel Feed)
- Full-screen vertical PageView
- Auto-play videos with preloading
- Interactive overlays (like, comment, share)
- Double-tap to like animation
- Tap to mute/unmute
- Long-press to pause

### 2. Discover Screen
- Trending reels list
- New creators suggestions
- Search bar (UI only)
- Click to navigate to reel

### 3. Create Screen
- Media selection (Camera/Gallery)
- Video trim slider
- Caption input with character counter
- Add music, filters, text options
- Upload progress animation

### 4. Notifications Screen
- Chronological notification list
- Different types: like, comment, follow
- Mark as read functionality
- Tap to navigate to relevant content

### 5. Profile Screen
- Profile header with stats
- Edit profile button
- Tabs: Posts grid and Videos list
- Tap to view full reel

### 6. Settings Screen
- Language toggle (English/Hindi)
- Account settings
- Privacy settings
- Dark mode toggle
- Logout functionality

## 🎨 Design System

### Colors
- Primary: `#E1306C` (Instagram Pink)
- Secondary: `#833AB4` (Purple)
- Background: `#000000` (Black)
- Surface: `#121212` (Dark Gray)
- Text Primary: `#FFFFFF` (White)
- Text Secondary: `#B0B0B0` (Light Gray)

### Typography
- Display: Poppins (Bold)
- Headings: Poppins (Semi-Bold)
- Body: Inter (Regular)
- Labels: Inter (Medium)

## 🔧 Configuration

### Mock Data
All data is stored in `lib/data/mock_data.dart`. You can customize:
- Users
- Posts/Reels
- Comments
- Notifications

### Theme
Customize the theme in `lib/utils/theme.dart`:
- Colors
- Typography
- Component styles

### Constants
Modify app constants in `lib/utils/constants.dart`:
- Animation durations
- Padding/spacing
- Text limits
- API endpoints (for future backend integration)

## 📝 Important Notes

### UI Only Implementation
This is a **UI-only** implementation with:
- ✅ No backend integration
- ✅ No authentication logic
- ✅ No API calls
- ✅ Mock/dummy data only
- ✅ Simulated interactions

### Video Playback
- Uses sample videos from Google's test video repository
- Videos auto-play when visible
- Preloads next 2 videos for smooth scrolling
- Supports mute/unmute and pause functionality

### State Management
- Uses Riverpod for clean state management
- Providers for posts, users, comments, notifications
- Reactive UI updates

## 🐛 Known Limitations

1. **No Real Media Selection**: Camera and gallery are UI mockups
2. **No Real Video Upload**: Upload progress is simulated
3. **No Backend**: All data is local and resets on app restart
4. **Sample Videos**: Uses public domain test videos
5. **No Authentication**: No login/signup functionality

## 🔮 Future Enhancements

- [ ] Backend integration (Firebase/Supabase)
- [ ] Real authentication
- [ ] Actual media upload
- [ ] Push notifications
- [ ] Direct messaging
- [ ] Stories feature
- [ ] Live streaming
- [ ] Advanced video editing
- [ ] Social sharing
- [ ] Analytics dashboard

## 📄 License

This project is created for demonstration purposes. Feel free to use it as a reference for your own projects.

## 🤝 Contributing

This is a UI demonstration project. For improvements or suggestions, feel free to:
1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Submit a pull request

## 📧 Support

For questions or issues, please create an issue in the repository.

---

**Built with ❤️ using Flutter**
