# 🏗️ India-Gram - APK Build Guide

## 📱 Building Android APK

This guide will help you build a release APK for the India-Gram application.

## ⚠️ Prerequisites

Before building the APK, ensure you have:

1. ✅ **Flutter SDK installed** (see INSTALLATION_GUIDE.md)
2. ✅ **Android SDK installed** (via Android Studio)
3. ✅ **Java JDK installed** (JDK 11 or higher)
4. ✅ **Dependencies installed** (`flutter pub get`)
5. ✅ **No errors from** `flutter doctor`

## 🚀 Quick Build Commands

### Build Release APK (Recommended)
```bash
cd C:\Users\kdani\Desktop\india_gram
flutter build apk --release
```

**Output Location:**
```
build/app/outputs/flutter-apk/app-release.apk
```

### Build Debug APK (For Testing)
```bash
flutter build apk --debug
```

### Build Split APKs (Smaller Size)
```bash
flutter build apk --split-per-abi
```

This creates separate APKs for different CPU architectures:
- `app-armeabi-v7a-release.apk` (32-bit ARM)
- `app-arm64-v8a-release.apk` (64-bit ARM)
- `app-x86_64-release.apk` (64-bit x86)

## 📋 Step-by-Step Build Process

### Step 1: Verify Flutter Installation
```bash
flutter doctor -v
```

Ensure all checks pass, especially:
- ✅ Flutter SDK
- ✅ Android toolchain
- ✅ Android Studio

### Step 2: Navigate to Project
```bash
cd C:\Users\kdani\Desktop\india_gram
```

### Step 3: Clean Previous Builds (Optional)
```bash
flutter clean
```

### Step 4: Get Dependencies
```bash
flutter pub get
```

### Step 5: Build APK
```bash
flutter build apk --release
```

### Step 6: Locate APK
The APK will be at:
```
C:\Users\kdani\Desktop\india_gram\build\app\outputs\flutter-apk\app-release.apk
```

## 📦 Build Options

### Release Build (Optimized)
```bash
flutter build apk --release
```
- Optimized for performance
- Smaller file size
- No debugging capabilities
- **Recommended for distribution**

### Debug Build (With Debugging)
```bash
flutter build apk --debug
```
- Includes debugging symbols
- Larger file size
- Can use Flutter DevTools
- **For development only**

### Profile Build (Performance Testing)
```bash
flutter build apk --profile
```
- Performance profiling enabled
- Some optimizations applied
- **For performance testing**

### Split APKs (Smaller Downloads)
```bash
flutter build apk --split-per-abi
```
- Creates separate APKs per architecture
- Smaller individual file sizes
- Users download only what they need

### Fat APK (All Architectures)
```bash
flutter build apk --release
```
- Single APK for all architectures
- Larger file size (~50-60 MB)
- Works on all Android devices
- **Default option**

## 🔧 Advanced Build Options

### Obfuscate Code (Security)
```bash
flutter build apk --release --obfuscate --split-debug-info=./debug-info
```

### Target Specific SDK Version
```bash
flutter build apk --release --target-platform android-arm64
```

### Build with Flavor
```bash
flutter build apk --release --flavor production
```

### Shrink Resources
```bash
flutter build apk --release --shrink
```

## 📊 Expected Build Output

### Successful Build
```
✓ Built build\app\outputs\flutter-apk\app-release.apk (XX.XMB)
```

### Build Information
- **File Size:** ~40-60 MB (fat APK)
- **Min SDK:** Android 5.0 (API 21)
- **Target SDK:** Android 13 (API 33)
- **Build Time:** 2-5 minutes (first build)

## 🐛 Troubleshooting

### Issue: "Flutter not found"
**Solution:**
```bash
# Verify Flutter is in PATH
flutter --version

# If not, add to PATH or use full path
C:\flutter\bin\flutter build apk --release
```

### Issue: "Android SDK not found"
**Solution:**
1. Install Android Studio
2. Open Android Studio → SDK Manager
3. Install Android SDK
4. Run: `flutter doctor --android-licenses`

### Issue: "Gradle build failed"
**Solution:**
```bash
cd android
.\gradlew clean
cd ..
flutter clean
flutter pub get
flutter build apk --release
```

### Issue: "Out of memory"
**Solution:**
Edit `android/gradle.properties`:
```properties
org.gradle.jvmargs=-Xmx4096m -XX:MaxPermSize=512m
```

### Issue: "SDK location not found"
**Solution:**
Create `android/local.properties`:
```properties
sdk.dir=C:\\Users\\<YourUsername>\\AppData\\Local\\Android\\Sdk
```

### Issue: "Build takes too long"
**Solution:**
```bash
# Enable Gradle daemon
echo "org.gradle.daemon=true" >> android/gradle.properties

# Use parallel builds
echo "org.gradle.parallel=true" >> android/gradle.properties
```

## 📱 Installing APK on Device

### Method 1: ADB Install
```bash
# Connect device via USB
adb devices

# Install APK
adb install build/app/outputs/flutter-apk/app-release.apk
```

### Method 2: Manual Install
1. Copy APK to device
2. Open file manager on device
3. Tap APK file
4. Allow "Install from unknown sources"
5. Install

### Method 3: Share via Cloud
1. Upload APK to Google Drive/Dropbox
2. Download on device
3. Install

## 🔐 Signing APK (For Play Store)

### Step 1: Create Keystore
```bash
keytool -genkey -v -keystore C:\Users\kdani\upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

### Step 2: Configure Signing
Create `android/key.properties`:
```properties
storePassword=<your-password>
keyPassword=<your-password>
keyAlias=upload
storeFile=C:/Users/kdani/upload-keystore.jks
```

### Step 3: Update build.gradle
Edit `android/app/build.gradle`:
```gradle
def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file('key.properties')
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}

android {
    ...
    signingConfigs {
        release {
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
            storeFile keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null
            storePassword keystoreProperties['storePassword']
        }
    }
    buildTypes {
        release {
            signingConfig signingConfigs.release
        }
    }
}
```

### Step 4: Build Signed APK
```bash
flutter build apk --release
```

## 📦 Building App Bundle (For Play Store)

### Build AAB
```bash
flutter build appbundle --release
```

**Output Location:**
```
build/app/outputs/bundle/release/app-release.aab
```

### Why App Bundle?
- ✅ Smaller download size for users
- ✅ Google Play optimizes per device
- ✅ Required for Play Store (2021+)
- ✅ Better user experience

## 📊 Build Size Optimization

### Analyze Build Size
```bash
flutter build apk --release --analyze-size
```

### Reduce APK Size
1. **Use split APKs:**
   ```bash
   flutter build apk --split-per-abi
   ```

2. **Enable ProGuard:**
   Edit `android/app/build.gradle`:
   ```gradle
   buildTypes {
       release {
           minifyEnabled true
           shrinkResources true
       }
   }
   ```

3. **Remove unused resources:**
   ```bash
   flutter build apk --release --shrink
   ```

4. **Compress images:**
   - Use WebP format
   - Optimize PNG/JPG files

## ✅ Pre-Build Checklist

Before building for production:

- [ ] Update version in `pubspec.yaml`
- [ ] Test app thoroughly
- [ ] Update app name and icon
- [ ] Configure signing (for Play Store)
- [ ] Review permissions in `AndroidManifest.xml`
- [ ] Test on multiple devices
- [ ] Check app size
- [ ] Verify all features work
- [ ] Test on different Android versions
- [ ] Review privacy policy

## 🎯 Quick Reference

### Common Commands
```bash
# Clean build
flutter clean && flutter pub get && flutter build apk --release

# Build and install
flutter build apk --release && adb install -r build/app/outputs/flutter-apk/app-release.apk

# Build split APKs
flutter build apk --split-per-abi --release

# Build app bundle
flutter build appbundle --release

# Check build size
flutter build apk --release --analyze-size
```

### File Locations
- **Release APK:** `build/app/outputs/flutter-apk/app-release.apk`
- **Debug APK:** `build/app/outputs/flutter-apk/app-debug.apk`
- **App Bundle:** `build/app/outputs/bundle/release/app-release.aab`
- **Split APKs:** `build/app/outputs/flutter-apk/app-<abi>-release.apk`

## 🎉 Success!

Once built successfully, you'll have:
- ✅ Installable APK file
- ✅ Optimized for performance
- ✅ Ready for distribution
- ✅ Works on Android 5.0+

## 📞 Need Help?

- **Build Issues:** Check troubleshooting section above
- **Flutter Docs:** https://docs.flutter.dev/deployment/android
- **Android Docs:** https://developer.android.com/studio/build
- **Stack Overflow:** Search for specific error messages

---

**Note:** Building APK requires Flutter SDK to be installed. See `INSTALLATION_GUIDE.md` for Flutter installation instructions.
