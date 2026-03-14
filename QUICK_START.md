# 🚀 India-Gram - Quick Start Guide

## ⚡ Get Started in 3 Steps

### Step 1: Install Flutter (if not already installed)

**Windows:**
```bash
# Download Flutter SDK from https://flutter.dev/docs/get-started/install/windows
# Extract to C:\src\flutter
# Add to PATH: C:\src\flutter\bin
```

**macOS:**
```bash
# Using Homebrew
brew install flutter

# Or download from https://flutter.dev/docs/get-started/install/macos
```

**Linux:**
```bash
# Download from https://flutter.dev/docs/get-started/install/linux
# Extract and add to PATH
```

Verify installation:
```bash
flutter doctor
```

### Step 2: Navigate to Project & Install Dependencies

```bash
cd india_gram
flutter pub get
```

### Step 3: Run the App

```bash
# List available devices
flutter devices

# Run on connected device
flutter run

# Or run on specific device
flutter run -d <device_id>

# Run in release mode for better performance
flutter run --release
```

## 📱 Running on Different Platforms

### Android Emulator
```bash
# Start Android Studio
# Open AVD Manager
# Start an emulator
flutter run
```

### iOS Simulator (macOS only)
```bash
open -a Simulator
flutter run
```

### Chrome (Web - for testing only)
```bash
flutter run -d chrome
```

### Physical Device

**Android:**
1. Enable Developer Options on your phone
2. Enable USB Debugging
3. Connect via USB
4. Run: `flutter run`

**iOS:**
1. Connect iPhone via USB
2. Trust computer on device
3. Run: `flutter run`

## 🎯 What You'll See

### Home Screen (Default)
- Vertical reel feed with auto-playing videos
- Swipe up/down to navigate between reels
- Double-tap to like
- Tap to mute/unmute
- Long-press to pause

### Bottom Navigation
- **Home**: Reel feed
- **Discover**: Trending content
- **Create**: Post creation flow
- **Notifications**: Activity feed
- **Profile**: User profile

## 🎨 Features to Try

1. **Like a Post**: Double-tap on video or tap heart button
2. **Comment**: Tap comment button to open comments sheet
3. **Share**: Tap share button (UI only)
4. **Create Post**: Tap + button → Select media → Edit → Publish
5. **View Profile**: Tap user avatar or go to Profile tab
6. **Discover**: Browse trending reels and creators
7. **Notifications**: Check your activity feed
8. **Settings**: Change language, view account settings

## 🔧 Troubleshooting

### Issue: "Flutter not found"
**Solution:** Add Flutter to your PATH
```bash
export PATH="$PATH:`pwd`/flutter/bin"
```

### Issue: "No devices found"
**Solution:** 
- Start an emulator/simulator
- Or connect a physical device
- Run `flutter devices` to verify

### Issue: "Gradle build failed" (Android)
**Solution:**
```bash
cd android
./gradlew clean
cd ..
flutter clean
flutter pub get
flutter run
```

### Issue: "CocoaPods not installed" (iOS)
**Solution:**
```bash
sudo gem install cocoapods
cd ios
pod install
cd ..
flutter run
```

### Issue: "Dependencies not resolved"
**Solution:**
```bash
flutter clean
flutter pub get
flutter pub upgrade
```

## 📦 Project Structure Overview

```
india_gram/
├── lib/
│   ├── main.dart              # Start here!
│   ├── models/                # Data structures
│   ├── providers/             # State management
│   ├── screens/               # All app screens
│   ├── widgets/               # Reusable components
│   ├── utils/                 # Constants & helpers
│   └── data/                  # Mock data
├── assets/                    # Images & videos
├── pubspec.yaml              # Dependencies
└── README.md                 # Full documentation
```

## 🎓 Learning Path

1. **Start with**: `lib/main.dart` - App entry point
2. **Then explore**: `lib/screens/main_screen.dart` - Navigation
3. **Check out**: `lib/screens/home/home_screen.dart` - Reel feed
4. **Understand**: `lib/providers/` - State management
5. **Customize**: `lib/utils/constants.dart` - Colors & settings

## 💡 Tips

- **Hot Reload**: Press `r` in terminal while app is running
- **Hot Restart**: Press `R` in terminal
- **Performance**: Use `--release` mode for better performance
- **Debugging**: Use VS Code or Android Studio debugger
- **Logs**: Check terminal output for errors

## 🎉 You're Ready!

The app is now running with:
- ✅ 8 mock users
- ✅ 8 sample reels
- ✅ Full navigation
- ✅ All features working
- ✅ Smooth animations

## 📚 Next Steps

1. Explore all screens and features
2. Read `README.md` for detailed documentation
3. Check `PROJECT_SUMMARY.md` for architecture details
4. Customize colors in `lib/utils/constants.dart`
5. Add your own mock data in `lib/data/mock_data.dart`

## 🆘 Need Help?

- **Documentation**: See `README.md`
- **Architecture**: See `PROJECT_SUMMARY.md`
- **Flutter Docs**: https://flutter.dev/docs
- **Riverpod Docs**: https://riverpod.dev

---

**Happy Coding! 🚀**

Built with ❤️ using Flutter
