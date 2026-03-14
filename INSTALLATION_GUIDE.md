# 🚀 Flutter Installation & Setup Guide for India-Gram

## ⚠️ Flutter Not Found

Flutter SDK is not currently installed on your system. Follow this guide to install Flutter and run the India-Gram application.

## 📥 Step 1: Install Flutter SDK

### For Windows (Your System)

#### Option A: Using Git (Recommended)

1. **Install Git** (if not already installed)
   - Download from: https://git-scm.com/download/win
   - Install with default settings

2. **Clone Flutter Repository**
   ```powershell
   cd C:\
   git clone https://github.com/flutter/flutter.git -b stable
   ```

3. **Add Flutter to PATH**
   - Open "Edit environment variables for your account"
   - Under "User variables", find "Path"
   - Click "Edit" → "New"
   - Add: `C:\flutter\bin`
   - Click "OK" on all dialogs

4. **Restart Terminal/PowerShell**

#### Option B: Download ZIP (Alternative)

1. **Download Flutter SDK**
   - Go to: https://docs.flutter.dev/get-started/install/windows
   - Download the latest stable release ZIP
   - Extract to `C:\flutter`

2. **Add to PATH** (same as Option A, step 3)

3. **Restart Terminal/PowerShell**

### Verify Installation

```powershell
flutter --version
```

You should see Flutter version information.

## 🔧 Step 2: Install Required Tools

### Android Studio (for Android development)

1. **Download Android Studio**
   - Go to: https://developer.android.com/studio
   - Download and install

2. **Install Android SDK**
   - Open Android Studio
   - Go to: Settings → Appearance & Behavior → System Settings → Android SDK
   - Install latest Android SDK

3. **Install Flutter Plugin**
   - Go to: Settings → Plugins
   - Search for "Flutter"
   - Install Flutter plugin (will also install Dart)

4. **Create Virtual Device**
   - Open AVD Manager
   - Create a new virtual device (e.g., Pixel 5)

### Visual Studio Code (Alternative IDE)

1. **Download VS Code**
   - Go to: https://code.visualstudio.com/
   - Download and install

2. **Install Extensions**
   - Open VS Code
   - Install "Flutter" extension
   - Install "Dart" extension

## 🏥 Step 3: Run Flutter Doctor

```powershell
flutter doctor
```

This will check your environment and show what needs to be installed.

**Fix any issues shown** (follow the instructions provided by flutter doctor)

Common fixes:
- Accept Android licenses: `flutter doctor --android-licenses`
- Install Visual Studio (for Windows development)
- Install Xcode (for macOS/iOS development)

## 🎯 Step 4: Run India-Gram Application

### Navigate to Project

```powershell
cd C:\Users\kdani\Desktop\india_gram
```

### Install Dependencies

```powershell
flutter pub get
```

### Check Available Devices

```powershell
flutter devices
```

### Run the App

**Option 1: Run on Android Emulator**
```powershell
# Start Android Studio AVD first, then:
flutter run
```

**Option 2: Run on Chrome (for quick testing)**
```powershell
flutter run -d chrome
```

**Option 3: Run on Specific Device**
```powershell
flutter run -d <device_id>
```

**Option 4: Run in Release Mode (better performance)**
```powershell
flutter run --release
```

## 🐛 Troubleshooting

### Issue: "flutter: command not found"
**Solution:** 
- Restart your terminal/PowerShell
- Verify PATH is set correctly
- Run: `$env:Path` to check if Flutter is in PATH

### Issue: "No devices found"
**Solution:**
- Start an Android emulator from Android Studio
- Or connect a physical device with USB debugging enabled
- Or use Chrome: `flutter run -d chrome`

### Issue: "Gradle build failed"
**Solution:**
```powershell
cd android
.\gradlew clean
cd ..
flutter clean
flutter pub get
flutter run
```

### Issue: "SDK location not found"
**Solution:**
- Create `android/local.properties` file
- Add: `sdk.dir=C:\\Users\\<YourUsername>\\AppData\\Local\\Android\\Sdk`

### Issue: "Waiting for another flutter command to release the startup lock"
**Solution:**
```powershell
flutter clean
# Delete: C:\Users\<YourUsername>\AppData\Local\Pub\Cache\hosted\pub.dev\.cache
flutter pub get
```

## 📱 Quick Start Commands

```powershell
# Navigate to project
cd C:\Users\kdani\Desktop\india_gram

# Install dependencies
flutter pub get

# Check devices
flutter devices

# Run app
flutter run

# Hot reload (while app is running)
# Press 'r' in terminal

# Hot restart (while app is running)
# Press 'R' in terminal

# Quit app
# Press 'q' in terminal
```

## 🎨 Development Tips

### Hot Reload
- Press `r` in terminal while app is running
- Changes appear instantly without restarting

### Hot Restart
- Press `R` in terminal
- Full app restart with state reset

### Debug Mode vs Release Mode
- **Debug mode** (default): Includes debugging tools, slower
- **Release mode**: Optimized, faster, no debugging
  ```powershell
  flutter run --release
  ```

### View Logs
```powershell
flutter logs
```

### Clear Cache
```powershell
flutter clean
flutter pub get
```

## 📊 System Requirements

### Minimum Requirements
- **OS:** Windows 10 or later (64-bit)
- **Disk Space:** 2.5 GB (not including IDE/tools)
- **RAM:** 4 GB minimum, 8 GB recommended
- **Tools:** Git, PowerShell 5.0 or newer

### Recommended Setup
- **RAM:** 16 GB
- **SSD:** For faster builds
- **Android Studio:** Latest stable version
- **VS Code:** With Flutter extensions

## 🎯 Expected Result

Once Flutter is installed and you run the app, you should see:

1. **Home Screen** - Vertical reel feed with sample videos
2. **Bottom Navigation** - 5 tabs (Home, Discover, Create, Notifications, Profile)
3. **Interactive Features** - Double-tap to like, swipe to navigate
4. **Smooth Animations** - All transitions and interactions working

## 📚 Additional Resources

- **Flutter Documentation:** https://docs.flutter.dev/
- **Flutter Installation:** https://docs.flutter.dev/get-started/install
- **Flutter Samples:** https://flutter.github.io/samples/
- **Riverpod Documentation:** https://riverpod.dev/
- **Video Player Package:** https://pub.dev/packages/video_player

## 🆘 Still Having Issues?

1. Check `QUICK_START.md` for more troubleshooting tips
2. Run `flutter doctor -v` for detailed diagnostics
3. Check Flutter GitHub issues: https://github.com/flutter/flutter/issues
4. Visit Flutter community: https://flutter.dev/community

## ✅ Verification Checklist

Before running the app, ensure:
- [ ] Flutter SDK installed
- [ ] Flutter added to PATH
- [ ] `flutter doctor` shows no critical issues
- [ ] Android Studio or VS Code installed
- [ ] Android SDK installed (for Android)
- [ ] At least one device available (emulator or physical)
- [ ] Dependencies installed (`flutter pub get`)

---

**Once Flutter is installed, the India-Gram app will run smoothly with all features working!**

For quick reference after installation, see `QUICK_START.md`
