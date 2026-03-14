# 🚀 Quick Flutter Installation (You Have JDK 17 & Android SDK)

Since you already have **JDK 17** and **Android SDK** installed, you just need to install Flutter SDK!

## ⚡ Quick Install (5 Minutes)

### Option 1: Download Flutter SDK (Recommended)

1. **Download Flutter**
   - Go to: https://docs.flutter.dev/get-started/install/windows
   - Click "Download Flutter SDK" (latest stable)
   - Or direct link: https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.16.0-stable.zip

2. **Extract to C:\**
   - Extract the downloaded ZIP to `C:\`
   - You should have: `C:\flutter\`

3. **Add to PATH**
   - Press `Win + X` → Select "System"
   - Click "Advanced system settings"
   - Click "Environment Variables"
   - Under "User variables", find "Path"
   - Click "Edit" → "New"
   - Add: `C:\flutter\bin`
   - Click "OK" on all dialogs

4. **Restart PowerShell/Terminal**
   - Close and reopen your terminal

5. **Verify Installation**
   ```powershell
   flutter --version
   ```

### Option 2: Using Git (Alternative)

```powershell
# Open PowerShell as Administrator
cd C:\
git clone https://github.com/flutter/flutter.git -b stable

# Add to PATH (same as Option 1, step 3)
```

## ✅ Verify Setup

```powershell
# Check Flutter version
flutter --version

# Check environment
flutter doctor

# Accept Android licenses (if needed)
flutter doctor --android-licenses
```

## 🎯 Expected Output

```
Flutter 3.16.0 • channel stable
Framework • revision db7ef5bf9f (2 weeks ago) • 2023-11-15 11:25:44 -0800
Engine • revision 74d16627b9
Tools • Dart 3.2.0 • DevTools 2.28.2
```

## 🏗️ Build APK (After Flutter is Installed)

```powershell
# Navigate to project
cd C:\Users\kdani\Desktop\india_gram

# Install dependencies
flutter pub get

# Build APK
flutter build apk --release

# APK will be at:
# build\app\outputs\flutter-apk\app-release.apk
```

## 🐛 Troubleshooting

### Issue: "flutter: command not found"
**Solution:**
1. Verify Flutter is extracted to `C:\flutter`
2. Check PATH includes `C:\flutter\bin`
3. Restart terminal
4. Try: `C:\flutter\bin\flutter --version`

### Issue: "Android SDK not found"
**Solution:**
Since you have Android SDK installed, run:
```powershell
flutter config --android-sdk <path-to-your-android-sdk>
```

Common Android SDK locations:
- `C:\Users\<YourUsername>\AppData\Local\Android\Sdk`
- `C:\Android\Sdk`

### Issue: "cmdline-tools component is missing"
**Solution:**
```powershell
flutter doctor --android-licenses
```

## 📱 Quick Commands After Installation

```powershell
# Check everything is working
flutter doctor -v

# Navigate to project
cd C:\Users\kdani\Desktop\india_gram

# Get dependencies
flutter pub get

# Build APK
flutter build apk --release

# Or build and run on device
flutter run --release
```

## 🎉 You're Almost There!

Since you already have:
✅ JDK 17 installed
✅ Android SDK installed

You just need:
⏳ Flutter SDK (5 minutes to install)

Then you can:
✅ Build APK
✅ Run the app
✅ Deploy to devices

---

**After installing Flutter, run:**
```powershell
cd C:\Users\kdani\Desktop\india_gram
flutter pub get
flutter build apk --release
```

**Your APK will be ready at:**
```
build\app\outputs\flutter-apk\app-release.apk
